const CoinPlan = require("./coinPlan.model");
const crypto = require("crypto");
const axios = require("axios");
const mongoose = require("mongoose");

// import model
const User = require("../user/user.model");
const History = require("../history/history.model");
const Setting = require("../setting/setting.model");

async function getActiveSetting() {
  if (global.settingJSON && (global.settingJSON.stripeSecretKey || global.settingJSON.razorSecretKey || global.settingJSON.googlePlayKey)) {
    return global.settingJSON;
  }
  const s = await Setting.findOne().sort({ createdAt: -1 });
  return s || global.settingJSON || {};
}

function base64Url(input) {
  return Buffer.from(input).toString("base64").replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
}

async function verifyGooglePlayReceipt({ purchaseToken, productId, packageName, setting }) {
  const email = setting.googlePlayEmail || process.env.GOOGLE_PLAY_EMAIL;
  let privateKey = setting.googlePlayKey || process.env.GOOGLE_PLAY_KEY;
  if (!email || !privateKey || email === "GOOGLE PLAY EMAIL" || privateKey === "GOOGLE PLAY KEY") {
    return { ok: false, statusCode: 403, message: "Google Play receipt verification is not configured on the server." };
  }
  privateKey = String(privateKey).replace(/\\n/g, "\n");
  const pkg = packageName || process.env.GOOGLE_PLAY_PACKAGE_NAME || "com.chatallucan.app";
  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claim = base64Url(
    JSON.stringify({
      iss: email,
      scope: "https://www.googleapis.com/auth/androidpublisher",
      aud: "https://oauth2.googleapis.com/token",
      exp: now + 3600,
      iat: now,
    })
  );
  const signer = crypto.createSign("RSA-SHA256");
  signer.update(`${header}.${claim}`);
  const signature = base64Url(signer.sign(privateKey));
  const assertion = `${header}.${claim}.${signature}`;

  const tokenRes = await axios.post(
    "https://oauth2.googleapis.com/token",
    new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }).toString(),
    { headers: { "Content-Type": "application/x-www-form-urlencoded" }, timeout: 15000 }
  );
  const accessToken = tokenRes.data && tokenRes.data.access_token;
  if (!accessToken) {
    return { ok: false, statusCode: 403, message: "Unable to obtain Google Play verification token." };
  }

  const verifyUrl = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${encodeURIComponent(pkg)}/purchases/products/${encodeURIComponent(productId)}/tokens/${encodeURIComponent(purchaseToken)}`;
  const gpRes = await axios.get(verifyUrl, {
    headers: { Authorization: `Bearer ${accessToken}` },
    timeout: 15000,
  });
  const purchase = gpRes.data || {};
  if (Number(purchase.purchaseState) !== 0) {
    return { ok: false, statusCode: 403, message: "Google Play purchase is not in purchased state." };
  }
  return { ok: true, transactionId: `gplay:${purchaseToken}` };
}

async function verifyGatewayPayment({ req, coinPlan, expectedDollar }) {
  const gw = String(req.body.paymentGateway || "").toLowerCase().trim();
  const setting = await getActiveSetting();

  if (gw.includes("stripe")) {
    const paymentIntentId = String(
      req.body.paymentIntentId || req.body.transactionId || req.body.paymentId || ""
    ).trim();
    if (!paymentIntentId) {
      return { ok: false, statusCode: 400, message: "Stripe paymentIntentId is required for verification." };
    }
    const txKey = `stripe:${paymentIntentId}`;
    const existing = await History.findOne({ transactionId: txKey });
    if (existing) {
      return { ok: false, statusCode: 409, message: "Payment already credited." };
    }
    const secretKey = process.env.STRIPE_SECRET_KEY || setting.stripeSecretKey;
    if (!secretKey || secretKey === "STRIPE SECRET KEY") {
      return { ok: false, statusCode: 403, message: "Stripe verification key is not configured on the server." };
    }
    const resp = await axios.get(
      `https://api.stripe.com/v1/payment_intents/${encodeURIComponent(paymentIntentId)}`,
      { headers: { Authorization: `Bearer ${secretKey}` }, timeout: 15000 }
    );
    const pi = resp.data || {};
    if (pi.status !== "succeeded") {
      return { ok: false, statusCode: 403, message: `Stripe payment not succeeded (status: ${pi.status || "unknown"}).` };
    }
    const minCents = Math.round(Number(expectedDollar || 0) * 100);
    const paidCents = Number(pi.amount_received || pi.amount || 0);
    if (minCents > 0 && paidCents < minCents) {
      return { ok: false, statusCode: 403, message: "Stripe paid amount does not match plan price." };
    }
    return { ok: true, transactionId: txKey };
  }

  if (gw.includes("razor")) {
    const paymentId = String(
      req.body.paymentId || req.body.razorpayPaymentId || req.body.razorpay_payment_id || req.body.transactionId || ""
    ).trim();
    if (!paymentId) {
      return { ok: false, statusCode: 400, message: "Razorpay paymentId is required for verification." };
    }
    const txKey = `razorpay:${paymentId}`;
    const existing = await History.findOne({ transactionId: txKey });
    if (existing) {
      return { ok: false, statusCode: 409, message: "Payment already credited." };
    }
    const razorSecret = process.env.RAZOR_SECRET_KEY || setting.razorSecretKey;
    const razorKeyId = process.env.RAZOR_PAY_ID || setting.razorPayId;
    if (!razorSecret || razorSecret === "RAZOR_SECRET_KEY") {
      return { ok: false, statusCode: 403, message: "Razorpay verification key is not configured on the server." };
    }
    const orderId = String(req.body.orderId || req.body.razorpay_order_id || "").trim();
    const signature = String(req.body.signature || req.body.razorpay_signature || "").trim();
    if (orderId && signature) {
      const expectedSig = crypto.createHmac("sha256", razorSecret).update(`${orderId}|${paymentId}`).digest("hex");
      if (expectedSig !== signature) {
        return { ok: false, statusCode: 403, message: "Invalid Razorpay payment signature." };
      }
    }
    if (!razorKeyId || razorKeyId === "RAZOR_PAY_ID") {
      return { ok: false, statusCode: 403, message: "Razorpay API credentials are not configured on the server." };
    }
    const auth = Buffer.from(`${razorKeyId}:${razorSecret}`).toString("base64");
    const resp = await axios.get(
      `https://api.razorpay.com/v1/payments/${encodeURIComponent(paymentId)}`,
      { headers: { Authorization: `Basic ${auth}` }, timeout: 15000 }
    );
    const p = resp.data || {};
    if (!["captured", "authorized"].includes(String(p.status || "").toLowerCase())) {
      return { ok: false, statusCode: 403, message: `Razorpay payment not verified (status: ${p.status || "unknown"}).` };
    }
    const minSubunits = Math.round(Number(expectedDollar || 0) * 100);
    if (minSubunits > 0 && Number(p.amount || 0) < minSubunits) {
      return { ok: false, statusCode: 403, message: "Razorpay paid amount does not match plan price." };
    }
    return { ok: true, transactionId: txKey };
  }

  if (gw.includes("google")) {
    const purchaseToken = String(
      req.body.purchaseToken || req.body.receiptToken || req.body.transactionId || req.body.paymentId || ""
    ).trim();
    const productId = String(req.body.productId || (coinPlan && coinPlan.productKey) || "").trim();
    if (!purchaseToken || !productId) {
      return { ok: false, statusCode: 400, message: "Google Play purchaseToken and productId are required for verification." };
    }
    const txKey = `gplay:${purchaseToken}`;
    const existing = await History.findOne({ transactionId: txKey });
    if (existing) {
      return { ok: false, statusCode: 409, message: "Purchase receipt already credited." };
    }
    return verifyGooglePlayReceipt({
      purchaseToken,
      productId,
      packageName: req.body.packageName,
      setting,
    });
  }

  if (gw.includes("payu")) {
    return { ok: false, statusCode: 403, message: "PayU purchases must be verified via /payu/callback or /payu/status." };
  }

  return { ok: false, statusCode: 400, message: "Unsupported or unverified payment gateway." };
}

//create Coin Plan
exports.store = async (req, res) => {
  try {
    if (!req.body.dollar || !req.body.productKey || req.body.platFormType < 0 || !req.body.coin) {
      return res.status(200).json({ status: false, message: "Invalid Details!!" });
    }

    const coinPlan = new CoinPlan();

    coinPlan.coin = req.body.coin;
    coinPlan.extraCoin = req.body.extraCoin;
    coinPlan.dollar = req.body.dollar;
    coinPlan.productKey = req.body.productKey;
    coinPlan.tag = req.body.tag;
    coinPlan.platFormType = parseInt(req.body.platFormType);
    coinPlan.planType = req.body.planType !== undefined ? parseInt(req.body.planType) : 0;
    coinPlan.currencySymbol = req.body.currencySymbol || "$";
    await coinPlan.save();

    return res.status(200).json({
      status: true,
      message: "Success!!",
      coinPlan,
    });
  } catch (error) {
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};

//get active Coin Plan
exports.appPlan = async (req, res) => {
  try {
    const coinPlan = await CoinPlan.find({ isActive: true });

    return res.status(200).json({
      status: true,
      message: "Success!!",
      coinPlan,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};

//get all Coin Plan
exports.index = async (req, res) => {
  try {
    const coinPlan = await CoinPlan.find().sort({ createdAt: -1 });

    return res.status(200).json({
      status: true,
      message: "Success!!!",
      coinPlan,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};

//update Coin Plan
exports.update = async (req, res) => {
  try {
    if (!req.query.planId) {
      return res.status(200).json({ status: false, message: "coin planId is required!!" });
    }

    const coinPlan = await CoinPlan.findById(req.query.planId);
    if (!coinPlan) {
      return res.status(200).json({ status: false, message: "plan does not exist!!" });
    }

    coinPlan.coin = req.body.coin ? req.body.coin : coinPlan.coin;
    coinPlan.tag = req.body.tag ? req.body.tag : coinPlan.tag;
    coinPlan.extraCoin = req.body.extraCoin ? req.body.extraCoin : coinPlan.extraCoin;
    coinPlan.dollar = req.body.dollar ? req.body.dollar : coinPlan.dollar;
    coinPlan.productKey = req.body.productKey ? req.body.productKey : coinPlan.productKey;
    coinPlan.planLevel = req.body.planLevel ? req.body.planLevel : coinPlan.planLevel;
    coinPlan.platFormType = parseInt(req.body.platFormType) ? parseInt(req.body.platFormType) : parseInt(coinPlan.platFormType);
    coinPlan.planType = req.body.planType !== undefined ? parseInt(req.body.planType) : coinPlan.planType;
    coinPlan.currencySymbol = req.body.currencySymbol ? req.body.currencySymbol : coinPlan.currencySymbol;
    await coinPlan.save();

    return res.status(200).json({
      status: true,
      message: "Success!!",
      coinPlan,
    });
  } catch (error) {
    return res.status(500).json({
      status: false,
      message: error.message || "Internal Server Error!!",
    });
  }
};

//delete Coin Plan
exports.destroy = async (req, res) => {
  try {
    if (!req.query.planId) {
      return res.status(200).json({ status: false, message: "coin planId is required!!" });
    }

    const coinPlan = await CoinPlan.findById(req.query.planId);
    if (!coinPlan) {
      return res.status(200).json({ status: false, message: "Plan does not exists!!" });
    }

    await coinPlan.deleteOne();

    return res.status(200).json({ status: true, message: "data deleted successfully!!" });
  } catch (error) {
    return res.status(500).json({
      status: false,
      message: error.message || "Internal Server Error!!",
    });
  }
};

//activate Inactivate Switch
exports.activeInactive = async (req, res) => {
  try {
    if (!req.query.planId) {
      return res.status(200).json({ status: false, message: "coin planId is required!!" });
    }

    const coinPlan = await CoinPlan.findById(req.query.planId);
    if (!coinPlan) {
      return res.status(200).json({ status: false, message: "Plan does not exists!!" });
    }

    coinPlan.isActive = !coinPlan.isActive;
    await coinPlan.save();

    return res.status(200).json({
      status: true,
      message: "Success!!",
      coinPlan,
    });
  } catch (error) {
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};

//create coinHistory for android
exports.createHistory = async (req, res) => {
  try {
    const { userId, coinPlanId, customCoin, amount, paymentGateway } = req.body || {};
    if (!userId || (!coinPlanId && !customCoin && !amount) || !paymentGateway) {
      return res.status(400).json({
        status: false,
        message: "Oops!! Invalid details!!",
      });
    }
    if (!mongoose.Types.ObjectId.isValid(userId)) {
      return res.status(400).json({ status: false, message: "Invalid userId!!" });
    }
    if (req.user && String(req.user._id) !== String(userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot credit another user." });
    }

    const isInternalVerified = Boolean(req._internalVerified);
    if (!isInternalVerified && !coinPlanId) {
      return res.status(400).json({
        status: false,
        message: "A valid coinPlanId and verified payment receipt are required.",
      });
    }
    if (coinPlanId && !mongoose.Types.ObjectId.isValid(coinPlanId)) {
      return res.status(400).json({ status: false, message: "Invalid coinPlanId!!" });
    }

    const user = await User.findById(userId);
    let coinPlan = null;
    if (coinPlanId) {
      coinPlan = await CoinPlan.findById(coinPlanId);
      if (!coinPlan) {
        return res.status(404).json({ status: false, message: "CoinPlan does not exist!!" });
      }
    }

    if (!user) {
      return res.json({
        status: false,
        message: "User does not exist!!",
      });
    }

    let baseCoin = 0;
    let dollarAmount = 0;

    if (coinPlan) {
      baseCoin = coinPlan.coin + (coinPlan.extraCoin || 0);
      dollarAmount = coinPlan.dollar || 0;
    } else if (isInternalVerified && customCoin) {
      baseCoin = parseInt(customCoin);
      dollarAmount = amount ? parseFloat(amount) : Math.round(baseCoin / 10);
    } else if (isInternalVerified && amount) {
      dollarAmount = parseFloat(amount);
      baseCoin = Math.round(dollarAmount * 10); // 100 INR = 1000 Diamonds
    }

    if (!Number.isFinite(baseCoin) || baseCoin <= 0) {
      return res.status(400).json({
        status: false,
        message: "Invalid coin amount!!",
      });
    }

    let verifiedTxId = req._internalTxId || null;
    if (!isInternalVerified) {
      let verification;
      try {
        verification = await verifyGatewayPayment({ req, coinPlan, expectedDollar: dollarAmount });
      } catch (verifyErr) {
        const msg = (verifyErr.response && verifyErr.response.data && verifyErr.response.data.error && verifyErr.response.data.error.message) || verifyErr.message || "Gateway verification failed.";
        return res.status(403).json({ status: false, message: msg });
      }
      if (!verification || !verification.ok) {
        return res.status((verification && verification.statusCode) || 403).json({
          status: false,
          message: (verification && verification.message) || "Payment verification failed.",
        });
      }
      verifiedTxId = verification.transactionId;
    }

    let totalCoin = baseCoin;

    // Tiered Recharge Bonus based on Level
    if (user.level >= 91) {
      totalCoin += Math.floor(baseCoin * 0.15); // SVIP 5: 15%
    } else if (user.level >= 81) {
      totalCoin += Math.floor(baseCoin * 0.10); // SVIP 4: 10%
    } else if (user.level >= 71) {
      totalCoin += Math.floor(baseCoin * 0.07); // SVIP 3: 7%
    } else if (user.level >= 61) {
      totalCoin += Math.floor(baseCoin * 0.05); // SVIP 2: 5%
    } else if (user.level >= 51) {
      totalCoin += Math.floor(baseCoin * 0.03); // SVIP 1: 3%
    }

    const updatedPurchasedCoin = (user.purchasedCoin || 0) + baseCoin;
    const updatedVipExp = (user.vipExp || 0) + baseCoin;

    const { calculateLevel, calculateVipLevel } = require("../../util/levelConfig");
    const newLevel = calculateLevel(updatedPurchasedCoin);
    const newVipLevel = calculateVipLevel(updatedVipExp);

    const setFields = {
      isCoinPlan: true,
      "plan.planStartDate": new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" }),
    };
    if (coinPlan) setFields["plan.coinPlanId"] = coinPlan._id;
    if (newLevel > (user.level || 0)) setFields.level = newLevel;
    if (newVipLevel > 0) {
      setFields.vipLevel = Math.max(user.vipLevel || 0, newVipLevel);
      setFields.isVip = true;
      if (!user.vipExpiry || new Date(user.vipExpiry) < new Date()) {
        const expDate = new Date();
        expDate.setDate(expDate.getDate() + 30);
        setFields.vipExpiry = expDate;
      }
    }

    const history = new History();
    history.userId = user._id;
    if (coinPlan) {
      history.coinPlanId = coinPlan._id;
    }
    history.coin = totalCoin;
    history.diamond = totalCoin;
    history.dollar = dollarAmount;
    history.type = 2;
    history.paymentGateway = paymentGateway; // 1.GooglePlay 2.RazorPay 3.Stripe 4.PAYU
    history.transactionId = verifiedTxId;
    history.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    // Claim the unique transactionId BEFORE crediting user balance to prevent concurrent double-credits
    try {
      await history.save();
    } catch (saveErr) {
      if (saveErr && saveErr.code === 11000) {
        return res.status(409).json({
          status: false,
          message: "Payment already credited.",
        });
      }
      throw saveErr;
    }

    let updatedUser;
    try {
      updatedUser = await User.findByIdAndUpdate(
        user._id,
        {
          $inc: {
            coin: totalCoin,
            diamond: totalCoin,
            purchasedCoin: baseCoin,
            vipExp: baseCoin,
          },
          $set: setFields,
        },
        { new: true }
      );
      if (!updatedUser) {
        await History.deleteOne({ _id: history._id }).catch(() => {});
        return res.status(404).json({
          status: false,
          message: "User does not exist!!",
        });
      }
    } catch (creditErr) {
      await History.deleteOne({ _id: history._id }).catch(() => {});
      throw creditErr;
    }

    return res.json({
      status: true,
      message: "Success!!",
      history,
      currentCoin: updatedUser.coin,
      currentDiamond: updatedUser.diamond,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};

// all purchase coinHistory for admin
exports.purchaseHistory = async (req, res) => {
  try {
    const start = req.query.start ? parseInt(req.query.start) : 1;
    const limit = req.query.limit ? parseInt(req.query.limit) : 10;
    const addFieldQuery_ = {
      shortDate: {
        $toDate: { $arrayElemAt: [{ $split: ["$date", ", "] }, 0] },
      },
    };

    let dateFilterQuery = {};

    if (req.query.startDate && req.query.endDate) {
      sDate = req.query.startDate + "T00:00:00.000Z";
      eDate = req.query.endDate + "T00:00:00.000Z";

      dateFilterQuery = {
        shortDate: { $gte: new Date(sDate), $lte: new Date(eDate) },
      };
    }

    const history = await History.aggregate([
      { $match: { type: 2, coinPlanId: { $ne: null } } },
      {
        $addFields: addFieldQuery_,
      },
      {
        $match: dateFilterQuery,
      },
      {
        $sort: { date: -1 },
      },
      {
        $lookup: {
          from: "users",
          localField: "userId",
          foreignField: "_id",
          as: "user",
        },
      },
      {
        $unwind: {
          path: "$user",
          preserveNullAndEmptyArrays: false,
        },
      },
      {
        $lookup: {
          from: "coinplans",
          localField: "coinPlanId",
          foreignField: "_id",
          as: "coinPlan",
        },
      },
      {
        $unwind: {
          path: "$coinPlan",
          preserveNullAndEmptyArrays: false,
        },
      },
      {
        $project: {
          paymentGateway: 1,
          name: "$user.name",
          purchaseDate: "$date",
          analyticDate: 1,
          coin: 1,
          dollar: 1,
        },
      },
      {
        $facet: {
          history: [
            { $skip: (start - 1) * limit }, //how many records you want to skip
            { $limit: limit },
          ],
          pageInfo: [
            { $group: { _id: null, totalRecord: { $sum: 1 } } }, //get total records count
          ],
          planCoin: [
            {
              $group: {
                _id: null,
                totalCoin: {
                  $sum: "$coin",
                },
                totalDollar: {
                  $sum: "$dollar",
                },
              },
            },
          ],
        },
      },
    ]);

    return res.status(200).json({
      status: true,
      message: "Success!!",
      total: history[0].pageInfo.length > 0 ? history[0].pageInfo[0].totalRecord : 0,
      totalCoin: history[0].planCoin.length > 0 ? history[0].planCoin[0].totalCoin : 0,
      totalDollar: history[0].planCoin.length > 0 ? history[0].planCoin[0].totalDollar : 0,
      history: history[0].history,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};
