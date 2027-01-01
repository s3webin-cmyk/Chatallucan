const crypto = require("crypto");
const axios = require("axios");
const User = require("../user/user.model");
const CoinPlan = require("../coinPlan/coinPlan.model");
const CoinPlanController = require("../coinPlan/coinPlan.controller");
const PayuOrder = require("./payu.model");

const sha512 = (s) => crypto.createHash("sha512").update(s).digest("hex");

const cfg = () => {
  const key = process.env.PAYU_KEY;
  const salt = process.env.PAYU_SALT;
  if (!key || !salt) throw new Error("PayU is not configured on the server");
  return {
    key,
    salt,
    base: process.env.PAYU_BASE || "https://secure.payu.in", // test: https://test.payu.in
    infoUrl: process.env.PAYU_INFO_URL || "https://info.payu.in/merchant/postservice?form=2", // test: https://test.payu.in/merchant/postservice?form=2
    publicApi: process.env.PUBLIC_API_URL || "https://api.chatallucan.com",
  };
};

// Credit coins by reusing the existing createHistory logic (bonuses, levels, history).
const creditCoins = (order) =>
  new Promise((resolve, reject) => {
    const body = { userId: String(order.userId), paymentGateway: "PAYU" };
    if (order.coinPlanId) body.coinPlanId = String(order.coinPlanId);
    else body.amount = parseFloat(order.amount);
    const res = {
      statusCode: 200,
      status(c) {
        this.statusCode = c;
        return this;
      },
      json(d) {
        d && d.status ? resolve(d) : reject(new Error((d && (d.message || d.error)) || "credit failed"));
      },
    };
    CoinPlanController.createHistory(
      { body, _internalVerified: true, _internalTxId: `payu:${order.txnid}` },
      res
    ).catch(reject);
  });

// Ask PayU directly whether the transaction really succeeded (don't trust the browser).
const verifyWithPayu = async (txnid) => {
  const { key, salt, infoUrl } = cfg();
  const command = "verify_payment";
  const hash = sha512(`${key}|${command}|${txnid}|${salt}`);
  const r = await axios.post(
    infoUrl,
    new URLSearchParams({ key, command, var1: txnid, hash }).toString(),
    { headers: { "Content-Type": "application/x-www-form-urlencoded" }, timeout: 20000 }
  );
  const d = r.data && r.data.transaction_details && r.data.transaction_details[txnid];
  return d || null;
};

// Settle an order exactly once. Safe to call from callback, webhook and status polling.
const settle = async (txnid, posted) => {
  const order = await PayuOrder.findOne({ txnid });
  if (!order) return { ok: false, message: "Unknown transaction" };
  if (order.status === "success" || order.status === "failed") return { ok: order.status === "success", order };

  const tx = await verifyWithPayu(txnid);
  if (!tx) return { ok: false, order, pending: true, message: "Awaiting confirmation" };

  const paid =
    String(tx.status).toLowerCase() === "success" &&
    parseFloat(tx.transaction_amount || tx.amt || tx.amount) === parseFloat(order.amount);

  if (!paid) {
    if (["failure", "failed", "usercancelled", "dropped", "bounced"].includes(String(tx.status).toLowerCase())) {
      order.status = "failed";
      order.payuStatus = String(tx.status);
      order.message = tx.error_Message || tx.field9 || "Payment failed";
      await order.save();
    }
    return { ok: false, order };
  }

  // Claim the order atomically so concurrent callbacks can't double-credit.
  const claimed = await PayuOrder.findOneAndUpdate(
    { txnid, status: "pending" },
    { $set: { status: "processing", mihpayid: String(tx.mihpayid || (posted && posted.mihpayid) || ""), payuStatus: "success" } },
    { new: true }
  );
  if (!claimed) {
    const cur = await PayuOrder.findOne({ txnid });
    return { ok: cur.status === "success", order: cur, pending: cur.status === "processing" };
  }
  try {
    const result = await creditCoins(claimed);
    claimed.status = "success";
    claimed.credited = true;
    claimed.currentCoin = result.currentCoin || 0;
    await claimed.save();
    return { ok: true, order: claimed };
  } catch (e) {
    console.log("PayU credit failed", txnid, e.message);
    // Money was taken but coins failed: leave 'processing' for manual/admin retry, never silently drop.
    claimed.message = "Credit error: " + e.message;
    await claimed.save();
    return { ok: false, order: claimed, pending: true };
  }
};

// App -> server: create order + signed PayU form fields.
exports.initiate = async (req, res) => {
  try {
    const { key, salt, base, publicApi } = cfg();
    const { userId, coinPlanId } = req.body;
    if (!userId) return res.json({ status: false, message: "userId required" });
    const user = await User.findById(userId);
    if (!user) return res.json({ status: false, message: "User does not exist!!" });

    let amountNum;
    let planDoc = null;
    if (coinPlanId) {
      planDoc = await CoinPlan.findById(coinPlanId);
      if (!planDoc) return res.json({ status: false, message: "Plan not found" });
      amountNum = Number(planDoc.dollar); // plan price in INR, as used by the existing recharge flow
    } else {
      amountNum = Number(req.body.amount);
    }
    if (!(amountNum >= 1) || amountNum > 100000) return res.json({ status: false, message: "Invalid amount" });

    const amount = amountNum.toFixed(2);
    const txnid = "RP" + Date.now() + crypto.randomBytes(3).toString("hex");
    const productinfo = "Chat All U Can Coins";
    const firstname = (user.name || "User").replace(/[^A-Za-z0-9 ]/g, "").slice(0, 40) || "User";
    const email = /^\S+@\S+\.\S+$/.test(user.email || "") ? user.email : "support@chatallucan.com";
    const phone = (req.body.phone || "").toString().replace(/\D/g, "").slice(-10);

    await PayuOrder.create({
      txnid,
      userId: user._id,
      coinPlanId: planDoc ? planDoc._id : null,
      amount,
      productinfo,
    });

    const hash = sha512(`${key}|${txnid}|${amount}|${productinfo}|${firstname}|${email}|||||||||||${salt}`);
    return res.json({
      status: true,
      action: `${base}/_payment`,
      txnid,
      params: {
        key,
        txnid,
        amount,
        productinfo,
        firstname,
        email,
        phone,
        surl: `${publicApi}/payu/callback`,
        furl: `${publicApi}/payu/callback`,
        hash,
      },
    });
  } catch (e) {
    console.log("payu initiate", e);
    return res.status(500).json({ status: false, message: e.message });
  }
};

// PayU -> browser -> server (success + failure URL). Verifies, credits, redirects to a result URL the app watches.
exports.callback = async (req, res) => {
  const { publicApi } = (() => {
    try {
      return cfg();
    } catch (e) {
      return { publicApi: "https://api.chatallucan.com" };
    }
  })();
  const p = Object.assign({}, req.query, req.body);
  const txnid = p.txnid || "";
  try {
    const { key, salt } = cfg();
    // Reverse-hash check proves the POST came from PayU (only PayU & we know the salt).
    const rev = sha512(
      `${salt}|${p.status}|||||||||||${p.email}|${p.firstname}|${p.productinfo}|${p.amount}|${p.txnid}|${key}`
    );
    if (!p.hash || rev !== String(p.hash).toLowerCase()) {
      return res.redirect(`${publicApi}/payu/result?status=failure&txnid=${encodeURIComponent(txnid)}&reason=hash`);
    }
    const r = await settle(txnid, p);
    const postedStatus = String(p.status || "").toLowerCase();
    if (!r.ok && ["failure", "failed", "usercancelled", "dropped", "bounced"].includes(postedStatus)) {
      await PayuOrder.findOneAndUpdate(
        { txnid, status: { $ne: "success" } },
        {
          $set: {
            status: "failed",
            payuStatus: postedStatus,
            message: p.error_Message || p.field9 || "Payment cancelled or failed",
          },
        }
      );
      return res.redirect(`${publicApi}/payu/result?status=failure&txnid=${encodeURIComponent(txnid)}`);
    }
    const st = r.ok ? "success" : r.pending ? "pending" : "failure";
    return res.redirect(`${publicApi}/payu/result?status=${st}&txnid=${encodeURIComponent(txnid)}`);
  } catch (e) {
    console.log("payu callback", e.message);
    return res.redirect(`${publicApi}/payu/result?status=pending&txnid=${encodeURIComponent(txnid)}`);
  }
};

// PayU server-to-server webhook (covers the user closing the app mid-payment).
exports.webhook = async (req, res) => {
  try {
    const p = Object.assign({}, req.query, req.body);
    if (p.txnid) await settle(p.txnid, p);
  } catch (e) {
    console.log("payu webhook", e.message);
  }
  return res.status(200).send("OK");
};

// Page the in-app WebView lands on at the end; app intercepts it by URL.
exports.result = (req, res) => {
  const ok = req.query.status === "success";
  res.set("Content-Type", "text/html").send(
    `<!doctype html><meta name="viewport" content="width=device-width,initial-scale=1"><title>Chat All U Can</title>` +
      `<body style="font-family:sans-serif;background:#0b1026;color:#fff;display:flex;min-height:100vh;align-items:center;justify-content:center;text-align:center">` +
      `<div><h2>${ok ? "Payment successful" : req.query.status === "pending" ? "Payment processing" : "Payment failed"}</h2>` +
      `<p>You can return to the app.</p></div>`
  );
};

// App polls this after the WebView closes to learn the final state and new balance.
exports.status = async (req, res) => {
  try {
    const txnid = req.query.txnid;
    let order = await PayuOrder.findOne({ txnid });
    if (!order) return res.json({ status: false, message: "Unknown transaction" });
    if (req.user && String(order.userId) !== String(req.user._id)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot access another user's payment order." });
    }
    if (order.status === "pending" || order.status === "processing") {
      await settle(txnid, null);
      order = await PayuOrder.findOne({ txnid });
    }
    return res.json({
      status: true,
      paymentStatus: order.status,
      currentCoin: order.currentCoin,
      message: order.message,
    });
  } catch (e) {
    return res.status(500).json({ status: false, message: e.message });
  }
};
