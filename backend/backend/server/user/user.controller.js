// Required User Model
const User = require("./user.model");
const EmailOtp = require("./emailOtp.model");
const crypto = require("crypto");

//config
const config = require("../../config");

//import model
const History = require("../history/history.model");
const Block = require("../block/block.model");
const Post = require("../post/post.model");
const UserGift = require("../userGift/userGift.model");
const Comment = require("../comment/comment.model");
const Like = require("../like/like.model");
const Chat = require("../chat/chat.model");
const ChatTopic = require("../chatTopic/chatTopic.model");
const Follow = require("../follow/follow.model");
const LiveUser = require("../liveUser/liveUser.model");
const LiveHistory = require("../liveStreamingHistory/liveStreamingHistory.model");
const Notification = require("../notification/notification.model");
const LiveView = require("../liveView/liveView.model");
const Redeem = require("../redeem/redeem.model");
const Report = require("../report/report.model");
const WithDrawRequest = require("../withDrawRequest/withDrawRequest.model");
const VerificationRequest = require("../verification/verification.model");
const notificationUtil = require("../../util/notification");
const VIPPlan = require("../vipPlan/vipplan.model");
const BannedUser = require("../bannedUser/bannedUser.model");
const AppAsset = require("../appAsset/appAsset.model");
const { resolveAssetUrl, ensureSeeded } = require("../appAsset/appAsset.controller");
const {
  effectiveVipLevel,
  getProfileMediaLimits,
  getSoulmateMaxSlots,
  getVipTierSummary,
} = require("../liveUser/roomLevelRules");

//fs
const fs = require("fs");
const path = require("path");

//moment
const moment = require("moment");

//mongoose
const mongoose = require("mongoose");
const jwt = require("jsonwebtoken");
const withDrawRequestModel = require("../withDrawRequest/withDrawRequest.model");

const signUserJwt = (user) => {
  if (!config.JWT_SECRET || !user || !user._id) return undefined;
  return jwt.sign(
    { _id: user._id.toString() },
    config.JWT_SECRET,
    { expiresIn: config.JWT_EXPIRE || "30d" }
  );
};

const {
  isOwnerEmail,
  isOwnerUser,
  isCoAdminEmail,
  isCoAdminUser,
} = require("../appAdmin/roleAccess.helper");

async function verifyFirebaseIdToken(idToken) {
  if (!idToken || typeof idToken !== "string" || !idToken.trim()) {
    return { ok: false, error: "Verified Firebase idToken is required." };
  }
  const token = idToken.trim();
  try {
    const firebaseAdmin = require("firebase-admin");
    if (firebaseAdmin && firebaseAdmin.apps && firebaseAdmin.apps.length > 0 && typeof firebaseAdmin.auth === "function") {
      const decoded = await firebaseAdmin.auth().verifyIdToken(token);
      return { ok: true, decoded };
    }
    try {
      const initialized = await require("../../util/privateKey");
      if (initialized && typeof initialized.auth === "function") {
        const decoded = await initialized.auth().verifyIdToken(token);
        return { ok: true, decoded };
      }
    } catch (_initErr) {
      // Fallback to firebaseAdmin.auth() if already mocked/configured without apps[]
    }
    if (firebaseAdmin && typeof firebaseAdmin.auth === "function") {
      const decoded = await firebaseAdmin.auth().verifyIdToken(token);
      return { ok: true, decoded };
    }
    return { ok: false, error: "Firebase Auth verifier unavailable." };
  } catch (err) {
    return { ok: false, error: err.message || "Invalid or expired Firebase idToken." };
  }
}

async function execLeanFindOne(model, query) {
  const res = model.findOne(query);
  if (!res) return null;
  if (typeof res.select === "function") {
    const selected = res.select("_id");
    return selected && typeof selected.lean === "function" ? await selected.lean() : await selected;
  }
  return typeof res.lean === "function" ? await res.lean() : await res;
}

async function isPrivilegedLoginTarget({ email, user }) {
  const emailNorm = email ? String(email).toLowerCase().trim() : "";
  if (emailNorm && (isOwnerEmail(emailNorm) || isCoAdminEmail(emailNorm))) {
    return true;
  }
  if (user && (user.isAppAdmin === true || user.isAdmin === true || user.isAgent === true || isOwnerUser(user) || isCoAdminUser(user))) {
    return true;
  }
  if (emailNorm) {
    const Admin = require("../admin/admin.model");
    const AppAdminEmail = require("../appAdmin/appAdminEmail.model");
    const [sysAdmin, appAdminEmail] = await Promise.all([
      execLeanFindOne(Admin, { email: emailNorm, role: { $in: [0, 1, 2] } }),
      execLeanFindOne(AppAdminEmail, { email: emailNorm, revokedByPrimaryOwner: { $ne: true } }),
    ]);
    if (sysAdmin || appAdminEmail) return true;
  }
  return false;
}

async function enforceIdTokenForAuth({ req, emailNorm, loginTypeNum, user }) {
  const isPrivileged = await isPrivilegedLoginTarget({ email: emailNorm, user });
  const strictAuth = process.env.STRICT_CLIENT_AUTH !== "false";
  const needsToken = isPrivileged || (loginTypeNum === 1 && strictAuth);
  if (!needsToken) return { ok: true };

  const idToken = req.body.idToken || req.body.firebaseToken || req.body.googleIdToken;
  const verifyResult = await verifyFirebaseIdToken(idToken);
  if (!verifyResult.ok) {
    return {
      ok: false,
      statusCode: 401,
      message: isPrivileged
        ? "Verified Firebase ID token is required for privileged account authentication."
        : "Verified Firebase ID token is required for Google/email authentication.",
    };
  }
  const decoded = verifyResult.decoded || {};
  const tokenEmail = typeof decoded.email === "string" ? decoded.email.toLowerCase().trim() : "";
  if (!tokenEmail || (emailNorm && tokenEmail !== emailNorm)) {
    return {
      ok: false,
      statusCode: 401,
      message: "Firebase ID token email does not match the requested account.",
    };
  }
  if (decoded.email_verified === false) {
    return {
      ok: false,
      statusCode: 401,
      message: "Email must be verified before signing in.",
    };
  }
  return { ok: true, decoded };
}

const findBannedMatch = async ({ email, uniqueId }) => {
  const emailNorm = email ? String(email).toLowerCase().trim() : null;
  // Never falsely block Owner / Co-Admin emails or match shared Android Build.ID strings (`identity`)
  if (emailNorm && (isOwnerEmail(emailNorm) || isCoAdminEmail(emailNorm))) {
    return null;
  }
  const banCriteria = [];
  if (emailNorm) banCriteria.push({ email: emailNorm });
  if (uniqueId !== undefined && uniqueId !== null && uniqueId !== "" && !Number.isNaN(Number(uniqueId))) {
    banCriteria.push({ uniqueId: Number(uniqueId) });
  }
  if (banCriteria.length === 0) return null;
  return BannedUser.findOne({ $or: banCriteria });
};

const escapeEmailRegex = (str) => String(str).replace(/[.*+?^${}()|[\]\\]/g, "\\$&");

const findUserByEmailCaseInsensitive = async (emailNorm) => {
  if (!emailNorm) return null;
  return User.findOne({
    email: { $regex: new RegExp("^" + escapeEmailRegex(emailNorm) + "$", "i") },
  }).sort({ isDeleted: 1, createdAt: 1 });
};

const generateUniqueId = async () => {
  const randomChars = "0123456789";
  for (let attempt = 0; attempt < 15; attempt++) {
    let uniqueId = "";
    for (let i = 0; i < 8; i++) {
      uniqueId += randomChars.charAt(Math.floor(Math.random() * randomChars.length));
    }
    const exists = await User.exists({ uniqueId });
    if (!exists) return uniqueId;
  }
  return String(Date.now()).slice(-8);
};

const hashEmailOtp = (emailNorm, otp) =>
  crypto.createHash("sha256").update(`${emailNorm}:${String(otp).trim()}`).digest("hex");

const userFunction = async (user, data_) => {
  const data = data_.body;
  const file = data_.file;

  user.name = data.name ? data.name : user.name;
  user.country = data.country ? data.country.toLowerCase().trim() : user.country;
  user.bio = data.bio ? data.bio : user.bio;
  user.identity = data.identity ? data.identity : user.identity;
  user.fcm_token = data.fcm_token;
  user.loginType = data.loginType ? data.loginType : user.loginType;
  user.platformType = data.platformType ? data.platformType : user.platformType;

  user.email = data.email ? data.email.toLowerCase().trim() : user.email;
  user.gender = data.gender ? data.gender.toLowerCase().trim() : !user.gender ? "male" : user.gender;

  user.mobileNumber = data.mobileNumber ? data.mobileNumber : user.mobileNumber;

  if (data.loginType == 0 || data.loginType == 1) {
    if (file) {
      user.profileImage = config.baseURL + file.path;
    } else if (data.profileImage) {
      user.profileImage = data.profileImage;
    } else if (user.isNew || !user.profileImage) {
      user.profileImage = data.gender === "female"
        ? `${config.baseURL}storage/female.png`
        : `${config.baseURL}storage/male.png`;
    }
  }

  if (data.age !== undefined && data.age !== "") {
    const age = parseInt(data.age);
    if (!isNaN(age)) user.age = age;
  }
  if (user.isNew) {
    user.coin = 0;
    user.diamond = 0;
  }

  const { isPrimaryOwnerUser: isPrimaryOwnerFn } = require("../appAdmin/roleAccess.helper");
  if ((isOwnerUser(user) || isCoAdminUser(user)) && (isPrimaryOwnerFn(user) || user.adminRevokedByOwner !== true)) {
    user.isAppAdmin = true;
    user.isAdmin = true;
    user.isBlock = false;
    user.isDeleted = false;
    user.isApproved = true;
  } else if (user.adminRevokedByOwner === true && !isPrimaryOwnerFn(user)) {
    user.isAppAdmin = false;
    user.isAdmin = false;
  }

  await user.save();
  return user;
};



// [App]
exports.userSignup = async (req, res) => {
  try {
    // Check if account email/uniqueId is permanently banned
    const isBanned = await findBannedMatch({
      email: req.body.email,
      uniqueId: req.body.uniqueId,
    });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    // identity is only strictly required for identity-based login (type 0)
    // for Email login (type 1), email is the primary search key
    if (req.body.loginType == 0 && !req.body.identity) {
      return res.status(200).json({ status: false, message: "Oops ! Invalid details. Identity is required for this login type." });
    }
    if (req.body.loginType === undefined || req.body.loginType === null || req.body.loginType === "") {
      return res.status(200).json({ status: false, message: "Oops ! Invalid details. Login type is required." });
    }
    const signupLoginType = Number(req.body.loginType);
    if (signupLoginType !== 0 && signupLoginType !== 1) {
      return res.status(200).json({ status: false, message: "Oops ! Invalid loginType." });
    }
    const normalizedSignupEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    if (!normalizedSignupEmail) {
      return res.status(200).json({ status: false, message: "Email is required." });
    }

    const signupTokenCheck = await enforceIdTokenForAuth({
      req,
      emailNorm: normalizedSignupEmail,
      loginTypeNum: signupLoginType,
      user: null,
    });
    if (!signupTokenCheck.ok) {
      return res.status(signupTokenCheck.statusCode).json({
        status: false,
        message: signupTokenCheck.message,
      });
    }

    // agentCode check for new registration (Optional)
    const Admin = require("../admin/admin.model");
    let agent = null;
    if (req.body.agentCode) {
      agent = await Admin.findOne({ uniqueId: req.body.agentCode, role: 2 });
      if (!agent) {
        return res.status(200).json({ status: false, message: "Invalid Agent referral code!" });
      }
    }

    // Check if user already exists (case-insensitive email match prevents duplicate accounts)
    let userQuery = await findUserByEmailCaseInsensitive(normalizedSignupEmail);
    if (!userQuery && signupLoginType === 0 && req.body.identity) {
      userQuery = await User.findOne({ identity: req.body.identity, email: normalizedSignupEmail });
    }

    if (userQuery) {
      return res.status(200).json({ status: false, message: "User already exists. Please login." });
    }

    const newUser = new User();
    if (agent) {
      newUser.agentId = agent._id;
    }

    newUser.uniqueId = await generateUniqueId();

    const dates = new Date();
    newUser.date = moment(dates).format("YYYY-MM-DD, HH:mm:ss A");
    newUser.isApproved = true;

    const user_ = await userFunction(newUser, req);

    // Send Notifications
    notificationUtil.sendFCMNotification(
      req.body.fcm_token,
      "Registration Successful",
      "Thank you for registering. Your account has been approved and you can now log in to the application."
    );

    if (user_.email) {
      notificationUtil.sendEmailNotification(
        user_.email,
        "Welcome to Chat All U Can - Registration Successful",
        `Hi ${user_.name || "User"},\n\nWelcome to our application! Thank you for registering with us. Your account has been automatically approved and is ready to use.\n\nHere are your account details for reference:\n- Email: ${user_.email}\n- Unique ID: ${user_.uniqueId}\n\nPlease keep these credentials safe and do not share them with anyone else.\n\nBest Regards,\nChat All U Can Team`
      );
    }

    return res.status(200).json({
      status: true,
      message: "Signup Success.",
      user: user_,
      token: signUserJwt(user_),
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [App] Send 6-digit Email OTP
exports.sendEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    if (!rawEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(rawEmail)) {
      return res.status(400).json({ status: false, message: "Please enter a valid email address." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const existing = await EmailOtp.findOne({ email: rawEmail });
    if (existing && existing.lastSentAt && Date.now() - new Date(existing.lastSentAt).getTime() < 55 * 1000) {
      const waitSec = Math.ceil((55 * 1000 - (Date.now() - new Date(existing.lastSentAt).getTime())) / 1000);
      return res.status(429).json({
        status: false,
        message: `Please wait ${waitSec}s before requesting another OTP.`,
      });
    }

    const otp = String(crypto.randomInt(100000, 1000000));
    const otpHash = hashEmailOtp(rawEmail, otp);
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000);

    await EmailOtp.findOneAndUpdate(
      { email: rawEmail },
      { email: rawEmail, otpHash, attempts: 0, lastSentAt: new Date(), expiresAt },
      { upsert: true, new: true }
    );

    const mailRes = await notificationUtil.sendEmailNotification(
      rawEmail,
      "Chat All U Can - Your Login OTP",
      `Your verification code is: ${otp}\n\nThis code is valid for 10 minutes. Do not share it with anyone.`
    );
    if (mailRes && mailRes.status === false) {
      return res.status(500).json({ status: false, message: "Failed to send OTP email. Please try again." });
    }

    return res.status(200).json({
      status: true,
      message: "OTP sent to your email address.",
      expiresInSeconds: 600,
    });
  } catch (error) {
    console.log("sendEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Failed to send OTP" });
  }
};

// [App] Verify 6-digit Email OTP & Log In (returns existing account for email)
exports.verifyEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    const rawOtp = req.body.otp !== undefined && req.body.otp !== null ? String(req.body.otp).trim() : "";

    if (!rawEmail || !rawOtp) {
      return res.status(400).json({ status: false, message: "Email and OTP are required." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const otpDoc = await EmailOtp.findOne({ email: rawEmail });
    if (!otpDoc || !otpDoc.expiresAt || new Date(otpDoc.expiresAt).getTime() < Date.now()) {
      return res.status(401).json({ status: false, message: "OTP expired or not requested. Please request a new OTP." });
    }

    if ((otpDoc.attempts || 0) >= 5) {
      await EmailOtp.deleteOne({ _id: otpDoc._id });
      return res.status(429).json({ status: false, message: "Too many failed attempts. Please request a new OTP." });
    }

    const expectedHash = hashEmailOtp(rawEmail, rawOtp);
    if (otpDoc.otpHash !== expectedHash) {
      await EmailOtp.updateOne({ _id: otpDoc._id }, { $inc: { attempts: 1 } });
      return res.status(401).json({ status: false, message: "Invalid OTP. Please check and try again." });
    }

    await EmailOtp.deleteOne({ _id: otpDoc._id });

    const user = await findUserByEmailCaseInsensitive(rawEmail);
    if (user) {
      if (user.isBlock) {
        return res.status(200).json({ status: false, message: "You are blocked by the admin." });
      }
      if (user.isDeleted) {
        const vipLv = effectiveVipLevel(user);
        const usedRecoveries = Number(user.idDeleteRecoverCount || 0);
        const wantRecover = req.body.recoverDeleted === true || req.body.recoverDeleted === "true";
        if (vipLv >= 16 && usedRecoveries < 3) {
          if (wantRecover) {
            user.isDeleted = false;
            user.deletedAt = null;
            user.idDeleteRecoverCount = usedRecoveries + 1;
            await user.save();
          } else {
            return res.status(200).json({
              status: false,
              canRecoverId: true,
              userId: user._id,
              remainingRecoveries: 3 - usedRecoveries,
              message: `This VIP 16 ID was deleted. Recover it now (${3 - usedRecoveries} recoveries left)!`,
            });
          }
        } else {
          return res.status(200).json({
            status: false,
            message: "This account has been deleted and recovery limit is exhausted.",
          });
        }
      }
      if (!user.isApproved) {
        return res.status(200).json({ status: false, message: "Your account is pending approval. Please contact admin.", isApproved: false });
      }

      req.body.loginType = req.body.loginType || "1";
      req.body.email = rawEmail;
      const user_ = await userFunction(user, req);

      return res.status(200).json({
        status: true,
        message: "OTP Login Success",
        user: user_,
        token: signUserJwt(user_),
      });
    }

    if (req.body.requireExisting === true || req.body.requireExisting === "true") {
      return res.status(200).json({
        status: false,
        isRegistrationRequired: true,
        message: "No account found with this email. Please sign up first.",
      });
    }

    const newUser = new User();
    newUser.uniqueId = await generateUniqueId();
    newUser.date = moment(new Date()).format("YYYY-MM-DD, HH:mm:ss A");
    newUser.isApproved = true;
    req.body.loginType = req.body.loginType || "1";
    req.body.email = rawEmail;
    if (!req.body.name) req.body.name = rawEmail.split("@")[0];
    if (!req.body.gender) req.body.gender = "male";
    if (!req.body.country) req.body.country = "Global";

    const newUser_ = await userFunction(newUser, req);
    return res.status(200).json({
      status: true,
      message: "OTP Verified & Account Created",
      user: newUser_,
      token: signUserJwt(newUser_),
    });
  } catch (error) {
    console.log("verifyEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};



// [App]
exports.userLogin = async (req, res) => {
  try {
    // Check if account email/uniqueId is permanently banned
    const isBanned = await findBannedMatch({
      email: req.body.email,
      uniqueId: req.body.uniqueId,
    });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    // identity is only strictly required for identity-based login (type 0)
    // for Email login (type 1), we rely on the email field
    if (req.body.loginType == 0 && !req.body.identity) {
      return res.status(200).json({ status: false, message: "Oops ! Invalid details. Identity is required for this login type." });
    }
    if (req.body.loginType === undefined || req.body.loginType === null || req.body.loginType === "") {
      return res.status(200).json({ status: false, message: "Oops ! Invalid details. Login type is required." });
    }
    const loginTypeNum = Number(req.body.loginType);
    if (loginTypeNum !== 0 && loginTypeNum !== 1) {
      return res.status(200).json({ status: false, message: "Oops ! Invalid loginType." });
    }
    const normalizedLoginEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";

    let userQuery;

    if (loginTypeNum === 0) {
      if (!req.body.identity || !normalizedLoginEmail) {
        return res.status(200).json({ status: false, message: "identity and email must be required....!" });
      }

      userQuery = await findUserByEmailCaseInsensitive(normalizedLoginEmail);
      if (!userQuery) {
        userQuery = await User.findOne({ identity: req.body.identity, email: normalizedLoginEmail });
      }
    } else {
      if (!normalizedLoginEmail) {
        return res.status(200).json({ status: false, message: "email must be requried." });
      }

      userQuery = await findUserByEmailCaseInsensitive(normalizedLoginEmail);
    }

    const user = userQuery;

    const loginTokenCheck = await enforceIdTokenForAuth({
      req,
      emailNorm: normalizedLoginEmail,
      loginTypeNum,
      user,
    });
    if (!loginTokenCheck.ok) {
      return res.status(loginTokenCheck.statusCode).json({
        status: false,
        message: loginTokenCheck.message,
      });
    }

    if (user) {
      if (user.isBlock) {
        return res.status(200).json({ status: false, message: "You are blocked by the admin." });
      }

      if (user.isDeleted) {
        const vipLv = effectiveVipLevel(user);
        const usedRecoveries = Number(user.idDeleteRecoverCount || 0);
        const wantRecover = req.body.recoverDeleted === true || req.body.recoverDeleted === "true";
        if (vipLv >= 16 && usedRecoveries < 3) {
          if (wantRecover) {
            user.isDeleted = false;
            user.deletedAt = null;
            user.idDeleteRecoverCount = usedRecoveries + 1;
            await user.save();
          } else {
            return res.status(200).json({
              status: false,
              canRecoverId: true,
              userId: user._id,
              remainingRecoveries: 3 - usedRecoveries,
              message: `This VIP 16 ID was deleted. Recover it now (${3 - usedRecoveries} recoveries left)!`,
            });
          }
        } else {
          return res.status(200).json({
            status: false,
            message: "This account has been deleted and recovery limit is exhausted.",
          });
        }
      }

      if (!user.isApproved) {
        return res.status(200).json({ status: false, message: "Your account is pending approval. Please contact admin.", isApproved: false });
      }

      const user_ = await userFunction(user, req);

      return res.status(200).json({
        status: true,
        message: "Login Success",
        user: user_,
        token: signUserJwt(user_),
      });
    } else {
      if (req.body.requireExisting === true || req.body.requireExisting === "true") {
        return res.status(200).json({
          status: false,
          isRegistrationRequired: true,
          message: "No account found with this email. Please create a new account.",
        });
      }

      const newUser = new User();
      newUser.uniqueId = await generateUniqueId();
      const dates = new Date();
      newUser.date = moment(dates).format("YYYY-MM-DD, HH:mm:ss A");
      newUser.isApproved = true;

      // Ensure a default name is generated from email if empty
      if (!req.body.name && req.body.email) {
        req.body.name = req.body.email.split('@')[0];
      }
      // Ensure default gender is set if not provided
      if (!req.body.gender) {
        req.body.gender = "male";
      }
      // Ensure default country is set if not provided
      if (!req.body.country) {
        req.body.country = "Global";
      }

      const newUser_ = await userFunction(newUser, req);

      return res.status(200).json({
        status: true,
        message: "Login and Auto-Registration Success",
        user: newUser_,
        token: signUserJwt(newUser_),
      });
    }
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [App] Send 6-digit Email OTP
exports.sendEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    if (!rawEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(rawEmail)) {
      return res.status(400).json({ status: false, message: "Please enter a valid email address." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const existing = await EmailOtp.findOne({ email: rawEmail });
    if (existing && existing.lastSentAt && Date.now() - new Date(existing.lastSentAt).getTime() < 55 * 1000) {
      const waitSec = Math.ceil((55 * 1000 - (Date.now() - new Date(existing.lastSentAt).getTime())) / 1000);
      return res.status(429).json({
        status: false,
        message: `Please wait ${waitSec}s before requesting another OTP.`,
      });
    }

    const otp = String(crypto.randomInt(100000, 1000000));
    const otpHash = hashEmailOtp(rawEmail, otp);
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000);

    await EmailOtp.findOneAndUpdate(
      { email: rawEmail },
      { email: rawEmail, otpHash, attempts: 0, lastSentAt: new Date(), expiresAt },
      { upsert: true, new: true }
    );

    const mailRes = await notificationUtil.sendEmailNotification(
      rawEmail,
      "Chat All U Can - Your Login OTP",
      `Your verification code is: ${otp}\n\nThis code is valid for 10 minutes. Do not share it with anyone.`
    );
    if (mailRes && mailRes.status === false) {
      return res.status(500).json({ status: false, message: "Failed to send OTP email. Please try again." });
    }

    return res.status(200).json({
      status: true,
      message: "OTP sent to your email address.",
      expiresInSeconds: 600,
    });
  } catch (error) {
    console.log("sendEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Failed to send OTP" });
  }
};

// [App] Verify 6-digit Email OTP & Log In (returns existing account for email)
exports.verifyEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    const rawOtp = req.body.otp !== undefined && req.body.otp !== null ? String(req.body.otp).trim() : "";

    if (!rawEmail || !rawOtp) {
      return res.status(400).json({ status: false, message: "Email and OTP are required." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const otpDoc = await EmailOtp.findOne({ email: rawEmail });
    if (!otpDoc || !otpDoc.expiresAt || new Date(otpDoc.expiresAt).getTime() < Date.now()) {
      return res.status(401).json({ status: false, message: "OTP expired or not requested. Please request a new OTP." });
    }

    if ((otpDoc.attempts || 0) >= 5) {
      await EmailOtp.deleteOne({ _id: otpDoc._id });
      return res.status(429).json({ status: false, message: "Too many failed attempts. Please request a new OTP." });
    }

    const expectedHash = hashEmailOtp(rawEmail, rawOtp);
    if (otpDoc.otpHash !== expectedHash) {
      await EmailOtp.updateOne({ _id: otpDoc._id }, { $inc: { attempts: 1 } });
      return res.status(401).json({ status: false, message: "Invalid OTP. Please check and try again." });
    }

    await EmailOtp.deleteOne({ _id: otpDoc._id });

    const user = await findUserByEmailCaseInsensitive(rawEmail);
    if (user) {
      if (user.isBlock) {
        return res.status(200).json({ status: false, message: "You are blocked by the admin." });
      }
      if (user.isDeleted) {
        const vipLv = effectiveVipLevel(user);
        const usedRecoveries = Number(user.idDeleteRecoverCount || 0);
        const wantRecover = req.body.recoverDeleted === true || req.body.recoverDeleted === "true";
        if (vipLv >= 16 && usedRecoveries < 3) {
          if (wantRecover) {
            user.isDeleted = false;
            user.deletedAt = null;
            user.idDeleteRecoverCount = usedRecoveries + 1;
            await user.save();
          } else {
            return res.status(200).json({
              status: false,
              canRecoverId: true,
              userId: user._id,
              remainingRecoveries: 3 - usedRecoveries,
              message: `This VIP 16 ID was deleted. Recover it now (${3 - usedRecoveries} recoveries left)!`,
            });
          }
        } else {
          return res.status(200).json({
            status: false,
            message: "This account has been deleted and recovery limit is exhausted.",
          });
        }
      }
      if (!user.isApproved) {
        return res.status(200).json({ status: false, message: "Your account is pending approval. Please contact admin.", isApproved: false });
      }

      req.body.loginType = req.body.loginType || "1";
      req.body.email = rawEmail;
      const user_ = await userFunction(user, req);

      return res.status(200).json({
        status: true,
        message: "OTP Login Success",
        user: user_,
        token: signUserJwt(user_),
      });
    }

    if (req.body.requireExisting === true || req.body.requireExisting === "true") {
      return res.status(200).json({
        status: false,
        isRegistrationRequired: true,
        message: "No account found with this email. Please sign up first.",
      });
    }

    const newUser = new User();
    newUser.uniqueId = await generateUniqueId();
    newUser.date = moment(new Date()).format("YYYY-MM-DD, HH:mm:ss A");
    newUser.isApproved = true;
    req.body.loginType = req.body.loginType || "1";
    req.body.email = rawEmail;
    if (!req.body.name) req.body.name = rawEmail.split("@")[0];
    if (!req.body.gender) req.body.gender = "male";
    if (!req.body.country) req.body.country = "Global";

    const newUser_ = await userFunction(newUser, req);
    return res.status(200).json({
      status: true,
      message: "OTP Verified & Account Created",
      user: newUser_,
      token: signUserJwt(newUser_),
    });
  } catch (error) {
    console.log("verifyEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};



// [App]
exports.userProfile = async (req, res) => {
  try {
    const loginUserId = req.query.loginUserId || req.query.userId;
    const profileUserId = req.query.profileUserId || req.query.userId || loginUserId;
    if (!loginUserId || !mongoose.Types.ObjectId.isValid(loginUserId) || !profileUserId || !mongoose.Types.ObjectId.isValid(profileUserId)) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }

    const loginUser = await User.findById(loginUserId);
    const profileUser = await User.findById(profileUserId);

    if (!loginUser) {
      return res.status(200).json({ status: false, message: "Login user not exist" });
    }
    if (!profileUser) {
      return res.status(200).json({ status: false, message: "profileUser user not exist" });
    }
    // const loginUser = mongoose.Types.ObjectId(req.query.loginUserId);
    // const profileUser = mongoose.Types.ObjectId(req.query.profileUserId);

    const q1 = Block.find({ from: loginUser._id });
    const array1 = q1 && typeof q1.distinct === "function"
      ? await q1.distinct("to")
      : ((await q1) || []).map((b) => b.to).filter(Boolean);
    const q2 = Block.find({ to: loginUser._id });
    const array2 = q2 && typeof q2.distinct === "function"
      ? await q2.distinct("from")
      : ((await q2) || []).map((b) => b.from).filter(Boolean);

    const blockUser = [...array1, ...array2];
    console.log(blockUser);

    const userProfile = await User.aggregate([
      {
        $match: { _id: profileUser._id },
      },
      {
        $lookup: {
          from: "posts",
          as: "userPost",
          let: { userId: profileUser._id },
          pipeline: [
            {
              $match: {
                $expr: {
                  $eq: ["$$userId", "$userId"],
                },
              },
            },
            {
              $sort: { createdAt: -1 },
            },
            {
              $lookup: {
                from: "likes",
                as: "userLike",
                let: { postId: "$_id" },
                pipeline: [
                  {
                    $match: { $expr: { $eq: ["$$postId", "$postId"] } },
                  },
                ],
              },
            },
            {
              $project: {
                _id: 1,
                description: 1,
                userId: 1,
                postImage: 1,
                video: 1,
                createdAt: 1,
                like: { $size: "$userLike" },
              },
            },
          ],
        },
      },
      {
        $lookup: {
          from: "follows",
          as: "follow",
          let: {
            fromId: profileUser._id,
          },
          pipeline: [
            {
              $match: {
                $expr: {
                  $or: [{ $eq: ["$from", "$$fromId"] }, { $eq: ["$to", "$$fromId"] }],
                },
              },
            },
            {
              $lookup: {
                from: "blocks",
                as: "isBlock",
                let: { from: "$from", to: "$to" },
                pipeline: [
                  {
                    $match: {
                      $expr: {
                        $or: [
                          {
                            $and: [{ $eq: ["$$from", "$from"] }, { $eq: ["$$to", "$to"] }],
                          },
                          {
                            $and: [{ $eq: ["$$from", "$to"] }, { $eq: ["$$to", "$from"] }],
                          },
                        ],
                      },
                    },
                  },
                ],
              },
            },
            {
              $addFields: {
                block: { $size: "$isBlock" },
              },
            },
            {
              $addFields: {
                isBlock: { $cond: [{ $gte: ["$block", 1] }, true, false] },
              },
            },
            {
              $match: { isBlock: false },
            },
          ],
        },
      },
      {
        $lookup: {
          from: "follows",
          as: "friends",
          let: {
            fromId: loginUser._id,
            toId: profileUser._id,
          },
          pipeline: [
            {
              $match: {
                $expr: {
                  $and: [{ $eq: ["$from", "$$fromId"] }, { $eq: ["$to", "$$toId"] }],
                },
              },
            },
          ],
        },
      },
      {
        $unwind: {
          path: "$friends",
          preserveNullAndEmptyArrays: true,
        },
      },
      {
        $lookup: {
          from: "users",
          localField: "closeFriends",
          foreignField: "_id",
          pipeline: [
            {
              $project: {
                name: 1,
                profileImage: 1,
                uniqueId: 1
              }
            }
          ],
          as: "closeFriendsDetails"
        }
      },
      {
        $project: {
          _id: 1,
          name: 1,
          bio: 1,
          isFake: 1,
          platformType: 1,
          email: 1,
          token: { $cond: [{ $eq: ["$token", null] }, "", "$token"] },
          channel: { $cond: [{ $eq: ["$channel", null] }, "", "$channel"] },
          mobileNumber: {
            $cond: [{ $eq: ["$mobileNumber", null] }, "", "$mobileNumber"],
          },
          profileImage: 1,
          coverImage: {
            $cond: [{ $eq: ["$coverImage", null] }, "", "$coverImage"],
          },
          dob: 1,
          diamond: 1,
          coin: 1,
          country: 1,
          isOnline: 1,
          isBusy: 1,
          isLive: 1,
          isBlock: 1,
          isApproved: 1,
          isVerified: 1,
          identity: 1,
          fcm_token: 1,
          loginType: 1,
          gender: 1,
          video: 1,
          createdAt: 1,
          userPost: 1,
          uniqueId: 1,
          purchasedCoin: { $ifNull: ["$purchasedCoin", 0] },
          level: { $ifNull: ["$level", 1] },
          wealthLevel: { $ifNull: ["$wealthLevel", 1] },
          guardianLevel: { $ifNull: ["$guardianLevel", 0] },
          charmLevel: { $ifNull: ["$charmLevel", 1] },
          honorPoints: { $ifNull: ["$honorPoints", 0] },
          honorLevel: { $ifNull: ["$honorLevel", 1] },
          spentCoin: { $ifNull: ["$spentCoin", 0] },
          isVip: { $ifNull: ["$isVip", false] },
          vipLevel: { $ifNull: ["$vipLevel", 0] },
          isAdmin: { $ifNull: ["$isAdmin", false] },
          isAppAdmin: { $ifNull: ["$isAppAdmin", false] },
          isAgent: { $ifNull: ["$isAgent", false] },
          isOfficial: { $ifNull: ["$isOfficial", false] },
          officialBadgeTitle: { $ifNull: ["$officialBadgeTitle", "Official"] },
          officialBadgeType: { $ifNull: ["$officialBadgeType", "official"] },
          unlockedOfficialBadges: { $ifNull: ["$unlockedOfficialBadges", ["official"]] },
          squadName: { $ifNull: ["$squadName", "Chat All U Can Squad !"] },
          squadLevel: { $ifNull: ["$squadLevel", 30] },
          squadImage: { $ifNull: ["$squadImage", ""] },
          currentFrame: { $ifNull: ["$currentFrame", ""] },
          purchasedFrames: { $ifNull: ["$purchasedFrames", []] },
          purchasedAnimations: { $ifNull: ["$purchasedAnimations", []] },
          equippedEntryAnimation: { $ifNull: ["$equippedEntryAnimation", ""] },
          chatBubble: { $ifNull: ["$chatBubble", ""] },
          purchasedChatBubbles: { $ifNull: ["$purchasedChatBubbles", []] },
          age: 1,
          totalGiftEarnings: { $ifNull: ["$totalGiftEarnings", 0] },
          currentDressup: { $ifNull: ["$currentDressup", "casual_tank"] },
          dressups: { $ifNull: ["$dressups", ["casual_tank"]] },
          avatarModel: { $ifNull: ["$avatarModel", "avatar_male_1"] },
          agentId: { $ifNull: ["$agentId", null] },
          vipExpiry: { $ifNull: ["$vipExpiry", null] },
          currentPendant: { $ifNull: ["$currentPendant", ""] },
          verificationTier: { $ifNull: ["$verificationTier", "none"] },
          totalViews: { $ifNull: ["$totalViews", 0] },
          // follow: 1,
          totalLike: { $sum: "$userPost.like" },
          TotalPost: { $size: "$userPost" },
          following: {
            $size: {
              $filter: {
                input: "$follow",
                cond: {
                  $eq: ["$$this.from", profileUser._id],
                },
              },
            },
          },
          followers: {
            $size: {
              $filter: {
                input: "$follow",
                cond: {
                  $eq: ["$$this.to", profileUser._id],
                },
              },
            },
          },
          friends: {
            $switch: {
              branches: [
                { case: { $eq: ["$friends.friends", true] }, then: "Friends" },
                {
                  case: { $eq: ["$friends.friends", false] },
                  then: "Following",
                },
              ],
              default: "Follow",
            },
          },
          closeFriends: "$closeFriendsDetails",
        },
      },
    ]);

    if (userProfile && userProfile[0]) {
      try {
        const AppAdminEmail = require("../appAdmin/appAdminEmail.model");
        const { isOwnerUser, isCoAdminUser, isPrimaryOwnerUser } = require("../appAdmin/roleAccess.helper");
        const Admin = require("../admin/admin.model");
        const isPrimaryOwnerProfile = isPrimaryOwnerUser(userProfile[0]);
        const isRevokedProfile = !isPrimaryOwnerProfile && userProfile[0].adminRevokedByOwner === true;

        let isAdminFlag = false;
        let isAgentFlag = userProfile[0].isAgent === true;

        if (isRevokedProfile) {
          if (userProfile[0].isAppAdmin === true || userProfile[0].isAdmin === true) {
            await User.updateOne({ _id: userProfile[0]._id }, { $set: { isAppAdmin: false, isAdmin: false } });
          }
        } else {
          isAdminFlag = userProfile[0].isAppAdmin === true || userProfile[0].isAdmin === true || isOwnerUser(userProfile[0]) || isCoAdminUser(userProfile[0]);
          if ((isOwnerUser(userProfile[0]) || isCoAdminUser(userProfile[0])) && (userProfile[0].isAppAdmin !== true || userProfile[0].isAdmin !== true)) {
            await User.updateOne({ _id: userProfile[0]._id }, { $set: { isAppAdmin: true, isAdmin: true } });
          }
        }

        if (userProfile[0].email) {
          const emailNorm = userProfile[0].email.toLowerCase().trim();
          if (!isAdminFlag && !isRevokedProfile) {
            const emailMatch = await AppAdminEmail.findOne({ email: emailNorm, revokedByPrimaryOwner: { $ne: true } });
            if (emailMatch && emailMatch.revokedByPrimaryOwner !== true) {
              isAdminFlag = true;
            } else {
              const revokedCheck = await AppAdminEmail.findOne({ email: emailNorm, revokedByPrimaryOwner: true }).select("_id").lean();
              if (!revokedCheck) {
                const sysAdmin = await Admin.findOne({ email: emailNorm, role: { $in: [0, 1] } });
                if (sysAdmin) isAdminFlag = true;
              }
            }
            if (isAdminFlag) {
              await User.updateOne({ _id: userProfile[0]._id }, { $set: { isAppAdmin: true } });
            }
          }

          if (!isAgentFlag) {
            const sysAgent = await Admin.findOne({ email: emailNorm, role: 2 });
            if (sysAgent) {
              isAgentFlag = true;
              await User.updateOne({ _id: userProfile[0]._id }, { $set: { isAgent: true } });
            }
          }
        }
        userProfile[0].isAppAdmin = isAdminFlag;
        userProfile[0].isAdmin = isAdminFlag;
        userProfile[0].isAgent = isAgentFlag;

        // Dynamic Real Level & Progression Calculation (Never fake / never hardcoded 100)
        const purchased = userProfile[0].purchasedCoin || 0;
        const spent = userProfile[0].spentCoin || 0;
        
        const thresholds = [
          0, 1000, 1100, 1200, 1300, 1400, 1500, 1600, 1700, 2000, 2200, // 0-10
          2500, 2700, 2900, 3100, 3300, 3500, 3700, 3900, 4400, 5000, // 11-20
          6000, 7000, 8000, 9000, 10000, 12000, 14000, 16000, 18000, 20000, // 21-30
          21000, 22000, 23000, 24000, 25000, 26000, 27000, 28000, 29000, 30000, // 31-40
          32000, 34000, 36000, 38000, 40000, 42000, 44000, 46000, 48000, 50000, // 41-50
          61000, 65000, 69000, 72000, 75000, 77000, 79000, 81000, 85000, 90000, // 51-60
          110000, 120000, 130000, 140000, 150000, 160000, 170000, 180000, 190000, 200000, // 61-70
          250000, 260000, 270000, 280000, 290000, 300000, 320000, 340000, 360000, 400000, // 71-80
          450000, 480000, 510000, 540000, 580000, 615000, 650000, 700000, 750000, 800000, // 81-90
          900000, 1000000, 1100000, 1200000, 1300000, 1500000, 1800000, 2100000, 2300000, 2500000 // 91-100
        ];
        let calcLevel = 1;
        for (let i = 0; i < thresholds.length; i++) {
          if (purchased >= thresholds[i]) calcLevel = i;
          else break;
        }
        userProfile[0].level = Math.max(1, Math.min(100, userProfile[0].level > 0 ? userProfile[0].level : calcLevel));
        
        // Wealth Level based on spent coins
        let calcWealth = Math.max(1, Math.floor(spent / 1000) + 1);
        userProfile[0].wealthLevel = (userProfile[0].wealthLevel && userProfile[0].wealthLevel > 1) ? userProfile[0].wealthLevel : Math.min(100, calcWealth);

        // Charm Level based on received likes/gifts
        const likes = userProfile[0].totalLike || 0;
        let calcCharm = Math.max(1, Math.floor(likes / 10) + 1);
        userProfile[0].charmLevel = (userProfile[0].charmLevel && userProfile[0].charmLevel > 1) ? userProfile[0].charmLevel : Math.min(100, calcCharm);
        userProfile[0].idName = userProfile[0].idName || (userProfile[0].uniqueId ? userProfile[0].uniqueId.toString() : "");
        userProfile[0].starBalance = userProfile[0].starBalance || 0;
        userProfile[0].vipCoinBalance = userProfile[0].vipCoinBalance || 0;
        userProfile[0].vipSummary = getVipTierSummary(effectiveVipLevel(userProfile[0]));

        let computedIntimacy = userProfile[0].intimacyScore || 0;
        if (loginUser && loginUser._id.toString() !== profileUser._id.toString()) {
          const ChatTopic = require("../chatTopic/chatTopic.model");
          const pairTopic = await ChatTopic.findOne({
            $or: [
              { senderId: loginUser._id, receiverId: profileUser._id },
              { senderId: profileUser._id, receiverId: loginUser._id },
            ],
          }).select("intimacyLevel").lean();
          if (pairTopic && pairTopic.intimacyLevel) {
            computedIntimacy = Math.max(computedIntimacy, Math.floor(pairTopic.intimacyLevel));
          }
        }
        userProfile[0].intimacyScore = computedIntimacy;
      } catch (e) {
        console.error("Error verifying admin/agent status:", e);
      }
    }

    return res.status(200).json({
      status: true,
      message: "Successfully Profile Show......!",
      userProfile: userProfile[0],
      user: userProfile[0],
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [App] Send 6-digit Email OTP
exports.sendEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    if (!rawEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(rawEmail)) {
      return res.status(400).json({ status: false, message: "Please enter a valid email address." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const existing = await EmailOtp.findOne({ email: rawEmail });
    if (existing && existing.lastSentAt && Date.now() - new Date(existing.lastSentAt).getTime() < 55 * 1000) {
      const waitSec = Math.ceil((55 * 1000 - (Date.now() - new Date(existing.lastSentAt).getTime())) / 1000);
      return res.status(429).json({
        status: false,
        message: `Please wait ${waitSec}s before requesting another OTP.`,
      });
    }

    const otp = String(crypto.randomInt(100000, 1000000));
    const otpHash = hashEmailOtp(rawEmail, otp);
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000);

    await EmailOtp.findOneAndUpdate(
      { email: rawEmail },
      { email: rawEmail, otpHash, attempts: 0, lastSentAt: new Date(), expiresAt },
      { upsert: true, new: true }
    );

    const mailRes = await notificationUtil.sendEmailNotification(
      rawEmail,
      "Chat All U Can - Your Login OTP",
      `Your verification code is: ${otp}\n\nThis code is valid for 10 minutes. Do not share it with anyone.`
    );
    if (mailRes && mailRes.status === false) {
      return res.status(500).json({ status: false, message: "Failed to send OTP email. Please try again." });
    }

    return res.status(200).json({
      status: true,
      message: "OTP sent to your email address.",
      expiresInSeconds: 600,
    });
  } catch (error) {
    console.log("sendEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Failed to send OTP" });
  }
};

// [App] Verify 6-digit Email OTP & Log In (returns existing account for email)
exports.verifyEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    const rawOtp = req.body.otp !== undefined && req.body.otp !== null ? String(req.body.otp).trim() : "";

    if (!rawEmail || !rawOtp) {
      return res.status(400).json({ status: false, message: "Email and OTP are required." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const otpDoc = await EmailOtp.findOne({ email: rawEmail });
    if (!otpDoc || !otpDoc.expiresAt || new Date(otpDoc.expiresAt).getTime() < Date.now()) {
      return res.status(401).json({ status: false, message: "OTP expired or not requested. Please request a new OTP." });
    }

    if ((otpDoc.attempts || 0) >= 5) {
      await EmailOtp.deleteOne({ _id: otpDoc._id });
      return res.status(429).json({ status: false, message: "Too many failed attempts. Please request a new OTP." });
    }

    const expectedHash = hashEmailOtp(rawEmail, rawOtp);
    if (otpDoc.otpHash !== expectedHash) {
      await EmailOtp.updateOne({ _id: otpDoc._id }, { $inc: { attempts: 1 } });
      return res.status(401).json({ status: false, message: "Invalid OTP. Please check and try again." });
    }

    await EmailOtp.deleteOne({ _id: otpDoc._id });

    const user = await findUserByEmailCaseInsensitive(rawEmail);
    if (user) {
      if (user.isBlock) {
        return res.status(200).json({ status: false, message: "You are blocked by the admin." });
      }
      if (user.isDeleted) {
        const vipLv = effectiveVipLevel(user);
        const usedRecoveries = Number(user.idDeleteRecoverCount || 0);
        const wantRecover = req.body.recoverDeleted === true || req.body.recoverDeleted === "true";
        if (vipLv >= 16 && usedRecoveries < 3) {
          if (wantRecover) {
            user.isDeleted = false;
            user.deletedAt = null;
            user.idDeleteRecoverCount = usedRecoveries + 1;
            await user.save();
          } else {
            return res.status(200).json({
              status: false,
              canRecoverId: true,
              userId: user._id,
              remainingRecoveries: 3 - usedRecoveries,
              message: `This VIP 16 ID was deleted. Recover it now (${3 - usedRecoveries} recoveries left)!`,
            });
          }
        } else {
          return res.status(200).json({
            status: false,
            message: "This account has been deleted and recovery limit is exhausted.",
          });
        }
      }
      if (!user.isApproved) {
        return res.status(200).json({ status: false, message: "Your account is pending approval. Please contact admin.", isApproved: false });
      }

      req.body.loginType = req.body.loginType || "1";
      req.body.email = rawEmail;
      const user_ = await userFunction(user, req);

      return res.status(200).json({
        status: true,
        message: "OTP Login Success",
        user: user_,
        token: signUserJwt(user_),
      });
    }

    if (req.body.requireExisting === true || req.body.requireExisting === "true") {
      return res.status(200).json({
        status: false,
        isRegistrationRequired: true,
        message: "No account found with this email. Please sign up first.",
      });
    }

    const newUser = new User();
    newUser.uniqueId = await generateUniqueId();
    newUser.date = moment(new Date()).format("YYYY-MM-DD, HH:mm:ss A");
    newUser.isApproved = true;
    req.body.loginType = req.body.loginType || "1";
    req.body.email = rawEmail;
    if (!req.body.name) req.body.name = rawEmail.split("@")[0];
    if (!req.body.gender) req.body.gender = "male";
    if (!req.body.country) req.body.country = "Global";

    const newUser_ = await userFunction(newUser, req);
    return res.status(200).json({
      status: true,
      message: "OTP Verified & Account Created",
      user: newUser_,
      token: signUserJwt(newUser_),
    });
  } catch (error) {
    console.log("verifyEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};



// [App]
exports.userProfileUpdate = async (req, res) => {
  try {
    const userId = req.query.userId || req.body.userId;
    if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }

    if (req.user && String(req.user._id) !== String(userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot update another user's profile." });
    }

    const isAdminActor = Boolean(req.admin);
    const PRIVILEGED_FIELDS = [
      "coin",
      "diamond",
      "isVip",
      "vipLevel",
      "verificationTier",
      "isVerified",
      "isBlock",
      "isAppAdmin",
      "isAdmin",
      "adminRevokedByOwner",
      "isAgent",
      "agentId",
      "currentFrame",
      "currentAnimation",
      "currentBubble",
      "currentPendant",
      "purchasedFrames",
      "purchasedAnimations",
      "purchasedBubbles",
      "purchasedCoin",
      "starBalance",
      "vipCoinBalance",
      "tags",
      "userLevel",
      "level",
      "wealthLevel",
      "spentCoin",
      "receivedGiftDiamonds",
      "totalGiftEarnings",
      "isApproved",
      "isDeleted",
    ];
    if (!isAdminActor) {
      const attemptedPrivileged = PRIVILEGED_FIELDS.filter(
        (field) => req.body && Object.prototype.hasOwnProperty.call(req.body, field) && req.body[field] !== undefined && req.body[field] !== ""
      );
      if (attemptedPrivileged.length > 0) {
        return res.status(403).json({
          status: false,
          message: `Forbidden: privileged fields (${attemptedPrivileged.join(", ")}) cannot be modified.`,
        });
      }
    }

    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User Does Not Exist...!" });
    }

    if (req.body.name !== undefined && req.body.name.toString().trim() !== "") user.name = req.body.name.toString().trim();
    if (req.body.idName !== undefined && req.body.idName.toString().trim() !== "") user.idName = req.body.idName.toString().trim();
    if (isAdminActor && req.body.email !== undefined) user.email = req.body.email;
    if (req.body.country !== undefined) user.country = req.body.country;
    if (req.body.gender !== undefined && req.body.gender.toString().trim() !== "") user.gender = req.body.gender.toString().trim();
    if (req.body.bio !== undefined) user.bio = req.body.bio.toString().trim();
    if (req.body.age !== undefined && req.body.age !== "") {
      const age = parseInt(req.body.age);
      if (!isNaN(age)) user.age = age;
    }
    if (req.body.dob !== undefined && req.body.dob.toString().trim() !== "") user.dob = req.body.dob.toString().trim();

    if (isAdminActor) {
      if (req.body.coin !== undefined && req.body.coin !== "") {
        const coin = parseInt(req.body.coin);
        if (!isNaN(coin)) user.coin = coin;
      }
      if (req.body.diamond !== undefined && req.body.diamond !== "") {
        const diamond = parseInt(req.body.diamond);
        if (!isNaN(diamond)) user.diamond = diamond;
      }
      if (req.body.isVip !== undefined) {
        user.isVip = req.body.isVip === true || req.body.isVip === "true";
      }
      if (req.body.vipLevel !== undefined && req.body.vipLevel !== "") {
        const vLevel = parseInt(req.body.vipLevel);
        if (!isNaN(vLevel)) {
          user.vipLevel = vLevel;
          if (vLevel > 0) user.isVip = true;
        }
      }
      if (req.body.verificationTier !== undefined) {
        user.verificationTier = req.body.verificationTier;
        if (req.body.verificationTier !== "none") {
          user.isVerified = true;
        }
      }
      if (req.body.isVerified !== undefined) {
        user.isVerified = req.body.isVerified === true || req.body.isVerified === "true";
      }
      if (req.body.isBlock !== undefined) {
        user.isBlock = req.body.isBlock === true || req.body.isBlock === "true";
      }
      if (req.body.isAppAdmin !== undefined) {
        user.isAppAdmin = req.body.isAppAdmin === true || req.body.isAppAdmin === "true";
      }
      if (req.body.isAgent !== undefined) {
        user.isAgent = req.body.isAgent === true || req.body.isAgent === "true";
      }
      if (req.body.agentId !== undefined) {
        user.agentId = req.body.agentId ? req.body.agentId : null;
      }
      if (req.body.currentFrame !== undefined) {
        user.currentFrame = req.body.currentFrame;
      }

      // Advanced User Management
      if (req.body.tags !== undefined) {
        if (Array.isArray(req.body.tags)) {
          user.tags = req.body.tags;
        } else if (typeof req.body.tags === 'string') {
          user.tags = req.body.tags.split(',').map(t => t.trim()).filter(t => t);
        }
      }
      if (req.body.userLevel !== undefined && req.body.userLevel !== "") {
        const uLevel = parseInt(req.body.userLevel);
        if (!isNaN(uLevel)) user.level = uLevel;
      }
      if (req.body.wealthLevel !== undefined && req.body.wealthLevel !== "") {
        const wLevel = parseInt(req.body.wealthLevel);
        if (!isNaN(wLevel)) user.wealthLevel = wLevel;
      }
    }

    // Handle both upload.single() -> req.file and upload.fields() -> req.files.profileImage
    const mediaLimits = getProfileMediaLimits(effectiveVipLevel(user));
    const uploadedProfileImage = (req.file) || (req.files && req.files.profileImage && req.files.profileImage[0]);
    if (uploadedProfileImage) {
      if (!isAdminActor && mediaLimits.photoLimit >= 0 && (user.profileImageChangesUsed || 0) >= mediaLimits.photoLimit) {
        return res.status(200).json({
          status: false,
          limitReached: true,
          message: `Profile picture change limit reached (${mediaLimits.photoLimit} changes for your VIP tier). Upgrade VIP (VIP 16 = Unlimited) to change again!`,
        });
      }
      user.profileImageChangesUsed = (user.profileImageChangesUsed || 0) + 1;
      try {
        if (user.profileImage && user.profileImage.includes("storage/")) {
          const oldFile = user.profileImage.split("storage/")[1]?.split("?")[0];
          if (oldFile && oldFile !== "female.png" && oldFile !== "male.png" && !oldFile.includes("/")) {
            const oldPath = path.join(__dirname, "../../storage", oldFile);
            if (fs.existsSync(oldPath)) {
              fs.unlinkSync(oldPath);
            }
          }
        }
      } catch (e) { console.log("Profile image unlink ignored:", e.message); }

      const bURL = config.baseURL.endsWith("/") ? config.baseURL : config.baseURL + "/";
      const cleanPath = uploadedProfileImage.path.replace(/\\/g, "/").replace(/^(\.\/|\/)+/, "");
      user.profileImage = bURL + cleanPath;

      // Sync active live user sessions and seats (keep roomImage independent from user profileImage!)
      try {
        const LiveUser = require("../liveUser/liveUser.model");
        await LiveUser.updateMany(
          { userId: user._id },
          { $set: { profileImage: user.profileImage } }
        );
        const uidStr = user._id.toString();
        const roomsWithUser = await LiveUser.find({
          $or: [{ "seats.userId": user._id }, { "seats.userId": uidStr }],
        });
        for (const r of roomsWithUser) {
          let dirty = false;
          if (Array.isArray(r.seats)) {
            for (let i = 0; i < r.seats.length; i++) {
              if (r.seats[i] && r.seats[i].userId && r.seats[i].userId.toString() === uidStr) {
                r.seats[i].profileImage = user.profileImage;
                dirty = true;
              }
            }
          }
          if (dirty) {
            r.markModified("seats");
            await r.save();
            if (global.io) {
              const keys = [r._id.toString(), r.liveStreamingId ? r.liveStreamingId.toString() : ""].filter(Boolean);
              for (const k of keys) global.io.in(k).emit("seatUpdate", r.seats);
            }
          }
        }
      } catch (err) {
        console.log("LiveUser sync profileImage ignored:", err.message);
      }
    }

    if (req.files && req.files.video && req.files.video[0]) {
      if (!isAdminActor && mediaLimits.videoLimit === 0) {
        return res.status(200).json({
          status: false,
          limitReached: true,
          message: "Profile video avatar unlocks at VIP 10 (10 changes; VIP 16 = Unlimited)!",
        });
      }
      if (!isAdminActor && mediaLimits.videoLimit > 0 && (user.profileVideoChangesUsed || 0) >= mediaLimits.videoLimit) {
        return res.status(200).json({
          status: false,
          limitReached: true,
          message: `Profile video change limit reached (${mediaLimits.videoLimit} changes for your VIP tier). Upgrade VIP (VIP 16 = Unlimited)!`,
        });
      }
      user.profileVideoChangesUsed = (user.profileVideoChangesUsed || 0) + 1;
      try {
        if (user.video) {
          var video_ = user.video.split("storage/");
          if (video_ && video_[1] && !user.video.startsWith("http")) {
            if (fs.existsSync("storage/" + video_[1])) {
              fs.unlinkSync("storage/" + video_[1]);
            }
          }
        }
      } catch (e) { console.log("Video unlink ignored:", e.message); }

      const bURL = config.baseURL.endsWith("/") ? config.baseURL : config.baseURL + "/";
      user.video = bURL + req.files.video[0].path.replace(/\\/g, "/");
    }

    await user.save();

    if (global.io) {
      global.io.to(user._id.toString()).emit("vipUpdated", {
        isVip: user.isVip,
        vipLevel: user.vipLevel,
        vipExpiry: user.vipExpiry,
        currentFrame: user.currentFrame,
        currentPendant: user.currentPendant,
        diamond: user.diamond,
        coin: user.coin,
      });
      global.io.emit("userVipChanged", {
        userId: user._id.toString(),
        isVip: user.isVip,
        vipLevel: user.vipLevel,
        currentFrame: user.currentFrame,
      });
    }

    return res.status(200).json({
      status: true,
      message: "Successfully Profile Show......!",
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [App] Send 6-digit Email OTP
exports.sendEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    if (!rawEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(rawEmail)) {
      return res.status(400).json({ status: false, message: "Please enter a valid email address." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const existing = await EmailOtp.findOne({ email: rawEmail });
    if (existing && existing.lastSentAt && Date.now() - new Date(existing.lastSentAt).getTime() < 55 * 1000) {
      const waitSec = Math.ceil((55 * 1000 - (Date.now() - new Date(existing.lastSentAt).getTime())) / 1000);
      return res.status(429).json({
        status: false,
        message: `Please wait ${waitSec}s before requesting another OTP.`,
      });
    }

    const otp = String(crypto.randomInt(100000, 1000000));
    const otpHash = hashEmailOtp(rawEmail, otp);
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000);

    await EmailOtp.findOneAndUpdate(
      { email: rawEmail },
      { email: rawEmail, otpHash, attempts: 0, lastSentAt: new Date(), expiresAt },
      { upsert: true, new: true }
    );

    const mailRes = await notificationUtil.sendEmailNotification(
      rawEmail,
      "Chat All U Can - Your Login OTP",
      `Your verification code is: ${otp}\n\nThis code is valid for 10 minutes. Do not share it with anyone.`
    );
    if (mailRes && mailRes.status === false) {
      return res.status(500).json({ status: false, message: "Failed to send OTP email. Please try again." });
    }

    return res.status(200).json({
      status: true,
      message: "OTP sent to your email address.",
      expiresInSeconds: 600,
    });
  } catch (error) {
    console.log("sendEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Failed to send OTP" });
  }
};

// [App] Verify 6-digit Email OTP & Log In (returns existing account for email)
exports.verifyEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    const rawOtp = req.body.otp !== undefined && req.body.otp !== null ? String(req.body.otp).trim() : "";

    if (!rawEmail || !rawOtp) {
      return res.status(400).json({ status: false, message: "Email and OTP are required." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const otpDoc = await EmailOtp.findOne({ email: rawEmail });
    if (!otpDoc || !otpDoc.expiresAt || new Date(otpDoc.expiresAt).getTime() < Date.now()) {
      return res.status(401).json({ status: false, message: "OTP expired or not requested. Please request a new OTP." });
    }

    if ((otpDoc.attempts || 0) >= 5) {
      await EmailOtp.deleteOne({ _id: otpDoc._id });
      return res.status(429).json({ status: false, message: "Too many failed attempts. Please request a new OTP." });
    }

    const expectedHash = hashEmailOtp(rawEmail, rawOtp);
    if (otpDoc.otpHash !== expectedHash) {
      await EmailOtp.updateOne({ _id: otpDoc._id }, { $inc: { attempts: 1 } });
      return res.status(401).json({ status: false, message: "Invalid OTP. Please check and try again." });
    }

    await EmailOtp.deleteOne({ _id: otpDoc._id });

    const user = await findUserByEmailCaseInsensitive(rawEmail);
    if (user) {
      if (user.isBlock) {
        return res.status(200).json({ status: false, message: "You are blocked by the admin." });
      }
      if (user.isDeleted) {
        const vipLv = effectiveVipLevel(user);
        const usedRecoveries = Number(user.idDeleteRecoverCount || 0);
        const wantRecover = req.body.recoverDeleted === true || req.body.recoverDeleted === "true";
        if (vipLv >= 16 && usedRecoveries < 3) {
          if (wantRecover) {
            user.isDeleted = false;
            user.deletedAt = null;
            user.idDeleteRecoverCount = usedRecoveries + 1;
            await user.save();
          } else {
            return res.status(200).json({
              status: false,
              canRecoverId: true,
              userId: user._id,
              remainingRecoveries: 3 - usedRecoveries,
              message: `This VIP 16 ID was deleted. Recover it now (${3 - usedRecoveries} recoveries left)!`,
            });
          }
        } else {
          return res.status(200).json({
            status: false,
            message: "This account has been deleted and recovery limit is exhausted.",
          });
        }
      }
      if (!user.isApproved) {
        return res.status(200).json({ status: false, message: "Your account is pending approval. Please contact admin.", isApproved: false });
      }

      req.body.loginType = req.body.loginType || "1";
      req.body.email = rawEmail;
      const user_ = await userFunction(user, req);

      return res.status(200).json({
        status: true,
        message: "OTP Login Success",
        user: user_,
        token: signUserJwt(user_),
      });
    }

    if (req.body.requireExisting === true || req.body.requireExisting === "true") {
      return res.status(200).json({
        status: false,
        isRegistrationRequired: true,
        message: "No account found with this email. Please sign up first.",
      });
    }

    const newUser = new User();
    newUser.uniqueId = await generateUniqueId();
    newUser.date = moment(new Date()).format("YYYY-MM-DD, HH:mm:ss A");
    newUser.isApproved = true;
    req.body.loginType = req.body.loginType || "1";
    req.body.email = rawEmail;
    if (!req.body.name) req.body.name = rawEmail.split("@")[0];
    if (!req.body.gender) req.body.gender = "male";
    if (!req.body.country) req.body.country = "Global";

    const newUser_ = await userFunction(newUser, req);
    return res.status(200).json({
      status: true,
      message: "OTP Verified & Account Created",
      user: newUser_,
      token: signUserJwt(newUser_),
    });
  } catch (error) {
    console.log("verifyEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};



//All User Get API  [Backend]
exports.userGet = async (req, res) => {
  try {
    if (req.query.userType == "fake") {
      const userAll = await User.find({ isFake: true }).sort({ createdAt: -1 });

      return res.status(200).json({
        status: true,
        message: "Users Get Successfully",
        userAll,
      });
    } else {
      const start = req.query.start ? parseInt(req.query.start) : 1;
      const limit = req.query.limit ? parseInt(req.query.limit) : 5;

      let matchQuery = { isFake: false };


      if (req.query.isApproved !== undefined && req.query.isApproved !== "all") {
        if (req.query.isApproved === "false") {
          // Pending users: isApproved is false OR does not exist
          matchQuery.isApproved = { $ne: true };


        } else {
          matchQuery.isApproved = true;
        }
      }
      if (req.query.agentId) {
        matchQuery.agentId = new mongoose.Types.ObjectId(req.query.agentId);
      }

      if (req.query.verificationTier && req.query.verificationTier !== "all") {
        matchQuery.verificationTier = req.query.verificationTier;
      }

      if (req.admin.role === 1) {
        // Admin: Users belonging to agents they created OR direct users OR users added by SuperAdmin
        const Admin = require("../admin/admin.model");
        const superAdmins = await Admin.find({ role: 0 }).distinct("_id");
        const agents = await Admin.find({ adminId: req.admin._id }).distinct("_id");
        matchQuery.$or = [
          { agentId: { $in: agents } },
          { adminId: req.admin._id },
          { adminId: { $in: superAdmins } },
          { adminId: null }
        ];
      } else if (req.admin.role === 2) {
        // Agent: ONLY their own users
        matchQuery.agentId = req.admin._id;
      }

      const [totalUser, userAll] = await Promise.all([
        User.find(matchQuery),
        User.aggregate([
          {
            $match: matchQuery,
          },
          {
            $sort: { createdAt: -1 },
          },
          {
            $lookup: {
              from: "admins",
              localField: "agentId",
              foreignField: "_id",
              as: "agent",
            },
          },
          {
            $unwind: {
              path: "$agent",
              preserveNullAndEmptyArrays: true,
            },
          },
          {
            $facet: {
              user: [
                { $skip: (start - 1) * limit }, // how many records you want to skip
                { $limit: limit },
                {
                    $project: {
                      _id: 1,
                      name: 1,
                      email: 1,
                      gender: 1,
                      country: 1,
                      coin: 1,
                      diamond: 1,
                      level: 1,
                      spentCoin: 1,
                      isApproved: 1,
                      isBlock: 1,
                      isVerified: 1,
                      profileImage: 1,
                      video: 1, // Add video field
                      createdAt: 1,
                      totalViews: { $ifNull: ["$totalViews", 0] },
                      totalReelViews: { $ifNull: ["$totalReelViews", 0] },
                      verificationTier: { $ifNull: ["$verificationTier", "none"] },
                      agentCode: "$agent.agentCode",
                      agentName: "$agent.name",
                    },
                },
              ],
            },
          },
        ]),
      ]);

      return res.status(200).json({
        status: true,
        message: "Users Get Successfully",
        userAll: userAll[0].user,
        totalUser: totalUser.length,
      });
    }
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, message: error.message || "Sever Error" });
  }
};



//One User Get API  [Backend]
exports.userProfileAdmin = async (req, res) => {
  try {
    if (!req.query.userId) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }

    const userId = new mongoose.Types.ObjectId(req.query.userId);

    const profileUser = await User.findById(userId);
    if (!profileUser) {
        return res.status(200).json({ status: false, message: "User does not found!!" });
    }

    // Role-based check: Ensure the manager can only view users in their tree
    if (req.admin.role === 1) {
      const Admin = require("../admin/admin.model");
      const agents = await Admin.find({ adminId: req.admin._id }).distinct("_id");
      const isManaged = profileUser.agentId && agents.some((id) => id.toString() === profileUser.agentId.toString());
      if (!isManaged) {
        return res.status(403).json({ status: false, message: "You can only view profiles of users managed by your agents!" });
      }
    } else if (req.admin.role === 2) {
      if (profileUser.agentId?.toString() !== req.admin._id.toString()) {
        return res.status(403).json({ status: false, message: "You can only view profiles of your own users!" });
      }
    }

    const [user] = await Promise.all([
      User.aggregate([
        {
          $match: { _id: userId },
        },
        {
          $lookup: {
            from: "posts",
            as: "userPost",
            let: { userId: userId },
            pipeline: [
              {
                $match: {
                  $expr: {
                    $eq: ["$$userId", "$userId"],
                  },
                },
              },
              {
                $sort: { createdAt: -1 },
              },
              {
                $lookup: {
                  from: "likes",
                  as: "userLike",
                  localField: "_id",
                  foreignField: "postId",
                },
              },
              {
                $lookup: {
                  from: "comments",
                  as: "comment",
                  localField: "_id",
                  foreignField: "postId",
                },
              },
              {
                $lookup: {
                  from: "usergifts",
                  as: "gift",
                  localField: "_id",
                  foreignField: "postId",
                },
              },
              {
                $project: {
                  _id: 1,
                  description: 1,
                  userId: 1,
                  postImage: 1,
                  video: 1,
                  createdAt: 1,
                  like: { $size: "$userLike" },
                  comment: { $size: "$comment" },
                  gift: { $size: "$gift" },
                },
              },
            ],
          },
        },
        {
          $lookup: {
            from: "follows",
            as: "follow",
            let: {
              fromId: userId,
            },
            pipeline: [
              {
                $match: {
                  $expr: {
                    $or: [{ $eq: ["$from", "$$fromId"] }, { $eq: ["$to", "$$fromId"] }],
                  },
                },
              },
              {
                $lookup: {
                  from: "blocks",
                  as: "isBlock",
                  let: { from: "$from", to: "$to" },
                  pipeline: [
                    {
                      $match: {
                        $expr: {
                          $or: [
                            {
                              $and: [{ $eq: ["$$from", "$from"] }, { $eq: ["$$to", "$to"] }],
                            },
                            {
                              $and: [{ $eq: ["$$from", "$to"] }, { $eq: ["$$to", "$from"] }],
                            },
                          ],
                        },
                      },
                    },
                  ],
                },
              },
              {
                $addFields: {
                  block: { $size: "$isBlock" },
                },
              },
              {
                $addFields: {
                  isBlock: { $cond: [{ $gte: ["$block", 1] }, true, false] },
                },
              },
              {
                $match: { isBlock: false },
              },
            ],
          },
        },
        {
          $project: {
            _id: 1,
            name: 1,
            bio: 1,
            platformType: 1,
            email: 1,
            token: 1,
            channel: 1,
            mobileNumber: 1,
            profileImage: 1,
            coverImage: 1,
            dob: 1,
            diamond: 1,
            coin: 1,
            country: 1,
            isOnline: 1,
            isBusy: 1,
            isLive: 1,
            isBlock: 1,
            isApproved: 1,
            isVerified: 1,
            isFake: 1,
            totalViews: { $ifNull: ["$totalViews", 0] },
            identity: 1,
            fcm_token: 1,
            loginType: 1,
            gender: 1,
            video: 1,
            createdAt: 1,
            userPost: 1,
            totalLike: { $sum: "$userPost.like" },
            TotalPost: { $size: "$userPost" },
            following: {
              $size: {
                $filter: {
                  input: "$follow",
                  cond: {
                    $eq: ["$$this.from", userId],
                  },
                },
              },
            },
            followers: {
              $size: {
                $filter: {
                  input: "$follow",
                  cond: {
                    $eq: ["$$this.to", userId],
                  },
                },
              },
            },
          },
        },
      ]),
    ]);

    if (!profileUser) {
      return res.status(200).json({ status: false, message: "User Dose Not Exist" });
    }

    return res.status(200).json({
      status: true,
      message: "Users Get Successfully",
      user: user[0],
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, message: error.message || "Sever Error" });
  }
};



//user block or unblock [Backend]
exports.isBlock = async (req, res) => {
  try {
    if (!req.query.userId) {
      return res.status(200).json({ status: false, massage: "UserId is requried!!" });
    }

    const user = await User.findById(req.query.userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User does not found!!" });
    }

    // Role-based check: Ensure the manager can only block users in their tree
    if (req.admin.role === 1) {
      const Admin = require("../admin/admin.model");
      const agents = await Admin.find({ adminId: req.admin._id }).distinct("_id");
      const isManaged = user.agentId && agents.some((id) => id.toString() === user.agentId.toString());
      if (!isManaged) {
        return res.status(403).json({ status: false, message: "You can only block users managed by your agents!" });
      }
    } else if (req.admin.role === 2) {
      if (user.agentId?.toString() !== req.admin._id.toString()) {
        return res.status(403).json({ status: false, message: "You can only block your own users!" });
      }
    }

    user.isBlock = !user.isBlock;
    await user.save();

    return res.status(200).json({
      status: true,
      message: "Success!!",
      user,
    });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [App] Send 6-digit Email OTP
exports.sendEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    if (!rawEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(rawEmail)) {
      return res.status(400).json({ status: false, message: "Please enter a valid email address." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const existing = await EmailOtp.findOne({ email: rawEmail });
    if (existing && existing.lastSentAt && Date.now() - new Date(existing.lastSentAt).getTime() < 55 * 1000) {
      const waitSec = Math.ceil((55 * 1000 - (Date.now() - new Date(existing.lastSentAt).getTime())) / 1000);
      return res.status(429).json({
        status: false,
        message: `Please wait ${waitSec}s before requesting another OTP.`,
      });
    }

    const otp = String(crypto.randomInt(100000, 1000000));
    const otpHash = hashEmailOtp(rawEmail, otp);
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000);

    await EmailOtp.findOneAndUpdate(
      { email: rawEmail },
      { email: rawEmail, otpHash, attempts: 0, lastSentAt: new Date(), expiresAt },
      { upsert: true, new: true }
    );

    const mailRes = await notificationUtil.sendEmailNotification(
      rawEmail,
      "Chat All U Can - Your Login OTP",
      `Your verification code is: ${otp}\n\nThis code is valid for 10 minutes. Do not share it with anyone.`
    );
    if (mailRes && mailRes.status === false) {
      return res.status(500).json({ status: false, message: "Failed to send OTP email. Please try again." });
    }

    return res.status(200).json({
      status: true,
      message: "OTP sent to your email address.",
      expiresInSeconds: 600,
    });
  } catch (error) {
    console.log("sendEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Failed to send OTP" });
  }
};

// [App] Verify 6-digit Email OTP & Log In (returns existing account for email)
exports.verifyEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    const rawOtp = req.body.otp !== undefined && req.body.otp !== null ? String(req.body.otp).trim() : "";

    if (!rawEmail || !rawOtp) {
      return res.status(400).json({ status: false, message: "Email and OTP are required." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const otpDoc = await EmailOtp.findOne({ email: rawEmail });
    if (!otpDoc || !otpDoc.expiresAt || new Date(otpDoc.expiresAt).getTime() < Date.now()) {
      return res.status(401).json({ status: false, message: "OTP expired or not requested. Please request a new OTP." });
    }

    if ((otpDoc.attempts || 0) >= 5) {
      await EmailOtp.deleteOne({ _id: otpDoc._id });
      return res.status(429).json({ status: false, message: "Too many failed attempts. Please request a new OTP." });
    }

    const expectedHash = hashEmailOtp(rawEmail, rawOtp);
    if (otpDoc.otpHash !== expectedHash) {
      await EmailOtp.updateOne({ _id: otpDoc._id }, { $inc: { attempts: 1 } });
      return res.status(401).json({ status: false, message: "Invalid OTP. Please check and try again." });
    }

    await EmailOtp.deleteOne({ _id: otpDoc._id });

    const user = await findUserByEmailCaseInsensitive(rawEmail);
    if (user) {
      if (user.isBlock) {
        return res.status(200).json({ status: false, message: "You are blocked by the admin." });
      }
      if (user.isDeleted) {
        const vipLv = effectiveVipLevel(user);
        const usedRecoveries = Number(user.idDeleteRecoverCount || 0);
        const wantRecover = req.body.recoverDeleted === true || req.body.recoverDeleted === "true";
        if (vipLv >= 16 && usedRecoveries < 3) {
          if (wantRecover) {
            user.isDeleted = false;
            user.deletedAt = null;
            user.idDeleteRecoverCount = usedRecoveries + 1;
            await user.save();
          } else {
            return res.status(200).json({
              status: false,
              canRecoverId: true,
              userId: user._id,
              remainingRecoveries: 3 - usedRecoveries,
              message: `This VIP 16 ID was deleted. Recover it now (${3 - usedRecoveries} recoveries left)!`,
            });
          }
        } else {
          return res.status(200).json({
            status: false,
            message: "This account has been deleted and recovery limit is exhausted.",
          });
        }
      }
      if (!user.isApproved) {
        return res.status(200).json({ status: false, message: "Your account is pending approval. Please contact admin.", isApproved: false });
      }

      req.body.loginType = req.body.loginType || "1";
      req.body.email = rawEmail;
      const user_ = await userFunction(user, req);

      return res.status(200).json({
        status: true,
        message: "OTP Login Success",
        user: user_,
        token: signUserJwt(user_),
      });
    }

    if (req.body.requireExisting === true || req.body.requireExisting === "true") {
      return res.status(200).json({
        status: false,
        isRegistrationRequired: true,
        message: "No account found with this email. Please sign up first.",
      });
    }

    const newUser = new User();
    newUser.uniqueId = await generateUniqueId();
    newUser.date = moment(new Date()).format("YYYY-MM-DD, HH:mm:ss A");
    newUser.isApproved = true;
    req.body.loginType = req.body.loginType || "1";
    req.body.email = rawEmail;
    if (!req.body.name) req.body.name = rawEmail.split("@")[0];
    if (!req.body.gender) req.body.gender = "male";
    if (!req.body.country) req.body.country = "Global";

    const newUser_ = await userFunction(newUser, req);
    return res.status(200).json({
      status: true,
      message: "OTP Verified & Account Created",
      user: newUser_,
      token: signUserJwt(newUser_),
    });
  } catch (error) {
    console.log("verifyEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};



// Standalone VIP Purchase (Independent of Level)
exports.purchaseVip = async (req, res) => {
  try {
    const actorUserId = req.user ? req.user._id : req.body.userId;
    if (!actorUserId || !req.body.planId) {
      return res.status(200).json({ status: false, message: "Invalid details!!" });
    }
    if (req.user && req.body.userId && String(req.body.userId) !== String(req.user._id)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot purchase VIP for another user." });
    }
    if (!mongoose.Types.ObjectId.isValid(actorUserId) || !mongoose.Types.ObjectId.isValid(req.body.planId)) {
      return res.status(400).json({ status: false, message: "Invalid userId or planId!!" });
    }

    const [user, plan] = await Promise.all([
      User.findById(actorUserId),
      VIPPlan.findById(req.body.planId)
    ]);

    if (!user) {
      return res.status(200).json({ status: false, message: "User not found!!" });
    }
    if (!plan || plan.isActive === false) {
      return res.status(200).json({ status: false, message: "VIP Plan not found or inactive!!" });
    }

    const vipPrice = Number(plan.coin);
    if (!Number.isFinite(vipPrice) || vipPrice < 0) {
      return res.status(200).json({ status: false, message: "Invalid VIP plan price!!" });
    }
    const validityDays = Math.max(1, Number(plan.validity) || 30);
    const now = Date.now();
    const currentExpiryMs = user.vipExpiry ? new Date(user.vipExpiry).getTime() : 0;
    const baseDate = currentExpiryMs > now ? new Date(currentExpiryMs) : new Date(now);
    const expiry = new Date(baseDate.getTime());
    expiry.setDate(expiry.getDate() + validityDays);

    const planVipLevel = Math.max(1, Number(plan.vipLevel || plan.level || 1));
    const nextVipLevel = Math.max(Number(user.vipLevel || 0), planVipLevel);

    const updatedUser = await User.findOneAndUpdate(
      { _id: user._id, coin: { $gte: vipPrice } },
      {
        $inc: { coin: -vipPrice, spentCoin: vipPrice },
        $set: { isVip: true, vipLevel: nextVipLevel, vipExpiry: expiry },
      },
      { new: true }
    );
    if (!updatedUser) {
      return res.status(200).json({ status: false, message: "Insufficient stars to purchase VIP!" });
    }

    const history = new History();
    history.userId = updatedUser._id;
    history.coin = vipPrice;
    history.type = 4; // VIP Purchase type
    history.isIncome = false;
    history.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    await history.save();

    return res.status(200).json({
      status: true,
      message: "VIP Purchased successfully!",
      user: updatedUser,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};



//admin can add or less the Coin or diamond of user through admin panel
exports.addOrLessCoin = async (req, res) => {
  try {
    if (!req.body.userId) {
      return res.status(200).json({ status: false, message: "Invalid details!!" });
    }

    const user = await User.findById(req.body.userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User does not found!!" });
    }

    // Role-based check: Ensure the manager can only add coins to users in their tree
    if (req.admin.role === 1) {
      const Admin = require("../admin/admin.model");
      const agents = await Admin.find({ adminId: req.admin._id }).distinct("_id");
      const isManaged = user.agentId && agents.some((id) => id.toString() === user.agentId.toString());
      if (!isManaged) {
        return res.status(200).json({ status: false, message: "You can only assign coins to users managed by your agents!" });
      }
    } else if (req.admin.role === 2) {
      if (user.agentId?.toString() !== req.admin._id.toString()) {
        return res.status(200).json({ status: false, message: "You can only assign coins to your own users!" });
      }
    }

    const bodyCoin = req.body.coin !== undefined ? parseInt(req.body.coin) : NaN;

    if (!isNaN(bodyCoin) && bodyCoin === user.coin) {
      return res.status(200).json({
        status: true,
        message: "Success",
        user,
      });
    }

    const history = new History();

    const bodyDiamond = req.body.diamond !== undefined ? parseInt(req.body.diamond) : NaN;
    if (!isNaN(bodyDiamond)) {
      user.diamond = bodyDiamond;
    }

    if (!isNaN(bodyCoin)) {
      if (user.coin > bodyCoin) {
        history.isIncome = false;
        history.coin = user.coin - bodyCoin;
      } else {
        history.isIncome = true;
        history.coin = bodyCoin - user.coin;
      }
      user.coin = bodyCoin;
    }

    history.userId = user._id;
    history.type = 3;
    history.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    await Promise.all([user.save(), history.save()]);

    return res.status(200).json({
      status: true,
      message: "Success!!",
      user,
    });
  } catch (error) {
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};



//[backend]
exports.postDetails = async (req, res) => {
  try {
    if (!req.query.postId || !req.query.type) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }

    const post = await Post.findById(req.query.postId);
    if (!post) {
      return res.status(200).json({ status: false, message: "postId Doesn't Match" });
    }

    var Posts, array;
    if (req.query.type == "like") {
      Posts = Like;
    } else if (req.query.type == "comment") {
      Posts = Comment;
    } else if (req.query.type == "gift") {
      Posts = UserGift;
    }

    const posts = await Posts.aggregate([
      {
        $match: { postId: post._id },
      },
      {
        $lookup: {
          from: "users",
          as: "userId",
          localField: "userId",
          foreignField: "_id",
        },
      },
      {
        $unwind: {
          path: "$userId",
          preserveNullAndEmptyArrays: true,
        },
      },
      {
        $lookup: {
          from: "gifts",
          as: "gift",
          localField: "giftId",
          foreignField: "_id",
        },
      },
      {
        $unwind: {
          path: "$gift",
          preserveNullAndEmptyArrays: true,
        },
      },
      {
        $sort: { createdAt: -1 },
      },
      {
        $project: {
          _id: 1,
          postId: 1,
          comment: 1,
          giftId: "$gift._id",
          gift: "$gift.image",
          createdAt: 1,
          userId: "$userId._id",
          profileImage: "$userId.profileImage",
          name: "$userId.name",
          bio: "$userId.bio",
        },
      },
    ]);

    return res.status(200).json({
      status: true,
      message: "Successfully Comment......!",
      posts,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};


// delete user video (primary video)
exports.deleteUserVideo = async (req, res) => {
  try {
    if (!req.query.userId) {
      return res.status(200).json({ status: false, message: "userId must be required!" });
    }

    const user = await User.findById(req.query.userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User does not found!" });
    }

    if (user.video) {
      var video_ = user.video.split("storage/");
      if (video_ && video_[1]) {
        if (fs.existsSync("storage/" + video_[1])) {
          fs.unlinkSync("storage/" + video_[1]);
        }
      }
    }

    user.video = null;
    await user.save();

    return res.status(200).json({ status: true, message: "Successfully Delete User Video......!", user });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};



//delete user account
exports.deleteUserAccount = async (req, res) => {
  try {
    if (!req.user && !req.admin) {
      return res.status(401).json({ status: false, message: "Authentication required!" });
    }

    const targetIdParam = req.query.userId || (req.user ? String(req.user._id) : null);
    if (!targetIdParam || !mongoose.Types.ObjectId.isValid(targetIdParam)) {
      return res.status(400).json({ status: false, message: "Valid userId must be required!" });
    }

    if (req.user && String(req.user._id) !== String(targetIdParam)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot delete another user's account." });
    }

    const userId = new mongoose.Types.ObjectId(targetIdParam);

    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User does not found!" });
    }

    // Role-based check if admin is deleting
    if (req.admin) {
      if (req.admin.role === 1) {
        const Admin = require("../admin/admin.model");
        const agents = await Admin.find({ adminId: req.admin._id }).distinct("_id");
        const isManaged = user.agentId && agents.some((id) => id.toString() === user.agentId.toString());
        if (!isManaged) {
          return res.status(403).json({ status: false, message: "You can only delete users managed by your agents!" });
        }
      } else if (req.admin.role === 2) {
        if (user.agentId?.toString() !== req.admin._id.toString()) {
          return res.status(403).json({ status: false, message: "You can only delete your own users!" });
        }
      }
    }

    const [postsToDelete] = await Promise.all([Post.find({ userId: userId })]);

    if (user.isBlock) {
      return res.status(200).json({ status: false, message: "you are blocked by the admin." });
    }

    if (user?.profileImage) {
      const profileImage = user?.profileImage?.split("storage");
      // if (profileImage) {
      //   if (fs.existsSync("storage" + profileImage[1])) {
      //     fs.unlinkSync("storage" + profileImage[1]);
      //   }
      // }

      const profileImagePath = "storage" + profileImage[1];
      if (fs.existsSync(profileImagePath)) {
        const profileImageName = profileImagePath.split("/").pop();
        if (profileImageName !== "male.png" && profileImageName !== "female.png") {
          fs.unlinkSync(profileImagePath);
        }
      }
    }

    await postsToDelete.map(async (post) => {
      if (post?.postImage) {
        const postImage = post?.postImage?.split("storage");
        if (postImage) {
          if (fs.existsSync("storage" + postImage[1])) {
            fs.unlinkSync("storage" + postImage[1]);
          }
        }
      }

      await Post.deleteOne({ _id: post._id });
    });

    await Promise.all([
      Block.deleteMany({ $or: [{ from: user?._id }, { to: user?._id }] }),
      Chat.deleteMany({ senderId: user?._id.toString() }),
      ChatTopic.deleteMany({ $or: [{ senderId: user?._id }, { receiverId: user?._id }] }),
      Follow.deleteMany({ $or: [{ from: user?._id }, { to: user?._id }] }),
      Comment.deleteMany({ userId: user._id }),
      History.deleteMany({ $or: [{ userId: user?._id }, { receiverId: user?._id }] }),
      Like.deleteMany({ userId: user?._id }),
      LiveUser.deleteMany({ userId: user?._id }),
      LiveHistory.deleteMany({ userId: user?._id }),
      LiveView.deleteMany({ userId: user?._id }),
      Notification.deleteMany({ $or: [{ userId: user?._id }, { receiverId: user?._id }, { from: user?._id }, { to: user?._id }] }),
      Redeem.deleteMany({ userId: user?._id }),
      Report.deleteMany({ userId: user?._id }),
      UserGift.deleteMany({ userId: user?._id }),
      WithDrawRequest.deleteMany({ userId: user?._id }),
      VerificationRequest.deleteMany({ userId: user?._id }),
      User.deleteOne({ _id: user?._id }),
    ]);

    return res.status(200).json({ status: true, message: "User account has been deleted." });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [App] Send 6-digit Email OTP
exports.sendEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    if (!rawEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(rawEmail)) {
      return res.status(400).json({ status: false, message: "Please enter a valid email address." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const existing = await EmailOtp.findOne({ email: rawEmail });
    if (existing && existing.lastSentAt && Date.now() - new Date(existing.lastSentAt).getTime() < 55 * 1000) {
      const waitSec = Math.ceil((55 * 1000 - (Date.now() - new Date(existing.lastSentAt).getTime())) / 1000);
      return res.status(429).json({
        status: false,
        message: `Please wait ${waitSec}s before requesting another OTP.`,
      });
    }

    const otp = String(crypto.randomInt(100000, 1000000));
    const otpHash = hashEmailOtp(rawEmail, otp);
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000);

    await EmailOtp.findOneAndUpdate(
      { email: rawEmail },
      { email: rawEmail, otpHash, attempts: 0, lastSentAt: new Date(), expiresAt },
      { upsert: true, new: true }
    );

    const mailRes = await notificationUtil.sendEmailNotification(
      rawEmail,
      "Chat All U Can - Your Login OTP",
      `Your verification code is: ${otp}\n\nThis code is valid for 10 minutes. Do not share it with anyone.`
    );
    if (mailRes && mailRes.status === false) {
      return res.status(500).json({ status: false, message: "Failed to send OTP email. Please try again." });
    }

    return res.status(200).json({
      status: true,
      message: "OTP sent to your email address.",
      expiresInSeconds: 600,
    });
  } catch (error) {
    console.log("sendEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Failed to send OTP" });
  }
};

// [App] Verify 6-digit Email OTP & Log In (returns existing account for email)
exports.verifyEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    const rawOtp = req.body.otp !== undefined && req.body.otp !== null ? String(req.body.otp).trim() : "";

    if (!rawEmail || !rawOtp) {
      return res.status(400).json({ status: false, message: "Email and OTP are required." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const otpDoc = await EmailOtp.findOne({ email: rawEmail });
    if (!otpDoc || !otpDoc.expiresAt || new Date(otpDoc.expiresAt).getTime() < Date.now()) {
      return res.status(401).json({ status: false, message: "OTP expired or not requested. Please request a new OTP." });
    }

    if ((otpDoc.attempts || 0) >= 5) {
      await EmailOtp.deleteOne({ _id: otpDoc._id });
      return res.status(429).json({ status: false, message: "Too many failed attempts. Please request a new OTP." });
    }

    const expectedHash = hashEmailOtp(rawEmail, rawOtp);
    if (otpDoc.otpHash !== expectedHash) {
      await EmailOtp.updateOne({ _id: otpDoc._id }, { $inc: { attempts: 1 } });
      return res.status(401).json({ status: false, message: "Invalid OTP. Please check and try again." });
    }

    await EmailOtp.deleteOne({ _id: otpDoc._id });

    const user = await findUserByEmailCaseInsensitive(rawEmail);
    if (user) {
      if (user.isBlock) {
        return res.status(200).json({ status: false, message: "You are blocked by the admin." });
      }
      if (user.isDeleted) {
        const vipLv = effectiveVipLevel(user);
        const usedRecoveries = Number(user.idDeleteRecoverCount || 0);
        const wantRecover = req.body.recoverDeleted === true || req.body.recoverDeleted === "true";
        if (vipLv >= 16 && usedRecoveries < 3) {
          if (wantRecover) {
            user.isDeleted = false;
            user.deletedAt = null;
            user.idDeleteRecoverCount = usedRecoveries + 1;
            await user.save();
          } else {
            return res.status(200).json({
              status: false,
              canRecoverId: true,
              userId: user._id,
              remainingRecoveries: 3 - usedRecoveries,
              message: `This VIP 16 ID was deleted. Recover it now (${3 - usedRecoveries} recoveries left)!`,
            });
          }
        } else {
          return res.status(200).json({
            status: false,
            message: "This account has been deleted and recovery limit is exhausted.",
          });
        }
      }
      if (!user.isApproved) {
        return res.status(200).json({ status: false, message: "Your account is pending approval. Please contact admin.", isApproved: false });
      }

      req.body.loginType = req.body.loginType || "1";
      req.body.email = rawEmail;
      const user_ = await userFunction(user, req);

      return res.status(200).json({
        status: true,
        message: "OTP Login Success",
        user: user_,
        token: signUserJwt(user_),
      });
    }

    if (req.body.requireExisting === true || req.body.requireExisting === "true") {
      return res.status(200).json({
        status: false,
        isRegistrationRequired: true,
        message: "No account found with this email. Please sign up first.",
      });
    }

    const newUser = new User();
    newUser.uniqueId = await generateUniqueId();
    newUser.date = moment(new Date()).format("YYYY-MM-DD, HH:mm:ss A");
    newUser.isApproved = true;
    req.body.loginType = req.body.loginType || "1";
    req.body.email = rawEmail;
    if (!req.body.name) req.body.name = rawEmail.split("@")[0];
    if (!req.body.gender) req.body.gender = "male";
    if (!req.body.country) req.body.country = "Global";

    const newUser_ = await userFunction(newUser, req);
    return res.status(200).json({
      status: true,
      message: "OTP Verified & Account Created",
      user: newUser_,
      token: signUserJwt(newUser_),
    });
  } catch (error) {
    console.log("verifyEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};



// add user by admin [Backend]
exports.addUserByAdmin = async (req, res) => {
  try {
    const data = req.body;
    const file = req.file;

    const user = new User();
    
    user.name = data.name || "";
    user.email = data.email || "";
    user.country = data.country || "";
    user.gender = data.gender || "male";
    user.bio = data.bio || "";
    const age = parseInt(data.age);
    user.age = !isNaN(age) ? age : 0;
    const coin = parseInt(data.coin);
    user.coin = !isNaN(coin) ? coin : 0;
    const diamond = parseInt(data.diamond);
    user.diamond = !isNaN(diamond) ? diamond : 0;

    const randomChars = "0123456789";
    let uniqueId = "";
    for (let i = 0; i < 8; i++) {
        uniqueId += randomChars.charAt(Math.floor(Math.random() * randomChars.length));
    }
    user.uniqueId = uniqueId;
    user.date = moment(new Date()).format("YYYY-MM-DD, HH:mm:ss A");

    if (req.files) {
      if (req.files.profileImage) {
        user.profileImage = config.baseURL + req.files.profileImage[0].path;
      } else {
        user.profileImage = user.gender === "female" ? `${config.baseURL}storage/female.png` : `${config.baseURL}storage/male.png`;
      }

      if (req.files.video) {
        user.video = config.baseURL + req.files.video[0].path;
      }
    } else {
      user.profileImage = user.gender === "female" ? `${config.baseURL}storage/female.png` : `${config.baseURL}storage/male.png`;
    }
    
    if (req.admin.role === 0) {
      user.adminId = req.admin._id; // Super Admin becomes the adminId of the user
    } else if (req.admin.role === 1) {
      user.adminId = req.admin._id;
    } else if (req.admin.role === 2) {
      user.agentId = req.admin._id;
      user.adminId = req.admin.adminId;
    }

    await user.save();
    return res.status(200).json({ status: true, message: "User Added Successfully", user });

  } catch (error) {
    console.log(error);
    if (req.files) {
      if (req.files.profileImage && fs.existsSync(req.files.profileImage[0].path)) {
        fs.unlinkSync(req.files.profileImage[0].path);
      }
      if (req.files.video && fs.existsSync(req.files.video[0].path)) {
        fs.unlinkSync(req.files.video[0].path);
      }
    }
    return res.status(500).json({ status: false, message: error.message || "Server Error" });
  }
};



// toggle user approval status [Backend]
exports.toggleApproval = async (req, res) => {
  try {
    if (!req.query.userId) {
      return res.status(200).json({ status: false, message: "UserId is required!" });
    }

    const user = await User.findById(req.query.userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User does not exist!" });
    }

    user.isApproved = !user.isApproved;
    await user.save();

    if (user.isApproved) {
      notificationUtil.sendFCMNotification(
        user.fcm_token,
        "Account Approved!",
        "Congratulations! Your account has been approved. You can now log in and access all features."
      );

      if (user.email) {
        notificationUtil.sendEmailNotification(
          user.email,
          "Chat All U Can - Account Approved & Ready to Use",
          `Hi ${user.name || "User"},\n\nCongratulations! Your account on Chat All U Can has been approved. You can now log in and start using the application.\n\nHere are your login credentials:\n- Email: ${user.email}\n- Unique ID: ${user.uniqueId}\n\nImportant: Do not share these credentials with anyone else for your security.\n\nBest Regards,\nChat All U Can Team`
        );
      }
    }

    return res.status(200).json({
      status: true,
      message: user.isApproved ? "User approved successfully!" : "User disapproval successful!",
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [App] Send 6-digit Email OTP
exports.sendEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    if (!rawEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(rawEmail)) {
      return res.status(400).json({ status: false, message: "Please enter a valid email address." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const existing = await EmailOtp.findOne({ email: rawEmail });
    if (existing && existing.lastSentAt && Date.now() - new Date(existing.lastSentAt).getTime() < 55 * 1000) {
      const waitSec = Math.ceil((55 * 1000 - (Date.now() - new Date(existing.lastSentAt).getTime())) / 1000);
      return res.status(429).json({
        status: false,
        message: `Please wait ${waitSec}s before requesting another OTP.`,
      });
    }

    const otp = String(crypto.randomInt(100000, 1000000));
    const otpHash = hashEmailOtp(rawEmail, otp);
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000);

    await EmailOtp.findOneAndUpdate(
      { email: rawEmail },
      { email: rawEmail, otpHash, attempts: 0, lastSentAt: new Date(), expiresAt },
      { upsert: true, new: true }
    );

    const mailRes = await notificationUtil.sendEmailNotification(
      rawEmail,
      "Chat All U Can - Your Login OTP",
      `Your verification code is: ${otp}\n\nThis code is valid for 10 minutes. Do not share it with anyone.`
    );
    if (mailRes && mailRes.status === false) {
      return res.status(500).json({ status: false, message: "Failed to send OTP email. Please try again." });
    }

    return res.status(200).json({
      status: true,
      message: "OTP sent to your email address.",
      expiresInSeconds: 600,
    });
  } catch (error) {
    console.log("sendEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Failed to send OTP" });
  }
};

// [App] Verify 6-digit Email OTP & Log In (returns existing account for email)
exports.verifyEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    const rawOtp = req.body.otp !== undefined && req.body.otp !== null ? String(req.body.otp).trim() : "";

    if (!rawEmail || !rawOtp) {
      return res.status(400).json({ status: false, message: "Email and OTP are required." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const otpDoc = await EmailOtp.findOne({ email: rawEmail });
    if (!otpDoc || !otpDoc.expiresAt || new Date(otpDoc.expiresAt).getTime() < Date.now()) {
      return res.status(401).json({ status: false, message: "OTP expired or not requested. Please request a new OTP." });
    }

    if ((otpDoc.attempts || 0) >= 5) {
      await EmailOtp.deleteOne({ _id: otpDoc._id });
      return res.status(429).json({ status: false, message: "Too many failed attempts. Please request a new OTP." });
    }

    const expectedHash = hashEmailOtp(rawEmail, rawOtp);
    if (otpDoc.otpHash !== expectedHash) {
      await EmailOtp.updateOne({ _id: otpDoc._id }, { $inc: { attempts: 1 } });
      return res.status(401).json({ status: false, message: "Invalid OTP. Please check and try again." });
    }

    await EmailOtp.deleteOne({ _id: otpDoc._id });

    const user = await findUserByEmailCaseInsensitive(rawEmail);
    if (user) {
      if (user.isBlock) {
        return res.status(200).json({ status: false, message: "You are blocked by the admin." });
      }
      if (user.isDeleted) {
        const vipLv = effectiveVipLevel(user);
        const usedRecoveries = Number(user.idDeleteRecoverCount || 0);
        const wantRecover = req.body.recoverDeleted === true || req.body.recoverDeleted === "true";
        if (vipLv >= 16 && usedRecoveries < 3) {
          if (wantRecover) {
            user.isDeleted = false;
            user.deletedAt = null;
            user.idDeleteRecoverCount = usedRecoveries + 1;
            await user.save();
          } else {
            return res.status(200).json({
              status: false,
              canRecoverId: true,
              userId: user._id,
              remainingRecoveries: 3 - usedRecoveries,
              message: `This VIP 16 ID was deleted. Recover it now (${3 - usedRecoveries} recoveries left)!`,
            });
          }
        } else {
          return res.status(200).json({
            status: false,
            message: "This account has been deleted and recovery limit is exhausted.",
          });
        }
      }
      if (!user.isApproved) {
        return res.status(200).json({ status: false, message: "Your account is pending approval. Please contact admin.", isApproved: false });
      }

      req.body.loginType = req.body.loginType || "1";
      req.body.email = rawEmail;
      const user_ = await userFunction(user, req);

      return res.status(200).json({
        status: true,
        message: "OTP Login Success",
        user: user_,
        token: signUserJwt(user_),
      });
    }

    if (req.body.requireExisting === true || req.body.requireExisting === "true") {
      return res.status(200).json({
        status: false,
        isRegistrationRequired: true,
        message: "No account found with this email. Please sign up first.",
      });
    }

    const newUser = new User();
    newUser.uniqueId = await generateUniqueId();
    newUser.date = moment(new Date()).format("YYYY-MM-DD, HH:mm:ss A");
    newUser.isApproved = true;
    req.body.loginType = req.body.loginType || "1";
    req.body.email = rawEmail;
    if (!req.body.name) req.body.name = rawEmail.split("@")[0];
    if (!req.body.gender) req.body.gender = "male";
    if (!req.body.country) req.body.country = "Global";

    const newUser_ = await userFunction(newUser, req);
    return res.status(200).json({
      status: true,
      message: "OTP Verified & Account Created",
      user: newUser_,
      token: signUserJwt(newUser_),
    });
  } catch (error) {
    console.log("verifyEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};



// [Backend] Search user by uniqueId
exports.getUserByUniqueId = async (req, res) => {
  try {
    if (!req.query.uniqueId) {
      return res.status(200).json({ status: false, message: "Unique ID is required" });
    }

    const user = await User.findOne({ uniqueId: req.query.uniqueId }).select("name email uniqueId profileImage");

    if (!user) {
      return res.status(200).json({ status: false, message: "User not found!" });
    }

    return res.status(200).json({
      status: true,
      message: "User found successfully",
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};



// Reset User Level and Spending [Backend]
exports.resetLevel = async (req, res) => {
  try {
    if (!req.query.userId) {
      return res.status(200).json({ status: false, message: "User ID is required" });
    }

    const user = await User.findById(req.query.userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User not found!" });
    }

    user.spentCoin = 0;
    user.level = 1;
    await user.save();

    return res.status(200).json({
      status: true,
      message: "User level and spending reset successfully",
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};



// ─────────────────────────────────────────────────────────────────────────────
// [App] Frame Store Logic
// ─────────────────────────────────────────────────────────────────────────────

const DEFAULT_STORE_FRAMES = [
  { id: "frame_royal_gold", name: "Royal Golden Wings", category: "Royal", price: 5000, description: "Glorious golden wings and royal crown filigree", imageUrl: "https://api.chatallucan.com/storage/app-assets/frames/frame_royal_gold.png" },
  { id: "frame_cyber_neon", name: "Cyber Neon VIP", category: "Futuristic", price: 3000, description: "Pulsing cyan and magenta neon tech aura", imageUrl: "https://api.chatallucan.com/storage/app-assets/frames/vip_frame_6.png" },
  { id: "frame_dragon_fire", name: "Dragon Blaze", category: "Mythic", price: 4500, description: "Fierce dragon flames and burning embers", imageUrl: "https://api.chatallucan.com/storage/app-assets/frames/vip_frame_solar_7.png" },
  { id: "frame_galaxy_nebula", name: "Galactic Astral", category: "Cosmic", price: 3500, description: "Twinkling star cluster with deep cosmic aura", imageUrl: "https://api.chatallucan.com/storage/app-assets/frames/vip_frame_galaxy_10.png" },
  { id: "frame_rose_gold", name: "Romantic Rose", category: "Romantic", price: 2500, description: "Enchanting rose petals and pink crystal shine", imageUrl: "" },
  { id: "frame_diamond_monarch", name: "Diamond Monarch", category: "Royal", price: 8000, description: "Sparkling diamond tier crown frame", imageUrl: "https://api.chatallucan.com/storage/app-assets/frames/vip_frame_diamond_5.png" },
  { id: "frame_emerald_glory", name: "Emerald Grandee", category: "Noble", price: 4000, description: "Luminous emerald gemstone frame", imageUrl: "https://api.chatallucan.com/storage/app-assets/frames/vip_frame_4.png" },
  { id: "frame_ruby_warlord", name: "Ruby Champion", category: "Battle", price: 4200, description: "Fiery ruby warlord battle frame", imageUrl: "https://api.chatallucan.com/storage/app-assets/frames/vip_frame_obsidian_14.png" },
  { id: "frame_silver", name: "Silver Glow", category: "Classic", price: 500, description: "Subtle gleaming silver halo", imageUrl: "" },
  { id: "frame_gold", name: "Golden Crown", category: "Classic", price: 2000, description: "Classic shimmering golden crown", imageUrl: "https://api.chatallucan.com/storage/app-assets/frames/vip_frame_2.png" },
  { id: "frame_diamond", name: "Diamond Halo", category: "Classic", price: 10000, description: "Radiant high-tier diamond halo", imageUrl: "https://api.chatallucan.com/storage/app-assets/frames/vip_frame_diamond_5.png" },
  { id: "frame_elite", name: "Elite SVIP", category: "VIP", price: 50000, description: "The ultimate SVIP status crest", imageUrl: "https://api.chatallucan.com/storage/app-assets/frames/vip_frame_god_16.png" },
];

async function loadStoreFrames() {
  try {
    await ensureSeeded();
    const docs = await AppAsset.find({
      category: "frame",
      isActive: true,
    }).sort({ sortOrder: 1, createdAt: 1 });
    if (docs.length > 0) {
      return docs.map((d) => {
        const m = d.meta || {};
        const isVipDefault = /^vip_badge_/.test(d.key);
        const price = m.isFree === true ? 0 : Number(m.price) || 0;
        const vipReq = Number(m.vipRequirement ?? m.vipLevel ?? (isVipDefault ? 1 : 0)) || 0;
        const minLvl = Math.max(1, Number(m.minLevel ?? m.unlockLevel ?? 1) || 1);
        const isFree = m.isFree === true || (price === 0 && minLvl <= 1 && vipReq === 0 && !isVipDefault);
        return {
          id: d.key,
          name: d.name,
          category: m.subCategory || "Standard",
          price,
          isFree,
          currency: m.currency === "diamond" ? "diamond" : "coin",
          minLevel: minLvl,
          vipRequirement: vipReq,
          unlockType: m.unlockType || (isFree ? "free" : vipReq > 0 && price === 0 ? "vip" : "coin"),
          inBackpack: m.inBackpack !== false,
          description: d.description || "",
          imageUrl: resolveAssetUrl(d),
          primaryColor: m.primaryColor || "0xFFFFD700",
          secondaryColor: m.secondaryColor || "0xFFFFA000",
          unlockHint: m.unlockHint || (isFree ? "Free for all users" : ""),
        };
      });
    }
  } catch (e) {
    console.warn("loadStoreFrames fallback:", e.message);
  }
  return DEFAULT_STORE_FRAMES;
}

const DEFAULT_STORE_ANIMATIONS = [
  { id: "anim_golden_phoenix", name: "Golden Phoenix Flight", category: "Mythic", price: 0, isFree: true, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "free", inBackpack: true, description: "Blazing golden phoenix soaring through the room" },
  { id: "anim_cyber_supercar", name: "Cyber Neon Supercar", category: "Luxury", price: 5000, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "coin", inBackpack: true, description: "High-speed neon supercar driving into chat" },
  { id: "anim_dragon_storm", name: "Thunder Dragon", category: "Elemental", price: 15000, isFree: false, currency: "coin", minLevel: 3, vipRequirement: 0, unlockType: "coin_level", inBackpack: true, description: "Lightning storm and thunderous dragon entrance" },
  { id: "anim_royal_carriage", name: "Diamond Royal Carriage", category: "Royal", price: 10000, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 1, unlockType: "vip", inBackpack: true, description: "Enchanted diamond royal horse carriage" },
  { id: "anim_galaxy_spaceship", name: "Galactic Cruiser", category: "Cosmic", price: 25000, isFree: false, currency: "coin", minLevel: 5, vipRequirement: 2, unlockType: "coin_level", inBackpack: true, description: "Cosmic mothership warp-drive entry effect" },
  { id: "anim_supercar", name: "Supercar Phantom", category: "Luxury", price: 5000, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "coin", inBackpack: true, description: "Supercar Phantom entrance" },
  { id: "anim_carriage", name: "Royal Carriage", category: "Royal", price: 10000, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "coin", inBackpack: true, description: "Royal Carriage entrance" },
  { id: "anim_mecha_wings", name: "Mecha Wings", category: "Sci-Fi", price: 15000, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "coin", inBackpack: true, description: "Mecha Wings entrance" },
  { id: "anim_phoenix", name: "Mythic Phoenix", category: "Mythic", price: 25000, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "coin", inBackpack: true, description: "Mythic Phoenix entrance" },
  { id: "anim_dragon", name: "Supreme Dragon", category: "Mythic", price: 50000, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "coin", inBackpack: true, description: "Supreme Dragon entrance" },
];

async function loadStoreAnimations() {
  try {
    await ensureSeeded();
    const docs = await AppAsset.find({ category: "entrance", isActive: true }).sort({ sortOrder: 1, createdAt: 1 });
    if (docs.length > 0) {
      return docs.map((d) => {
        const m = d.meta || {};
        const def = DEFAULT_STORE_ANIMATIONS.find((x) => x.id === d.key) || {};
        const hasExplicitFree = m.isFree !== undefined;
        const hasExplicitPrice = m.price !== undefined && m.price !== "";
        const isFree = hasExplicitFree ? m.isFree === true : (hasExplicitPrice ? Number(m.price) === 0 : Boolean(def.isFree));
        const price = isFree ? 0 : (hasExplicitPrice ? Number(m.price) || 0 : Number(def.price || 0));
        const vipReq = m.vipRequirement !== undefined ? (Number(m.vipRequirement) || 0) : Number(def.vipRequirement || 0);
        const minLvl = Math.max(1, Number(m.minLevel ?? m.unlockLevel ?? def.minLevel ?? 1) || 1);
        return {
          id: d.key,
          name: d.name,
          category: m.subCategory || def.category || "Effect",
          price,
          isFree: isFree || (price === 0 && minLvl <= 1 && vipReq === 0),
          currency: m.currency === "diamond" ? "diamond" : (def.currency || "coin"),
          minLevel: minLvl,
          vipRequirement: vipReq,
          unlockType: m.unlockType || def.unlockType || (isFree ? "free" : "coin"),
          inBackpack: m.inBackpack !== false,
          unlockHint: m.unlockHint || (isFree ? "Free for all users" : ""),
          description: d.description || def.description || "",
          imageUrl: resolveAssetUrl(d),
        };
      });
    }
  } catch (e) {
    console.warn("loadStoreAnimations fallback:", e.message);
  }
  return DEFAULT_STORE_ANIMATIONS;
}

// Get available frames (Extensible registry)
exports.getFrames = async (req, res) => {
  try {
    const frames = await loadStoreFrames();
    return res.status(200).json({ status: true, message: "Frames retrieved", frames });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};

// Get available entry animations
exports.getAnimations = async (req, res) => {
  try {
    const animations = await loadStoreAnimations();
    return res.status(200).json({ status: true, message: "Animations retrieved", animations });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};

// Buy / Claim a frame
exports.buyFrame = async (req, res) => {
  try {
    const { userId, frameId } = req.body;
    if (!userId || !frameId) {
      return res.status(200).json({ status: false, message: "UserId and FrameId are required" });
    }

    const user = await User.findById(userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    const allFrames = await loadStoreFrames();
    const frame = allFrames.find((f) => f.id === frameId);
    if (!frame) return res.status(200).json({ status: false, message: "Invalid frame selection" });

    if (!user.purchasedFrames) user.purchasedFrames = [];

    if (user.purchasedFrames.includes(frameId)) {
      user.currentFrame = frameId;
      user.currentPendant = frameId;
      await user.save();
      return res.status(200).json({ status: true, message: "Frame equipped!", user });
    }

    const isPrivileged = Boolean(user.isAppAdmin || user.isAdmin);
    const uLevel = Number(user.level || 1);
    const uVip = Number(user.vipLevel || (user.isVip ? 1 : 0));

    if (!isPrivileged && frame.minLevel > 1 && uLevel < frame.minLevel) {
      return res.status(200).json({ status: false, message: `Reach User Level ${frame.minLevel} to unlock this frame` });
    }
    if (!isPrivileged && frame.vipRequirement > 0 && uVip < frame.vipRequirement) {
      return res.status(200).json({ status: false, message: `Requires VIP Level ${frame.vipRequirement} to unlock this frame` });
    }

    const cost = frame.isFree ? 0 : Math.max(0, Number(frame.price || 0));
    const debitQuery = { _id: user._id, purchasedFrames: { $ne: frameId } };
    const updateDoc = {
      $addToSet: { purchasedFrames: frameId },
      $set: { currentFrame: frameId, currentPendant: frameId },
    };

    if (cost > 0 && !isPrivileged) {
      if (frame.currency === "diamond") {
        debitQuery.diamond = { $gte: cost };
        updateDoc.$inc = { diamond: -cost };
      } else {
        debitQuery.coin = { $gte: cost };
        updateDoc.$inc = { coin: -cost, spentCoin: cost };
      }
    }

    const updatedUser = await User.findOneAndUpdate(debitQuery, updateDoc, { new: true });
    if (!updatedUser) {
      const latest = await User.findById(user._id);
      if (latest && (latest.purchasedFrames || []).includes(frameId)) {
        const equipped = await User.findByIdAndUpdate(
          user._id,
          { $set: { currentFrame: frameId, currentPendant: frameId } },
          { new: true }
        );
        return res.status(200).json({ status: true, message: "Frame equipped!", user: equipped || latest });
      }
      return res.status(200).json({
        status: false,
        message: frame.currency === "diamond"
          ? `Need ${cost} Diamonds to buy this frame`
          : `Need ${cost} Coins in your wallet`,
      });
    }

    return res.status(200).json({
      status: true,
      message: cost === 0 ? "Free frame unlocked and equipped!" : "Frame purchased and equipped!",
      user: updatedUser,
    });
  } catch (error) {
    console.error("buyFrame error:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal server error during purchase" });
  }
};

// Set active frame
exports.setFrame = async (req, res) => {
  try {
    const { userId, frameId } = req.body;
    const user = await User.findById(userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    if (frameId && frameId !== "") {
      const owned = (user.purchasedFrames || []).includes(frameId);
      const isPrivileged = Boolean(user.isAppAdmin || user.isAdmin);
      if (!owned && !isPrivileged) {
        const allFrames = await loadStoreFrames();
        const frame = allFrames.find((f) => f.id === frameId);
        const uLevel = Number(user.level || 1);
        const uVip = Number(user.vipLevel || (user.isVip ? 1 : 0));
        const vipMatch = frameId.match(/^vip_badge_(\d+)$/);
        const vipUnlocked = vipMatch ? uVip >= parseInt(vipMatch[1], 10) : false;

        if (!vipUnlocked && (!frame || (!frame.isFree && Number(frame.price || 0) > 0))) {
          return res.status(200).json({ status: false, message: "Please purchase or unlock this frame first!" });
        }
        if (frame && frame.minLevel > 1 && uLevel < frame.minLevel) {
          return res.status(200).json({ status: false, message: `Reach User Level ${frame.minLevel} to equip this frame` });
        }
        if (frame && frame.vipRequirement > 0 && uVip < frame.vipRequirement) {
          return res.status(200).json({ status: false, message: `Requires VIP Level ${frame.vipRequirement} to equip this frame` });
        }
        user.purchasedFrames = user.purchasedFrames || [];
        user.purchasedFrames.push(frameId);
      }
    }

    user.currentFrame = frameId || "";
    user.currentPendant = frameId || "";
    await user.save();

    return res.status(200).json({ status: true, message: "Frame equipped successfully", user });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};

// Buy / Claim an entrance animation
exports.buyAnimation = async (req, res) => {
  try {
    const { userId, animationId } = req.body;
    if (!userId || !animationId) {
      return res.status(200).json({ status: false, message: "UserId and AnimationId are required" });
    }

    const user = await User.findById(userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    const storeCatalog = await loadStoreAnimations();
    let anim = storeCatalog.find((a) => a.id === animationId) || DEFAULT_STORE_ANIMATIONS.find((a) => a.id === animationId);
    if (!anim) return res.status(200).json({ status: false, message: "Invalid animation selection" });

    if (!user.purchasedAnimations) user.purchasedAnimations = [];

    if (user.purchasedAnimations.includes(animationId)) {
      user.equippedEntryAnimation = animationId;
      await user.save();
      return res.status(200).json({ status: true, message: "Entrance animation equipped!", user });
    }

    const isPrivileged = Boolean(user.isAppAdmin || user.isAdmin);
    const uLevel = Number(user.level || 1);
    const uVip = Number(user.vipLevel || (user.isVip ? 1 : 0));

    if (!isPrivileged && anim.minLevel > 1 && uLevel < anim.minLevel) {
      return res.status(200).json({ status: false, message: `Reach User Level ${anim.minLevel} to unlock this entrance` });
    }
    if (!isPrivileged && anim.vipRequirement > 0 && uVip < anim.vipRequirement) {
      return res.status(200).json({ status: false, message: `Requires VIP Level ${anim.vipRequirement} to unlock this entrance` });
    }

    const cost = anim.isFree ? 0 : Math.max(0, Number(anim.price || 0));
    const debitQuery = { _id: user._id, purchasedAnimations: { $ne: animationId } };
    const updateDoc = {
      $addToSet: { purchasedAnimations: animationId },
      $set: { equippedEntryAnimation: animationId },
    };

    if (cost > 0 && !isPrivileged) {
      if (anim.currency === "diamond") {
        debitQuery.diamond = { $gte: cost };
        updateDoc.$inc = { diamond: -cost };
      } else {
        debitQuery.coin = { $gte: cost };
        updateDoc.$inc = { coin: -cost, spentCoin: cost };
      }
    }

    const updatedUser = await User.findOneAndUpdate(debitQuery, updateDoc, { new: true });
    if (!updatedUser) {
      const latest = await User.findById(user._id);
      if (latest && (latest.purchasedAnimations || []).includes(animationId)) {
        const equipped = await User.findByIdAndUpdate(
          user._id,
          { $set: { equippedEntryAnimation: animationId } },
          { new: true }
        );
        return res.status(200).json({ status: true, message: "Entrance animation equipped!", user: equipped || latest });
      }
      return res.status(200).json({
        status: false,
        message: anim.currency === "diamond"
          ? `Need ${cost} Diamonds to buy this entrance`
          : `Need ${cost} Coins in your wallet`,
      });
    }

    return res.status(200).json({
      status: true,
      message: cost === 0 ? "Free entrance unlocked and equipped!" : "Entrance animation purchased and equipped!",
      user: updatedUser,
    });
  } catch (error) {
    console.error("buyAnimation error:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal server error during purchase" });
  }
};

// Set active entrance animation
exports.setAnimation = async (req, res) => {
  try {
    const { userId, animationId } = req.body;
    const user = await User.findById(userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    if (animationId && animationId !== "") {
      const owned = (user.purchasedAnimations || []).includes(animationId);
      const isPrivileged = Boolean(user.isAppAdmin || user.isAdmin);
      if (!owned && !isPrivileged) {
        const storeCatalog = await loadStoreAnimations();
        const anim = storeCatalog.find((a) => a.id === animationId) || DEFAULT_STORE_ANIMATIONS.find((a) => a.id === animationId);
        const uLevel = Number(user.level || 1);
        const uVip = Number(user.vipLevel || (user.isVip ? 1 : 0));
        if (!anim || (!anim.isFree && Number(anim.price || 0) > 0)) {
          return res.status(200).json({ status: false, message: "Please purchase or unlock this entrance animation first!" });
        }
        if (anim.minLevel > 1 && uLevel < anim.minLevel) {
          return res.status(200).json({ status: false, message: `Reach User Level ${anim.minLevel} to equip this entrance` });
        }
        if (anim.vipRequirement > 0 && uVip < anim.vipRequirement) {
          return res.status(200).json({ status: false, message: `Requires VIP Level ${anim.vipRequirement} to equip this entrance` });
        }
        user.purchasedAnimations = user.purchasedAnimations || [];
        user.purchasedAnimations.push(animationId);
      }
    }

    user.equippedEntryAnimation = animationId || "";
    await user.save();

    return res.status(200).json({ status: true, message: "Entrance animation equipped successfully", user });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};

const DEFAULT_STORE_BUBBLES = [
  { id: "bubble_cyber", name: "Cyber Neon Bubble", category: "Futuristic", price: 0, isFree: true, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "free", inBackpack: true, primaryColor: "0xFF00E5FF", secondaryColor: "0xFF2979FF", borderColor: "0xFF00E5FF", textColor: "0xFFFFFFFF", description: "Free electric cyan & cobalt glowing chat bubble" },
  { id: "bubble_emerald", name: "Emerald Velvet Bubble", category: "Standard", price: 1200, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "coin", inBackpack: true, primaryColor: "0xFF00897B", secondaryColor: "0xFF004D40", borderColor: "0xFF1DE9B6", textColor: "0xFFFFFFFF", description: "Rich emerald silk bubble with luminous mint border" },
  { id: "bubble_royal_gold", name: "Royal Gold Bubble", category: "Royal", price: 2500, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "coin", inBackpack: true, primaryColor: "0xFF5D4037", secondaryColor: "0xFF2D1E12", borderColor: "0xFFFFD54F", textColor: "0xFFFFF8E1", description: "Ornate gold-rimmed royal palace chat bubble" },
  { id: "bubble_amethyst", name: "Amethyst Mist Bubble", category: "Royal", price: 3200, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "coin", inBackpack: true, primaryColor: "0xFF6A1B9A", secondaryColor: "0xFF311B92", borderColor: "0xFFE040FB", textColor: "0xFFFFFFFF", description: "Mystic twilight violet chat bubble with violet glow" },
  { id: "bubble_crimson", name: "Crimson Velvet Bubble", category: "Battle", price: 4000, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "coin", inBackpack: true, primaryColor: "0xFFB71C1C", secondaryColor: "0xFF4A0E1C", borderColor: "0xFFFF5252", textColor: "0xFFFFFFFF", description: "Bold ruby flame gradient bubble" },
  { id: "bubble_sunset", name: "Sunset Horizon Bubble", category: "Romantic", price: 4500, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "coin", inBackpack: true, primaryColor: "0xFFE65100", secondaryColor: "0xFFC2185B", borderColor: "0xFFFFAB40", textColor: "0xFFFFFFFF", description: "Warm sunset amber to magenta chat bubble" },
  { id: "bubble_diamond", name: "Crystal Diamond Bubble", category: "VIP", price: 6000, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 1, unlockType: "vip", inBackpack: true, primaryColor: "0xFF006064", secondaryColor: "0xFF1A237E", borderColor: "0xFF84FFFF", textColor: "0xFFFFFFFF", description: "Prismatic crystal diamond gradient chat bubble" },
  { id: "bubble_galaxy", name: "Cosmic Nebula Bubble", category: "Cosmic", price: 8500, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 2, unlockType: "vip", inBackpack: true, primaryColor: "0xFF311B92", secondaryColor: "0xFF0D0824", borderColor: "0xFF7C4DFF", textColor: "0xFFFFFFFF", description: "Deep-space nebula chat bubble with stardust rim" },
];

async function loadStoreBubbles() {
  try {
    await ensureSeeded();
    const docs = await AppAsset.find({ category: "chat_bubble", isActive: true }).sort({ sortOrder: 1, createdAt: 1 });
    if (docs.length > 0) {
      return docs.map((d) => {
        const m = d.meta || {};
        const def = DEFAULT_STORE_BUBBLES.find((x) => x.id === d.key) || {};
        const hasExplicitFree = m.isFree !== undefined;
        const hasExplicitPrice = m.price !== undefined && m.price !== "";
        const isFree = hasExplicitFree ? m.isFree === true : (hasExplicitPrice ? Number(m.price) === 0 : Boolean(def.isFree));
        const price = isFree ? 0 : (hasExplicitPrice ? Number(m.price) || 0 : Number(def.price || 0));
        const vipReq = m.vipRequirement !== undefined ? (Number(m.vipRequirement) || 0) : Number(def.vipRequirement || 0);
        const minLvl = Math.max(1, Number(m.minLevel ?? m.unlockLevel ?? def.minLevel ?? 1) || 1);
        return {
          id: d.key,
          name: d.name,
          category: m.subCategory || def.category || "Bubble",
          price,
          isFree: isFree || (price === 0 && minLvl <= 1 && vipReq === 0),
          currency: m.currency === "diamond" ? "diamond" : (def.currency || "coin"),
          minLevel: minLvl,
          vipRequirement: vipReq,
          unlockType: m.unlockType || def.unlockType || (isFree ? "free" : "coin"),
          inBackpack: m.inBackpack !== false,
          primaryColor: m.primaryColor || def.primaryColor || "0xFF00E5FF",
          secondaryColor: m.secondaryColor || def.secondaryColor || "0xFF2979FF",
          borderColor: m.borderColor || def.borderColor || "0xFF00E5FF",
          textColor: m.textColor || def.textColor || "0xFFFFFFFF",
          unlockHint: m.unlockHint || (isFree ? "Free for all users" : `${price.toLocaleString()} Coins`),
          description: d.description || def.description || "",
          imageUrl: resolveAssetUrl(d),
        };
      });
    }
  } catch (e) {
    console.warn("loadStoreBubbles fallback:", e.message);
  }
  return DEFAULT_STORE_BUBBLES;
}

exports.getStoreBubbles = async (req, res) => {
  try {
    const bubbles = await loadStoreBubbles();
    return res.status(200).json({ status: true, message: "Chat bubbles retrieved", bubbles });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};

exports.buyBubble = async (req, res) => {
  try {
    const { userId, bubbleId } = req.body;
    if (!userId || !bubbleId) {
      return res.status(200).json({ status: false, message: "UserId and BubbleId are required" });
    }
    const user = await User.findById(userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    const storeCatalog = await loadStoreBubbles();
    const bubble = storeCatalog.find((b) => b.id === bubbleId) || DEFAULT_STORE_BUBBLES.find((b) => b.id === bubbleId);
    if (!bubble) return res.status(200).json({ status: false, message: "Invalid chat bubble selection" });

    if (!user.purchasedChatBubbles) user.purchasedChatBubbles = [];
    if (user.purchasedChatBubbles.includes(bubbleId)) {
      user.chatBubble = bubbleId;
      await user.save();
      return res.status(200).json({ status: true, message: "Chat bubble equipped!", user });
    }

    const isPrivileged = Boolean(user.isAppAdmin || user.isAdmin);
    const uLevel = Number(user.level || 1);
    const uVip = Number(user.vipLevel || (user.isVip ? 1 : 0));
    if (!isPrivileged && bubble.minLevel > 1 && uLevel < bubble.minLevel) {
      return res.status(200).json({ status: false, message: `Requires User Level ${bubble.minLevel}` });
    }
    if (!isPrivileged && bubble.vipRequirement > 0 && uVip < bubble.vipRequirement) {
      return res.status(200).json({ status: false, message: `Requires VIP Level ${bubble.vipRequirement}` });
    }

    const cost = isPrivileged || bubble.isFree ? 0 : Math.max(0, Number(bubble.price || 0));
    const debitQuery = { _id: user._id, purchasedChatBubbles: { $ne: bubbleId } };
    const updateDoc = {
      $addToSet: { purchasedChatBubbles: bubbleId },
      $set: { chatBubble: bubbleId },
    };

    if (cost > 0) {
      if (bubble.currency === "diamond") {
        debitQuery.diamond = { $gte: cost };
        updateDoc.$inc = { diamond: -cost };
      } else {
        debitQuery.coin = { $gte: cost };
        updateDoc.$inc = { coin: -cost, spentCoin: cost };
      }
    }

    const updatedUser = await User.findOneAndUpdate(debitQuery, updateDoc, { new: true });
    if (!updatedUser) {
      const latest = await User.findById(user._id);
      if (latest && (latest.purchasedChatBubbles || []).includes(bubbleId)) {
        const equipped = await User.findByIdAndUpdate(
          user._id,
          { $set: { chatBubble: bubbleId } },
          { new: true }
        );
        return res.status(200).json({ status: true, message: "Chat bubble equipped!", user: equipped || latest });
      }
      return res.status(200).json({
        status: false,
        message: bubble.currency === "diamond"
          ? "Insufficient Diamonds balance!"
          : "Insufficient Coins balance!",
      });
    }

    return res.status(200).json({
      status: true,
      message: cost === 0 ? "Free chat bubble unlocked and equipped!" : "Chat bubble purchased and equipped!",
      user: updatedUser,
    });
  } catch (error) {
    console.error("buyBubble error:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal server error" });
  }
};

exports.setBubble = async (req, res) => {
  try {
    const { userId, bubbleId } = req.body;
    const user = await User.findById(userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    if (bubbleId && bubbleId !== "") {
      const owned = (user.purchasedChatBubbles || []).includes(bubbleId);
      const isPrivileged = Boolean(user.isAppAdmin || user.isAdmin);
      const vipMatch = bubbleId.match(/^vip_bubble_(\d+)$/);
      const uVip = Number(user.vipLevel || (user.isVip ? 1 : 0));
      const vipUnlocked = vipMatch ? uVip >= parseInt(vipMatch[1], 10) : false;

      if (!owned && !vipUnlocked && !isPrivileged) {
        const storeCatalog = await loadStoreBubbles();
        const bubble = storeCatalog.find((b) => b.id === bubbleId) || DEFAULT_STORE_BUBBLES.find((b) => b.id === bubbleId);
        const uLevel = Number(user.level || 1);
        if (!bubble || (!bubble.isFree && Number(bubble.price || 0) > 0)) {
          return res.status(200).json({ status: false, message: "Please purchase or unlock this chat bubble first!" });
        }
        if (bubble.minLevel > 1 && uLevel < bubble.minLevel) {
          return res.status(200).json({ status: false, message: `Reach User Level ${bubble.minLevel} to equip this bubble` });
        }
        if (bubble.vipRequirement > 0 && uVip < bubble.vipRequirement) {
          return res.status(200).json({ status: false, message: `Requires VIP Level ${bubble.vipRequirement} to equip this bubble` });
        }
        user.purchasedChatBubbles = user.purchasedChatBubbles || [];
        user.purchasedChatBubbles.push(bubbleId);
      }
    }

    user.chatBubble = bubbleId || "";
    await user.save();

    return res.status(200).json({ status: true, message: "Chat bubble equipped successfully", user });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};

// Claim Treasure Chest Reward from Audio / Video Room
exports.claimChestReward = async (req, res) => {
  try {
    const { userId, roomId, tierIndex } = req.body || {};
    if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
      return res.status(400).json({ status: false, message: "Valid User ID is required" });
    }
    if (req.user && String(req.user._id) !== String(userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot claim reward for another user." });
    }
    if (!roomId || !mongoose.Types.ObjectId.isValid(roomId)) {
      return res.status(400).json({ status: false, message: "Valid roomId is required to claim chest rewards" });
    }

    const parsedTier = Number(tierIndex);
    if (!Number.isInteger(parsedTier) || parsedTier < 0 || parsedTier > 3) {
      return res.status(400).json({ status: false, message: "Valid tierIndex (0-3) is required" });
    }

    const liveUser = await LiveUser.findOne({
      $or: [{ _id: roomId }, { liveStreamingId: roomId }],
    });
    if (!liveUser) {
      return res.status(404).json({ status: false, message: "Active live room not found" });
    }

    const uidStr = String(userId);
    const isHost = liveUser.userId && String(liveUser.userId) === uidStr;
    const isAdmin = Array.isArray(liveUser.admins) && liveUser.admins.some((a) => String(a && (a.userId || a._id || a)) === uidStr);
    const isViewer = Array.isArray(liveUser.view) && liveUser.view.some((v) => String(v && (v.userId || v._id || v)) === uidStr);
    const isSeated = Array.isArray(liveUser.seats) && liveUser.seats.some((s) => s && s.userId && String(s.userId) === uidStr);
    if (!isHost && !isAdmin && !isViewer && !isSeated) {
      return res.status(403).json({ status: false, message: "You must be an active participant in the room to claim chest rewards" });
    }

    // Define chest rewards for each tier matching client tiers
    const chestRewardTiers = [
      {
        tier: 1,
        requiredLevel: 1,
        name: "Copper Treasure Chest",
        diamonds: 1300,
        frameId: "frame_silver",
        frameName: "Sunset Glow Frame",
        animationId: "anim_supercar",
      },
      {
        tier: 2,
        requiredLevel: 5,
        name: "Silver Crystal Chest",
        diamonds: 5320,
        frameId: "frame_cyber_neon",
        frameName: "Emerald Thunder Frame",
        animationId: "anim_carriage",
      },
      {
        tier: 3,
        requiredLevel: 8,
        name: "Purple Royal Chest",
        diamonds: 5320,
        frameId: "frame_galaxy_nebula",
        frameName: "Golden Horizon Banner",
        animationId: "anim_mecha_wings",
      },
      {
        tier: 4,
        requiredLevel: 10,
        name: "Golden Emperor Chest",
        diamonds: 6700,
        frameId: "frame_royal_gold",
        frameName: "Celestial Thunder Frame",
        animationId: "anim_dragon",
      },
    ];

    const tier = chestRewardTiers[parsedTier];
    const roomLevel = Number(liveUser.roomLevel || 1);
    if (roomLevel < tier.requiredLevel) {
      return res.status(403).json({
        status: false,
        message: `Reach Room Level ${tier.requiredLevel} to unlock ${tier.name}!`,
      });
    }

    const targetExp = Number(liveUser.roomTargetExp) > 0 ? Number(liveUser.roomTargetExp) : 5250;
    const roomPower = Math.min(100, Math.round((Number(liveUser.roomExp || 0) / targetExp) * 100));
    const pkScore = Number(liveUser.pkState && liveUser.pkState.score1 || 0) + Number(liveUser.pkState && liveUser.pkState.score2 || 0);
    const pkPower = Math.min(100, Math.round((pkScore / 1000) * 100));
    const serverPowerBar = Math.max(roomPower, pkPower);

    if (serverPowerBar < 100) {
      return res.status(403).json({
        status: false,
        message: `Power bar must reach 100% to claim chest rewards (server progress: ${serverPowerBar}%)`,
      });
    }

    const sessionId = String(liveUser.liveStreamingId || liveUser._id);
    const claimKey = `chest_${sessionId}_tier_${parsedTier}`;

    const existingUser = await User.findById(userId);
    if (!existingUser) {
      return res.status(404).json({ status: false, message: "User not found" });
    }

    const updatedUser = await User.findOneAndUpdate(
      { _id: existingUser._id, pkChestsClaimed: { $ne: claimKey } },
      {
        $addToSet: {
          pkChestsClaimed: claimKey,
          purchasedFrames: tier.frameId,
          purchasedAnimations: tier.animationId,
        },
        $inc: { diamond: tier.diamonds },
        $set: { equippedEntryAnimation: tier.animationId },
      },
      { new: true }
    );
    if (!updatedUser) {
      return res.status(409).json({
        status: false,
        message: "Treasure chest already claimed for this room session!",
      });
    }

    // Broadcast in socket if roomId is active
    if (global.io && roomId) {
      global.io.emit("treasureChestClaimed", {
        roomId: roomId,
        userId: updatedUser._id,
        userName: updatedUser.name,
        userImage: updatedUser.profileImage,
        tierName: tier.name,
        diamonds: tier.diamonds,
        frameName: tier.frameName,
      });
    }

    return res.status(200).json({
      status: true,
      message: `Congratulations! You received ${tier.diamonds} Diamonds, ${tier.frameName}, and exclusive entrance animation!`,
      diamonds: updatedUser.diamond,
      awardedDiamonds: tier.diamonds,
      frameId: tier.frameId,
      frameName: tier.frameName,
      animationId: tier.animationId,
      user: updatedUser,
    });
  } catch (error) {
    console.error("claimChestReward error:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal server error" });
  }
};






// [Backend] Global search for users by uniqueId (exact or partial, with optional ID:/# prefix), _id, name, or username
exports.globalSearch = async (req, res) => {
  try {
    const rawQuery = (req.query.query || "").toString().trim();
    const cleanedIdQuery = rawQuery.replace(/^(id\s*[:#-]?\s*|#)/i, "").trim();
    let searchQuery = {
      isBlock: { $ne: true },
      isDeleted: { $ne: true },
      email: { $not: /^system_room_host_\d+@chatallucan\.com$/i },
    };

    if (cleanedIdQuery.length > 0 || rawQuery.length > 0) {
      const target = cleanedIdQuery.length > 0 ? cleanedIdQuery : rawQuery;
      const escaped = target.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
      const orConditions = [
        { name: { $regex: escaped, $options: "i" } },
        { username: { $regex: escaped, $options: "i" } },
      ];

      if (/^[0-9a-fA-F]{24}$/.test(target)) {
        orConditions.push({ _id: target });
      }

      if (/^\d+$/.test(target)) {
        const numericVal = parseInt(target, 10);
        orConditions.push({ uniqueId: numericVal });
        orConditions.push({
          $expr: {
            $regexMatch: {
              input: { $toString: { $ifNull: ["$uniqueId", ""] } },
              regex: escaped,
            },
          },
        });
      }

      searchQuery.$or = orConditions;
    }

    const users = await User.find(searchQuery)
      .select("name username uniqueId profileImage age gender level isVip bio isAdmin isOnline currentFrame")
      .sort({ isVip: -1, createdAt: -1 })
      .limit(30)
      .lean();

    // Prioritize exact uniqueId matches at the top
    if (cleanedIdQuery.length > 0 && /^\d+$/.test(cleanedIdQuery)) {
      users.sort((a, b) => {
        const aExact = a.uniqueId != null && a.uniqueId.toString() === cleanedIdQuery ? 1 : 0;
        const bExact = b.uniqueId != null && b.uniqueId.toString() === cleanedIdQuery ? 1 : 0;
        return bExact - aExact;
      });
    }

    return res.status(200).json({
      status: true,
      message: "Search successful",
      user: users
    });
  } catch (error) {
    console.error(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [App] Send 6-digit Email OTP
exports.sendEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    if (!rawEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(rawEmail)) {
      return res.status(400).json({ status: false, message: "Please enter a valid email address." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const existing = await EmailOtp.findOne({ email: rawEmail });
    if (existing && existing.lastSentAt && Date.now() - new Date(existing.lastSentAt).getTime() < 55 * 1000) {
      const waitSec = Math.ceil((55 * 1000 - (Date.now() - new Date(existing.lastSentAt).getTime())) / 1000);
      return res.status(429).json({
        status: false,
        message: `Please wait ${waitSec}s before requesting another OTP.`,
      });
    }

    const otp = String(crypto.randomInt(100000, 1000000));
    const otpHash = hashEmailOtp(rawEmail, otp);
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000);

    await EmailOtp.findOneAndUpdate(
      { email: rawEmail },
      { email: rawEmail, otpHash, attempts: 0, lastSentAt: new Date(), expiresAt },
      { upsert: true, new: true }
    );

    const mailRes = await notificationUtil.sendEmailNotification(
      rawEmail,
      "Chat All U Can - Your Login OTP",
      `Your verification code is: ${otp}\n\nThis code is valid for 10 minutes. Do not share it with anyone.`
    );
    if (mailRes && mailRes.status === false) {
      return res.status(500).json({ status: false, message: "Failed to send OTP email. Please try again." });
    }

    return res.status(200).json({
      status: true,
      message: "OTP sent to your email address.",
      expiresInSeconds: 600,
    });
  } catch (error) {
    console.log("sendEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Failed to send OTP" });
  }
};

// [App] Verify 6-digit Email OTP & Log In (returns existing account for email)
exports.verifyEmailOtp = async (req, res) => {
  try {
    const rawEmail = typeof req.body.email === "string" ? req.body.email.toLowerCase().trim() : "";
    const rawOtp = req.body.otp !== undefined && req.body.otp !== null ? String(req.body.otp).trim() : "";

    if (!rawEmail || !rawOtp) {
      return res.status(400).json({ status: false, message: "Email and OTP are required." });
    }

    const isBanned = await findBannedMatch({ email: rawEmail });
    if (isBanned) {
      return res.status(200).json({
        status: false,
        message: "This account / email has been permanently blocked by the administration.",
      });
    }

    const otpDoc = await EmailOtp.findOne({ email: rawEmail });
    if (!otpDoc || !otpDoc.expiresAt || new Date(otpDoc.expiresAt).getTime() < Date.now()) {
      return res.status(401).json({ status: false, message: "OTP expired or not requested. Please request a new OTP." });
    }

    if ((otpDoc.attempts || 0) >= 5) {
      await EmailOtp.deleteOne({ _id: otpDoc._id });
      return res.status(429).json({ status: false, message: "Too many failed attempts. Please request a new OTP." });
    }

    const expectedHash = hashEmailOtp(rawEmail, rawOtp);
    if (otpDoc.otpHash !== expectedHash) {
      await EmailOtp.updateOne({ _id: otpDoc._id }, { $inc: { attempts: 1 } });
      return res.status(401).json({ status: false, message: "Invalid OTP. Please check and try again." });
    }

    await EmailOtp.deleteOne({ _id: otpDoc._id });

    const user = await findUserByEmailCaseInsensitive(rawEmail);
    if (user) {
      if (user.isBlock) {
        return res.status(200).json({ status: false, message: "You are blocked by the admin." });
      }
      if (user.isDeleted) {
        const vipLv = effectiveVipLevel(user);
        const usedRecoveries = Number(user.idDeleteRecoverCount || 0);
        const wantRecover = req.body.recoverDeleted === true || req.body.recoverDeleted === "true";
        if (vipLv >= 16 && usedRecoveries < 3) {
          if (wantRecover) {
            user.isDeleted = false;
            user.deletedAt = null;
            user.idDeleteRecoverCount = usedRecoveries + 1;
            await user.save();
          } else {
            return res.status(200).json({
              status: false,
              canRecoverId: true,
              userId: user._id,
              remainingRecoveries: 3 - usedRecoveries,
              message: `This VIP 16 ID was deleted. Recover it now (${3 - usedRecoveries} recoveries left)!`,
            });
          }
        } else {
          return res.status(200).json({
            status: false,
            message: "This account has been deleted and recovery limit is exhausted.",
          });
        }
      }
      if (!user.isApproved) {
        return res.status(200).json({ status: false, message: "Your account is pending approval. Please contact admin.", isApproved: false });
      }

      req.body.loginType = req.body.loginType || "1";
      req.body.email = rawEmail;
      const user_ = await userFunction(user, req);

      return res.status(200).json({
        status: true,
        message: "OTP Login Success",
        user: user_,
        token: signUserJwt(user_),
      });
    }

    if (req.body.requireExisting === true || req.body.requireExisting === "true") {
      return res.status(200).json({
        status: false,
        isRegistrationRequired: true,
        message: "No account found with this email. Please sign up first.",
      });
    }

    const newUser = new User();
    newUser.uniqueId = await generateUniqueId();
    newUser.date = moment(new Date()).format("YYYY-MM-DD, HH:mm:ss A");
    newUser.isApproved = true;
    req.body.loginType = req.body.loginType || "1";
    req.body.email = rawEmail;
    if (!req.body.name) req.body.name = rawEmail.split("@")[0];
    if (!req.body.gender) req.body.gender = "male";
    if (!req.body.country) req.body.country = "Global";

    const newUser_ = await userFunction(newUser, req);
    return res.status(200).json({
      status: true,
      message: "OTP Verified & Account Created",
      user: newUser_,
      token: signUserJwt(newUser_),
    });
  } catch (error) {
    console.log("verifyEmailOtp error:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};



exports.addCloseFriend = async (req, res) => {
  try {
    const { userId, friendId } = req.body;
    if (!userId || !friendId) {
      return res.status(200).json({ status: false, message: "userId and friendId are required." });
    }
    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User not found." });
    }
    if (user.closeFriends.length >= 3) {
      return res.status(200).json({ status: false, message: "You can only have up to 3 close friends." });
    }
    if (user.closeFriends.includes(friendId)) {
      return res.status(200).json({ status: false, message: "Already a close friend." });
    }
    user.closeFriends.push(friendId);
    await user.save();
    return res.status(200).json({ status: true, message: "Close friend added successfully." });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal server error" });
  }
};



exports.removeCloseFriend = async (req, res) => {
  try {
    const { userId, friendId } = req.body;
    if (!userId || !friendId) {
      return res.status(200).json({ status: false, message: "userId and friendId are required." });
    }
    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User not found." });
    }
    user.closeFriends = user.closeFriends.filter(id => id.toString() !== friendId.toString());
    await user.save();
    return res.status(200).json({ status: true, message: "Close friend removed successfully." });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal server error" });
  }
};



exports.getRecommendedUsers = async (req, res) => {
  try {
    const users = await User.aggregate([
      { $match: { isFake: false, isBlock: false } },
      { $sample: { size: 10 } },
      { $project: { name: 1, uniqueId: 1, profileImage: 1, country: 1, isVIP: 1, isLive: 1, gender: 1 } }
    ]);
    return res.status(200).json({ status: true, message: "Recommended users fetched.", users });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal server error" });
  }
};



exports.requestCloseFriend = async (req, res) => {
  try {
    const { userId, friendId } = req.body;
    if (!userId || !friendId) return res.status(200).json({ status: false, message: "userId and friendId are required." });
    
    const friend = await User.findById(friendId);
    if (!friend) return res.status(200).json({ status: false, message: "User not found." });
    
    if (friend.closeFriends.includes(userId)) return res.status(200).json({ status: false, message: "Already a close friend." });
    if (friend.closeFriendRequests.includes(userId)) return res.status(200).json({ status: false, message: "Request already sent." });
    if (friend.closeFriends.length >= 3) return res.status(200).json({ status: false, message: "User already has max close friends." });
    
    friend.closeFriendRequests.push(userId);
    await friend.save();
    return res.status(200).json({ status: true, message: "Close friend request sent successfully." });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message });
  }
};

exports.approveCloseFriend = async (req, res) => {
  try {
    const { userId, requesterId } = req.body;
    if (!userId || !requesterId) return res.status(200).json({ status: false, message: "userId and requesterId required." });
    
    const user = await User.findById(userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found." });
    
    if (user.closeFriends.length >= 3) return res.status(200).json({ status: false, message: "You can only have up to 3 close friends." });
    
    user.closeFriendRequests = user.closeFriendRequests.filter(id => id.toString() !== requesterId.toString());
    if (!user.closeFriends.includes(requesterId)) {
      user.closeFriends.push(requesterId);
    }
    await user.save();
    
    // Also add mutually
    const requester = await User.findById(requesterId);
    if (requester && !requester.closeFriends.includes(userId) && requester.closeFriends.length < 3) {
      requester.closeFriends.push(userId);
      await requester.save();
    }
    
    return res.status(200).json({ status: true, message: "Close friend request approved." });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message });
  }
};

exports.rejectCloseFriend = async (req, res) => {
  try {
    const { userId, requesterId } = req.body;
    if (!userId || !requesterId) return res.status(200).json({ status: false, message: "userId and requesterId required." });
    
    const user = await User.findById(userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found." });
    
    user.closeFriendRequests = user.closeFriendRequests.filter(id => id.toString() !== requesterId.toString());
    await user.save();
    
    return res.status(200).json({ status: true, message: "Close friend request rejected." });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message });
  }
};

exports.getCloseFriendRequests = async (req, res) => {
  try {
    const { userId } = req.query;
    if (!userId) return res.status(200).json({ status: false, message: "userId is required." });
    
    const user = await User.findById(userId).populate("closeFriendRequests", "name profileImage uniqueId");
    if (!user) return res.status(200).json({ status: false, message: "User not found." });
    
    return res.status(200).json({ status: true, message: "Success", requests: user.closeFriendRequests });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message });
  }
};

// ==== Nearby Feature ====
exports.updateLocation = async (req, res) => {
  try {
    if (!req.user || !req.user._id) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const { longitude, latitude } = req.body;
    if (longitude === undefined || latitude === undefined) {
      return res.status(400).json({ status: false, message: "longitude and latitude are required" });
    }
    const lng = parseFloat(longitude);
    const lat = parseFloat(latitude);
    if (!Number.isFinite(lng) || !Number.isFinite(lat) || lng < -180 || lng > 180 || lat < -90 || lat > 90) {
      return res.status(400).json({ status: false, message: "Invalid longitude or latitude values" });
    }
    const user = await User.findById(req.user._id);
    if (!user) return res.status(404).json({ status: false, message: "User not found" });

    user.location = {
      type: 'Point',
      coordinates: [lng, lat]
    };
    await user.save();
    return res.status(200).json({ status: true, message: "Location updated successfully" });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.getNearbyUsers = async (req, res) => {
  try {
    if (!req.user || !req.user._id) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const { longitude, latitude, maxDistance = 50000 } = req.query; // maxDistance in meters, default 50km
    if (!longitude || !latitude) {
      return res.status(400).json({ status: false, message: "longitude and latitude are required" });
    }
    const lng = parseFloat(longitude);
    const lat = parseFloat(latitude);
    const dist = Math.max(1, parseInt(maxDistance, 10) || 50000);
    if (!Number.isFinite(lng) || !Number.isFinite(lat) || lng < -180 || lng > 180 || lat < -90 || lat > 90) {
      return res.status(400).json({ status: false, message: "Invalid longitude or latitude values" });
    }

    const users = await User.find({
      location: {
        $near: {
          $maxDistance: dist,
          $geometry: {
            type: "Point",
            coordinates: [lng, lat]
          }
        }
      },
      _id: { $ne: req.user._id },
      isBlock: false
    }).limit(20);

    return res.status(200).json({ status: true, message: "Nearby users fetched", users });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// ==== Profile Visitors Feature ====
const ProfileVisit = require("./profileVisit.model");

exports.recordVisit = async (req, res) => {
  try {
    const visitedUserId = req.body.visitedUserId || req.query.visitedUserId;
    const visitorId = req.body.visitorId || req.body.userId || req.query.userId || req.user?._id;
    if (!visitedUserId || !visitorId) {
      return res.status(200).json({ status: false, message: "visitedUserId and visitorId are required" });
    }
    if (visitedUserId.toString() === visitorId.toString()) {
      return res.status(200).json({ status: true, message: "Self visit not recorded" });
    }

    // Upsert the profile visit
    await ProfileVisit.findOneAndUpdate(
      { visitorId: visitorId, visitedUserId: visitedUserId },
      { timestamp: Date.now() },
      { upsert: true, new: true }
    );

    return res.status(200).json({ status: true, message: "Visit recorded" });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.getVisitors = async (req, res) => {
  try {
    const visitedId = req.query.userId || req.query.visitedUserId || req.user?._id;
    if (!visitedId) {
      return res.status(200).json({ status: false, message: "userId is required", visitors: [] });
    }
    const visits = await ProfileVisit.find({ visitedUserId: visitedId })
      .populate("visitorId", "name profileImage gender age country")
      .sort({ timestamp: -1 })
      .limit(50);
      
    // Filter out null populated users (if deleted)
    const validVisits = visits.filter(v => v.visitorId != null);
    
    return res.status(200).json({ status: true, message: "Visitors fetched", visitors: validVisits });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.transferCurrency = async (req, res) => {
  try {
    const bodySenderId = req.body.senderId;
    const senderId = req.user ? String(req.user._id) : bodySenderId;
    const { receiverId, type, amount } = req.body;
    if (!senderId || !receiverId || !type || amount === undefined) {
      return res.status(200).json({ status: false, message: "Missing required transfer fields" });
    }
    if (req.user && bodySenderId && String(bodySenderId) !== String(req.user._id)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot transfer from another user's wallet." });
    }

    if (senderId.toString() === receiverId.toString()) {
      return res.status(200).json({ status: false, message: "You cannot transfer currency to yourself" });
    }

    const transferAmount = Math.floor(Number(amount));
    if (isNaN(transferAmount) || transferAmount <= 0) {
      return res.status(200).json({ status: false, message: "Please enter a valid amount greater than 0" });
    }

    if (type !== "coin" && type !== "diamond") {
      return res.status(200).json({ status: false, message: "Invalid currency type. Must be 'coin' or 'diamond'" });
    }

    const [senderDoc, receiverDoc] = await Promise.all([
      User.findById(senderId),
      User.findById(receiverId)
    ]);

    if (!senderDoc) {
      return res.status(200).json({ status: false, message: "Sender not found" });
    }
    if (!receiverDoc) {
      return res.status(200).json({ status: false, message: "Recipient user not found" });
    }

    // 5% platform fee deduction
    const fee = Math.ceil(transferAmount * 0.05);
    const netReceived = transferAmount - fee;
    const field = type === "coin" ? "coin" : "diamond";

    // Atomic sender debit with balance guard
    const sender = await User.findOneAndUpdate(
      { _id: senderDoc._id, [field]: { $gte: transferAmount } },
      { $inc: { [field]: -transferAmount } },
      { new: true }
    );
    if (!sender) {
      return res.status(200).json({
        status: false,
        message: `Insufficient ${type}s. You have ${senderDoc[field] || 0} ${type}s.`,
      });
    }

    const receiver = await User.findByIdAndUpdate(
      receiverDoc._id,
      { $inc: { [field]: netReceived } },
      { new: true }
    );

    // History record for sender (outflow)
    const historyOut = new History();
    historyOut.userId = sender._id;
    historyOut.receiverId = receiver._id;
    historyOut.isIncome = false;
    historyOut.type = type === "coin" ? 12 : 13;
    if (type === "coin") historyOut.coin = transferAmount;
    else historyOut.diamond = transferAmount;
    historyOut.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    // History record for receiver (inflow)
    const historyIn = new History();
    historyIn.userId = sender._id;
    historyIn.receiverId = receiver._id;
    historyIn.isIncome = true;
    historyIn.type = type === "coin" ? 12 : 13;
    if (type === "coin") historyIn.coin = netReceived;
    else historyIn.diamond = netReceived;
    historyIn.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    await Promise.all([
      historyOut.save(),
      historyIn.save()
    ]);

    const label = type === "coin" ? "Coins" : "Diamonds";
    const notifTitle = `💰 Received ${netReceived} ${label}!`;
    const notifMsg = `${sender.name || "A user"} sent you ${netReceived} ${label} directly!`;

    try {
      await Notification.create({
        receiverId: receiver._id,
        userId: sender._id,
        type: 4,
        title: notifTitle,
        message: notifMsg,
        image: sender.profileImage || "",
      });
    } catch (_) {}

    if (receiver.fcm_token) {
      notificationUtil.sendFCMNotification(receiver.fcm_token, notifTitle, notifMsg).catch(() => {});
    }

    // Real-time socket updates
    if (global.io) {
      global.io.to(sender._id.toString()).emit("balanceUpdated", {
        coin: sender.coin,
        diamond: sender.diamond
      });
      global.io.to(receiver._id.toString()).emit("balanceUpdated", {
        coin: receiver.coin,
        diamond: receiver.diamond
      });
      global.io.to(receiver._id.toString()).emit("currencyReceived", {
        senderName: sender.name,
        senderImage: sender.profileImage || "",
        type: label,
        amount: netReceived,
        fee: fee,
        originalAmount: transferAmount,
        message: notifMsg,
      });
    }

    return res.status(200).json({
      status: true,
      message: `Successfully sent ${netReceived} ${type}s to ${receiver.name} (5% platform fee of ${fee} ${type}s deducted)`,
      senderCoin: sender.coin,
      senderDiamond: sender.diamond,
      receiverCoin: receiver.coin,
      receiverDiamond: receiver.diamond,
      fee: fee,
      netReceived: netReceived
    });
  } catch (error) {
    console.error("transferCurrency Error:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};

const HONOR_TIERS = [
  { level: 1, name: "H.1", monthValue: 54000, color: 0xFFB0BEC5, privileges: ["Unlock +1 Close Friend Seat", "Exclusive H.1 Badge", "Profile Honor Glow"] },
  { level: 2, name: "H.2", monthValue: 92000, color: 0xFFA5D6A7, privileges: ["Unlock +2 Close Friend Seats", "Exclusive H.2 Green Badge", "Custom Chat Bubble"] },
  { level: 3, name: "H.3", monthValue: 180000, color: 0xFFFFCCBC, privileges: ["Unlock +3 Close Friend Seats", "Exclusive H.3 Bronze Badge", "Room Entrance Flash"] },
  { level: 4, name: "H.4", monthValue: 313000, color: 0xFFD1C4E9, privileges: ["Unlock +4 Close Friend Seats", "Exclusive H.4 Purple Badge", "VIP Intimacy Boost"] },
  { level: 5, name: "H.5", monthValue: 515000, color: 0xFFB3E5FC, privileges: ["Unlock +5 Close Friend Seats", "Exclusive H.5 Blue Shield", "Luxury Profile Frame"] },
  { level: 6, name: "H.6", monthValue: 890000, color: 0xFFC5CAE9, privileges: ["Unlock +6 Close Friend Seats", "Exclusive H.6 Indigo Badge", "Special Gift Discount"] },
  { level: 7, name: "H.7", monthValue: 1600000, color: 0xFFFFE082, privileges: ["Unlock +7 Close Friend Seats", "Exclusive H.7 Amber Crest", "Global Entry Alert"] },
  { level: 8, name: "H.8", monthValue: 4500000, color: 0xFFFFAB91, privileges: ["Unlock +8 Close Friend Seats", "Exclusive H.8 Crimson Badge", "Top Gifter Crown"] },
  { level: 9, name: "H.9", monthValue: 11450000, color: 0xFFFFF59D, privileges: ["Unlock +9 Close Friend Seats", "Exclusive H.9 Gold Crown", "Custom Room Effect"] },
  { level: 10, name: "H.10", monthValue: 28875000, color: 0xFFFFCC80, privileges: ["Unlock +10 Close Friend Seats", "Exclusive H.10 Grandmaster Badge", "Full Room Priority"] },
  { level: 11, name: "H.11", monthValue: 73700000, color: 0xFFA7FFEB, privileges: ["Unlock +11 Close Friend Seats", "Exclusive H.11 Emerald Emperor Crest", "Animated Entrance Banner"] },
  { level: 12, name: "H.12", monthValue: 298500000, color: 0xFFFFF176, privileges: ["Unlock +12 Close Friend Seats", "Exclusive H.12 Gold Legend Crest", "Server Wide Broadcast"] },
  { level: 13, name: "H.13", monthValue: 693000000, color: 0xFFF8BBD0, privileges: ["All 12+ Close Friend Seats Unlocked", "Exclusive H.13 Celestial Mythic Crest", "Custom 3D Avatar Halo & VIP Service"] }
];

// Get Close Friends Dashboard (Image 1)
exports.getCloseFriendsDashboard = async (req, res) => {
  try {
    const userId = req.query.userId || req.body.userId;
    if (!userId) return res.status(200).json({ status: false, message: "userId is required" });

    const user = await User.findById(userId).populate("closeFriends", "name profileImage uniqueId gender age level diamond");
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    const currentMonthVal = user.honorMonthValue || 54000;
    let unlockedSeats = 3; // default 3 available seats
    for (let tier of HONOR_TIERS) {
      if (currentMonthVal >= tier.monthValue) {
        unlockedSeats = Math.min(12, 3 + tier.level - 1);
      }
    }
    const vipSoulmateSlots = getSoulmateMaxSlots(effectiveVipLevel(user));
    unlockedSeats = Math.max(unlockedSeats, vipSoulmateSlots);

    const occupiedFriends = (user.closeFriends || []).map((f, idx) => ({
      slotIndex: idx,
      userId: f._id,
      name: f.name,
      profileImage: f.profileImage,
      gender: f.gender,
      age: f.age,
      intimacyPoints: 1250 + (idx * 500),
      relationType: idx === 0 ? "Soulmate" : "Bestie",
    }));

    return res.status(200).json({
      status: true,
      unlockedSeats: unlockedSeats,
      soulmateSlots: vipSoulmateSlots,
      totalSlots: 12,
      occupiedFriends: occupiedFriends,
      honorLevel: user.honorLevel || 1,
      honorMonthValue: currentMonthVal,
    });
  } catch (error) {
    console.error("getCloseFriendsDashboard error:", error);
    return res.status(500).json({ status: false, error: error.message });
  }
};

// Get Honor Level Progression (Images 3 & 4)
exports.getHonorLevelDetails = async (req, res) => {
  try {
    const userId = req.query.userId || req.body.userId;
    let currentMonthValue = 54000;
    let currentLevel = 1;

    if (userId) {
      const user = await User.findById(userId);
      if (user) {
        currentMonthValue = user.honorMonthValue || 54000;
        currentLevel = user.honorLevel || 1;
      }
    }

    return res.status(200).json({
      status: true,
      currentMonthValue: currentMonthValue,
      currentLevel: currentLevel,
      tiers: HONOR_TIERS,
    });
  } catch (error) {
    console.error("getHonorLevelDetails error:", error);
    return res.status(500).json({ status: false, error: error.message });
  }
};

// Invite / Propose to Close Friend (Image 5)
exports.inviteCloseFriend = async (req, res) => {
  try {
    const { userId, targetUserId, relationType } = req.body;
    if (!userId || !targetUserId) {
      return res.status(200).json({ status: false, message: "Invalid parameters" });
    }

    const sender = await User.findById(userId);
    const target = await User.findById(targetUserId);
    if (!sender || !target) return res.status(200).json({ status: false, message: "User not found" });

    if (!target.closeFriendRequests) target.closeFriendRequests = [];
    if (!target.closeFriendRequests.includes(sender._id)) {
      target.closeFriendRequests.push(sender._id);
      await target.save();
    }

    if (global.io) {
      global.io.in(targetUserId.toString()).emit("closeFriendProposal", {
        senderId: sender._id,
        senderName: sender.name,
        senderImage: sender.profileImage,
        relationType: relationType || "Bestie",
      });
    }

    return res.status(200).json({
      status: true,
      message: `Close friend proposal sent to ${target.name}!`,
    });
  } catch (error) {
    console.error("inviteCloseFriend error:", error);
    return res.status(500).json({ status: false, error: error.message });
  }
};

// Relationship Ranking
exports.getRelationshipRanking = async (req, res) => {
  try {
    const users = await User.find({ isBlock: false })
      .select("name profileImage uniqueId gender age diamond closeFriends")
      .limit(20);

    const rankings = users.map((u, i) => ({
      rank: i + 1,
      userId: u._id,
      name: u.name,
      profileImage: u.profileImage,
      partnerName: `Partner ${i + 1}`,
      partnerImage: `https://randomuser.me/api/portraits/women/${(i * 3 + 10) % 90}.jpg`,
      intimacyPoints: (20 - i) * 8500 + 1200,
      relationType: i % 2 === 0 ? "Soulmate" : "Bestie",
    }));

    return res.status(200).json({ status: true, ranking: rankings });
  } catch (error) {
    console.error("getRelationshipRanking error:", error);
    return res.status(500).json({ status: false, error: error.message });
  }
};

// Direct Diamonds and Coins Transfer (Peer-to-Peer with 5% Platform Deduction)
exports.directTransfer = async (req, res) => {
  try {
    const bodySenderIdRaw = req.body.senderId || req.body.fromUserId || req.body.sender;
    const senderIdRaw = req.user ? String(req.user._id) : bodySenderIdRaw;
    const receiverIdRaw = req.body.receiverId || req.body.toUserId || req.body.receiver;
    const currencyRaw = req.body.currency || req.body.currencyType || req.body.type;
    const amountRaw = req.body.amount ?? req.body.coins ?? req.body.diamonds;

    if (
      req.user &&
      bodySenderIdRaw &&
      String(bodySenderIdRaw).trim() !== String(req.user._id) &&
      String(bodySenderIdRaw).trim() !== String(req.user.uniqueId)
    ) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot transfer from another user's wallet." });
    }

    if (!senderIdRaw || !receiverIdRaw || !currencyRaw || amountRaw === undefined || amountRaw === null || amountRaw === "") {
      return res.status(200).json({ status: false, message: "Missing required transfer parameters!" });
    }

    const currency = currencyRaw.toString().trim().toLowerCase();
    if (!currency.includes("diamond") && !currency.includes("coin")) {
      return res.status(200).json({ status: false, message: "Invalid currency type. Must be 'coin' or 'diamond'." });
    }

    const numAmount = Math.floor(Number(amountRaw));
    if (isNaN(numAmount) || numAmount <= 0) {
      return res.status(200).json({ status: false, message: "Invalid transfer amount!" });
    }

    const findUserFlexible = async (rawId) => {
      const idStr = rawId.toString().trim();
      if (mongoose.Types.ObjectId.isValid(idStr)) {
        const byId = await User.findById(idStr);
        if (byId) return byId;
      }
      if (/^\d+$/.test(idStr)) {
        return await User.findOne({ $or: [{ uniqueId: idStr }, { uniqueId: Number(idStr) }] });
      }
      return await User.findOne({ uniqueId: idStr });
    };

    const [senderDoc, receiverDoc] = await Promise.all([
      findUserFlexible(senderIdRaw),
      findUserFlexible(receiverIdRaw),
    ]);

    if (!senderDoc) {
      return res.status(200).json({ status: false, message: "Sender account not found!" });
    }
    if (!receiverDoc) {
      return res.status(200).json({ status: false, message: "Recipient account not found!" });
    }

    if (senderDoc._id.toString() === receiverDoc._id.toString()) {
      return res.status(200).json({ status: false, message: "You cannot transfer currency to yourself!" });
    }

    const isDiamond = currency.toLowerCase().includes("diamond");
    const field = isDiamond ? "diamond" : "coin";

    // 5% Platform Deduction (Recipient gets 95%)
    const deduction = Math.round(numAmount * 0.05);
    const receivedAmount = numAmount - deduction;

    // Atomic sender debit with balance guard ($gte)
    const sender = await User.findOneAndUpdate(
      { _id: senderDoc._id, [field]: { $gte: numAmount } },
      { $inc: { [field]: -numAmount } },
      { new: true }
    );
    if (!sender) {
      return res.status(200).json({
        status: false,
        message: `Insufficient ${isDiamond ? "Diamonds" : "Coins"}! You have ${senderDoc[field] || 0}.`,
      });
    }

    const receiver = await User.findByIdAndUpdate(
      receiverDoc._id,
      { $inc: { [field]: receivedAmount } },
      { new: true }
    );

    // Save Transaction Histories
    const History = require("../history/history.model");
    const senderHistory = new History({
      userId: sender._id,
      receiverId: receiver._id,
      coin: isDiamond ? 0 : numAmount,
      diamond: isDiamond ? numAmount : 0,
      isIncome: false,
      type: 7, // Direct currency transfer
      date: new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" }),
    });

    const receiverHistory = new History({
      userId: sender._id,
      receiverId: receiver._id,
      coin: isDiamond ? 0 : receivedAmount,
      diamond: isDiamond ? receivedAmount : 0,
      isIncome: true,
      type: 7, // Direct currency transfer
      date: new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" }),
    });

    await Promise.all([
      senderHistory.save(),
      receiverHistory.save(),
    ]);

    const label = isDiamond ? "Diamonds" : "Coins";
    const notifTitle = `💰 Received ${receivedAmount} ${label}!`;
    const notifMsg = `${sender.name || "A user"} sent you ${receivedAmount} ${label} directly!`;

    try {
      await Notification.create({
        receiverId: receiver._id,
        userId: sender._id,
        type: 4,
        title: notifTitle,
        message: notifMsg,
        image: sender.profileImage || "",
      });
    } catch (_) {}

    if (receiver.fcm_token) {
      notificationUtil.sendFCMNotification(receiver.fcm_token, notifTitle, notifMsg).catch(() => {});
    }

    // Emit live socket update & notification if recipient is connected
    if (global.io) {
      global.io.in(receiver._id.toString()).emit("balanceUpdate", {
        diamond: receiver.diamond,
        coin: receiver.coin,
      });
      global.io.in(receiver._id.toString()).emit("balanceUpdated", {
        diamond: receiver.diamond,
        coin: receiver.coin,
      });
      global.io.in(sender._id.toString()).emit("balanceUpdate", {
        diamond: sender.diamond,
        coin: sender.coin,
      });
      global.io.in(sender._id.toString()).emit("balanceUpdated", {
        diamond: sender.diamond,
        coin: sender.coin,
      });
      global.io.in(receiver._id.toString()).emit("currencyReceived", {
        senderName: sender.name || "A user",
        senderImage: sender.profileImage || "",
        type: label,
        amount: receivedAmount,
        originalAmount: numAmount,
        message: notifMsg,
      });
    }

    return res.status(200).json({
      status: true,
      message: `Successfully sent ${numAmount} ${isDiamond ? "Diamonds" : "Coins"}! Recipient received ${receivedAmount} after 5% platform fee (${deduction}).`,
      fee: deduction,
      deduction,
      sentAmount: numAmount,
      receivedAmount,
      netReceived: receivedAmount,
      currency: isDiamond ? "diamond" : "coin",
      type: isDiamond ? "diamond" : "coin",
      senderBalance: {
        coin: sender.coin,
        diamond: sender.diamond,
      },
      senderDiamond: sender.diamond,
      senderCoin: sender.coin,
      receiverDiamond: receiver.diamond,
      receiverCoin: receiver.coin,
    });
  } catch (error) {
    console.error("directTransfer error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};

const DRESSUP_REWARDS_META = {
  casual_tank: {
    unlockMethod: "free",
    unlockLabel: "Starter Outfit • Free",
    unlockLevel: 1,
    unlockFollowers: 0,
  },
  summer_beach: {
    unlockMethod: "event",
    unlockLabel: "Welcome Event Reward • Claim Free",
    unlockLevel: 1,
    unlockFollowers: 0,
  },
  cyber_neon: {
    unlockMethod: "level",
    unlockLabel: "Reach Lv.2 to Claim Free (or Coins)",
    unlockLevel: 2,
    unlockFollowers: 0,
  },
  royal_tuxedo: {
    unlockMethod: "followers",
    unlockLabel: "Get 3+ Followers to Claim Free (or Coins)",
    unlockLevel: 1,
    unlockFollowers: 3,
  },
  warrior_gold: {
    unlockMethod: "activity",
    unlockLabel: "Host / Join Live Event • Claim Free (or Coins)",
    unlockLevel: 3,
    unlockFollowers: 0,
  },
  angel_white: {
    unlockMethod: "level",
    unlockLabel: "Reach Lv.5 or VIP to Claim Free (or Coins)",
    unlockLevel: 5,
    unlockFollowers: 0,
  },
};

function enrichDressupWithUnlock(item, stats = {}) {
  const reward = DRESSUP_REWARDS_META[item.id] || {
    unlockMethod: Number(item.price) > 0 ? "coin" : "free",
    unlockLabel: Number(item.price) > 0 ? `${item.price} Coins` : "Free",
    unlockLevel: 1,
    unlockFollowers: 0,
  };
  const unlockMethod = item.unlockMethod || reward.unlockMethod;
  const unlockLevel = Number(item.unlockLevel ?? reward.unlockLevel ?? 1);
  const unlockFollowers = Number(item.unlockFollowers ?? reward.unlockFollowers ?? 0);
  const userLevel = Number(stats.level || 1);
  const userFollowers = Number(stats.followers || 0);
  const userVip = Number(stats.vipLevel || 0);
  const userViews = Number(stats.totalViews || 0);

  let isClaimEligible = false;
  if (unlockMethod === "free" || unlockMethod === "event") {
    isClaimEligible = true;
  } else if (unlockMethod === "level") {
    isClaimEligible = userLevel >= unlockLevel || (item.id === "angel_white" && userVip >= 1);
  } else if (unlockMethod === "followers") {
    isClaimEligible = userFollowers >= unlockFollowers;
  } else if (unlockMethod === "activity") {
    isClaimEligible = userViews >= 1 || userFollowers >= 1 || userLevel >= unlockLevel;
  }

  return {
    ...item,
    unlockMethod,
    unlockLabel: item.unlockLabel || reward.unlockLabel,
    unlockLevel,
    unlockFollowers,
    isClaimEligible,
  };
}

const DRESSUP_CATALOG = [
  {
    id: "casual_tank",
    name: "Sporty Tank & Shorts",
    description: "Classic sporty athletic avatar look",
    price: 0,
    currency: "coin",
    imageUrl: "https://api.chatallucan.com/storage/app-assets/dressups/casual_tank.jpg",
    vipRequirement: 0,
  },
  {
    id: "cyber_neon",
    name: "Cyber Neon Streetwear",
    description: "Futuristic glowing cyberpunk attire",
    price: 500,
    currency: "coin",
    imageUrl: "https://api.chatallucan.com/storage/app-assets/dressups/cyber_neon.jpg",
    vipRequirement: 0,
  },
  {
    id: "royal_tuxedo",
    name: "Royal Golden Tuxedo",
    description: "Ultra luxury gold-embroidered velvet tuxedo",
    price: 1200,
    currency: "coin",
    imageUrl: "https://api.chatallucan.com/storage/app-assets/dressups/royal_tuxedo.jpg",
    vipRequirement: 0,
  },
  {
    id: "summer_beach",
    name: "Summer Sunset Breeze",
    description: "Trendy tropical summer resort outfit",
    price: 0,
    currency: "coin",
    imageUrl: "https://api.chatallucan.com/storage/app-assets/dressups/summer_beach.jpg",
    vipRequirement: 0,
  },
  {
    id: "warrior_gold",
    name: "Golden Gladiator Armor",
    description: "Divine armor with radiant golden trim",
    price: 2500,
    currency: "coin",
    imageUrl: "https://api.chatallucan.com/storage/app-assets/dressups/warrior_gold.jpg",
    vipRequirement: 0,
  },
  {
    id: "angel_white",
    name: "Celestial Angel Wings",
    description: "Ethereal white angel wings and celestial attire",
    price: 5000,
    currency: "coin",
    imageUrl: "https://api.chatallucan.com/storage/app-assets/dressups/angel_white.jpg",
    vipRequirement: 1,
  },
];

async function loadDressupCatalog(userStats = {}) {
  try {
    await ensureSeeded();
    const docs = await AppAsset.find({ category: "dressup", isActive: true }).sort({ sortOrder: 1, createdAt: 1 });
    if (docs.length > 0) {
      return docs.map((d) =>
        enrichDressupWithUnlock(
          {
            id: d.key,
            name: d.name,
            description: d.description || "",
            price: d.meta && d.meta.isFree === true ? 0 : (Number(d.meta && d.meta.price) || 0),
            isFree: d.meta && d.meta.isFree === true,
            currency: (d.meta && d.meta.currency) || "coin",
            imageUrl: resolveAssetUrl(d),
            femaleImageUrl: d.meta && d.meta.femaleFilePath ? resolveAssetUrl(d.meta.femaleFilePath) : "",
            vipRequirement: Number(d.meta && d.meta.vipRequirement) || 0,
            minLevel: Number((d.meta && (d.meta.minLevel ?? d.meta.unlockLevel)) || 1),
            glowColors: (d.meta && d.meta.glowColors) || ["0xFF7C4DFF", "0xFF536DFE"],
            unlockMethod: (d.meta && (d.meta.unlockType || d.meta.unlockMethod)) || (d.meta && d.meta.isFree === true ? "free" : undefined),
            unlockLabel: (d.meta && (d.meta.unlockHint || d.meta.unlockLabel)),
            unlockLevel: Number((d.meta && (d.meta.minLevel ?? d.meta.unlockLevel)) || 1),
            unlockFollowers: d.meta && d.meta.unlockFollowers,
          },
          userStats
        )
      );
    }
  } catch (e) {
    console.warn("loadDressupCatalog fallback:", e.message);
  }
  return DRESSUP_CATALOG.map((d) => enrichDressupWithUnlock(d, userStats));
}

exports.getDressups = async (req, res) => {
  try {
    const { userId } = req.query;
    let unlocked = ["casual_tank"];
    let current = "casual_tank";
    let userStats = { level: 1, followers: 0, vipLevel: 0, totalViews: 0, coin: 0 };
    if (userId) {
      const user = await User.findById(userId);
      if (user) {
        unlocked = user.dressups && user.dressups.length > 0 ? user.dressups : ["casual_tank"];
        current = user.currentDressup || "casual_tank";
        const realFollowers = await Follow.countDocuments({ to: user._id });
        userStats = {
          level: user.level || 1,
          followers: Math.max(Number(user.followers || 0), realFollowers),
          vipLevel: user.vipLevel || (user.isVip ? 1 : 0),
          totalViews: user.totalViews || 0,
          coin: user.coin || 0,
        };
      }
    }
    const catalog = await loadDressupCatalog(userStats);
    return res.status(200).json({
      status: true,
      catalog,
      unlockedDressups: unlocked,
      currentDressup: current,
      userStats,
    });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message });
  }
};

exports.claimDressup = async (req, res) => {
  try {
    const { userId, dressupId } = req.body;
    const user = await User.findById(userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    const realFollowers = await Follow.countDocuments({ to: user._id });
    const userStats = {
      level: user.level || 1,
      followers: Math.max(Number(user.followers || 0), realFollowers),
      vipLevel: user.vipLevel || (user.isVip ? 1 : 0),
      totalViews: user.totalViews || 0,
    };

    const catalog = await loadDressupCatalog(userStats);
    const item = catalog.find((d) => d.id === dressupId);
    if (!item) return res.status(200).json({ status: false, message: "Invalid dressup item" });

    if (!user.dressups) user.dressups = ["casual_tank"];
    if (!user.dressups.includes(dressupId)) {
      if (!item.isClaimEligible) {
        return res.status(200).json({
          status: false,
          message: `Requirement not met yet: ${item.unlockLabel}`,
        });
      }
      user.dressups.push(dressupId);
    }

    user.currentDressup = dressupId;
    await user.save();

    return res.status(200).json({
      status: true,
      message: `Unlocked & equipped ${item.name} from Event/Activity Rewards!`,
      user,
      currentDressup: user.currentDressup,
      unlockedDressups: user.dressups,
    });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message });
  }
};

exports.buyDressup = async (req, res) => {
  try {
    const { userId, dressupId } = req.body;
    if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
      return res.status(400).json({ status: false, message: "Valid userId is required" });
    }
    if (req.user && String(req.user._id) !== String(userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot purchase dressup for another user." });
    }
    const user = await User.findById(userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    const catalog = await loadDressupCatalog();
    const item = catalog.find((d) => d.id === dressupId);
    if (!item) return res.status(200).json({ status: false, message: "Invalid dressup item" });

    if (!user.dressups) user.dressups = ["casual_tank"];
    if (user.dressups.includes(dressupId)) {
      const updated = await User.findByIdAndUpdate(
        user._id,
        { $set: { currentDressup: dressupId } },
        { new: true }
      );
      return res.status(200).json({ status: true, message: "Dressup equipped!", currentDressup: dressupId, user: updated });
    }

    const isPrivileged = Boolean(user.isAppAdmin || user.isAdmin);
    if (!isPrivileged && item.minLevel > 1 && Number(user.level || 1) < item.minLevel) {
      return res.status(200).json({ status: false, message: `Reach User Level ${item.minLevel} to unlock ${item.name}` });
    }
    if (!isPrivileged && item.vipRequirement > 0 && Number(user.vipLevel || 0) < item.vipRequirement) {
      return res.status(200).json({ status: false, message: `Requires VIP Level ${item.vipRequirement} to unlock ${item.name}` });
    }

    let updatedUser;
    if (item.price > 0 && !item.isFree && !isPrivileged) {
      const field = item.currency === "coin" ? "coin" : "diamond";
      const incQuery = { [field]: -item.price };
      if (field === "coin") {
        incQuery.spentCoin = item.price;
      }
      updatedUser = await User.findOneAndUpdate(
        { _id: user._id, [field]: { $gte: item.price }, dressups: { $ne: dressupId } },
        {
          $inc: incQuery,
          $addToSet: { dressups: dressupId },
          $set: { currentDressup: dressupId },
        },
        { new: true }
      );
      if (!updatedUser) {
        const fresh = await User.findById(user._id);
        if (fresh && Array.isArray(fresh.dressups) && fresh.dressups.includes(dressupId)) {
          return res.status(200).json({ status: true, message: "Dressup equipped!", currentDressup: dressupId, user: fresh });
        }
        return res.status(200).json({
          status: false,
          message: field === "coin" ? "Insufficient coins" : "Insufficient diamonds",
        });
      }
    } else {
      updatedUser = await User.findByIdAndUpdate(
        user._id,
        {
          $addToSet: { dressups: dressupId },
          $set: { currentDressup: dressupId },
        },
        { new: true }
      );
    }

    return res.status(200).json({
      status: true,
      message: `Successfully purchased and equipped ${item.name}!`,
      user: updatedUser,
      currentDressup: updatedUser.currentDressup,
      unlockedDressups: updatedUser.dressups,
    });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message });
  }
};

exports.equipDressup = async (req, res) => {
  try {
    const { userId, dressupId } = req.body;
    const user = await User.findById(userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    if (!user.dressups) user.dressups = ["casual_tank"];
    if (!user.dressups.includes(dressupId) && dressupId !== "casual_tank") {
      return res.status(200).json({ status: false, message: "You do not own this dressup outfit yet!" });
    }

    user.currentDressup = dressupId;
    await user.save();

    return res.status(200).json({
      status: true,
      message: "Avatar dressup equipped successfully!",
      currentDressup: user.currentDressup,
    });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message });
  }
};

exports.equipOfficialBadge = async (req, res) => {
  try {
    const { userId, badgeType, badgeTitle } = req.body;
    const user = await User.findById(userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    if (!user.isOfficial && !user.isAdmin && !user.isAppAdmin && !user.isAgent) {
      return res.status(200).json({ status: false, message: "Only official members can equip official badges." });
    }

    if (badgeType) user.officialBadgeType = badgeType;
    if (badgeTitle) user.officialBadgeTitle = badgeTitle;
    await user.save();

    return res.status(200).json({
      status: true,
      message: `Official badge updated to ${user.officialBadgeTitle}!`,
      officialBadgeType: user.officialBadgeType,
      officialBadgeTitle: user.officialBadgeTitle,
    });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message });
  }
};

exports.equipVipItem = async (req, res) => {
  try {
    const { userId, itemType, itemId, vipLevel } = req.body;
    const user = await User.findById(userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    const requiredLevel = Number(vipLevel) || 1;
    if ((user.vipLevel || 0) < requiredLevel && !user.isAppAdmin && !user.isAdmin) {
      return res.status(200).json({
        status: false,
        message: `This item requires VIP Level ${requiredLevel}. Recharge diamonds to unlock!`,
      });
    }

    if (itemType === "frame" || itemType === "avatar_frame") {
      user.currentFrame = itemId;
      user.currentPendant = itemId;
      if (!user.purchasedFrames) user.purchasedFrames = [];
      if (!user.purchasedFrames.includes(itemId)) user.purchasedFrames.push(itemId);
    } else if (itemType === "entrance" || itemType === "animation") {
      user.equippedEntryAnimation = itemId;
      if (!user.purchasedAnimations) user.purchasedAnimations = [];
      if (!user.purchasedAnimations.includes(itemId)) user.purchasedAnimations.push(itemId);
    } else if (itemType === "bubble" || itemType === "chat_bubble") {
      user.chatBubble = itemId;
      if (!user.purchasedChatBubbles) user.purchasedChatBubbles = [];
      if (!user.purchasedChatBubbles.includes(itemId)) user.purchasedChatBubbles.push(itemId);
    } else if (itemType === "couple_card" || itemType === "card") {
      user.coupleCard = itemId;
    }

    await user.save();

    if (global.io) {
      global.io.to(user._id.toString()).emit("vipUpdated", {
        isVip: user.isVip,
        vipLevel: user.vipLevel,
        vipExp: user.vipExp,
        vipExpiry: user.vipExpiry,
        currentFrame: user.currentFrame,
        currentPendant: user.currentPendant,
        equippedEntryAnimation: user.equippedEntryAnimation,
        chatBubble: user.chatBubble,
        coupleCard: user.coupleCard,
      });
      global.io.emit("userVipChanged", {
        userId: user._id.toString(),
        isVip: user.isVip,
        vipLevel: user.vipLevel,
        currentFrame: user.currentFrame,
        chatBubble: user.chatBubble,
      });
    }

    return res.status(200).json({
      status: true,
      message: `${(itemType || "VIP Item").replace("_", " ").toUpperCase()} equipped successfully!`,
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message });
  }
};

// Direct Gift from Leaderboards / Profile (supports 4 currencies, 10..3000 range, Intimacy +1 per 10D)
exports.sendDirectGift = async (req, res) => {
  try {
    const { senderId, receiverId, giftName, giftImage, diamondCost, count, currencyType } = req.body;
    if (!senderId || !receiverId || !diamondCost) {
      return res.status(200).json({ status: false, message: "Missing gift parameters!" });
    }
    if (!mongoose.Types.ObjectId.isValid(senderId) || !mongoose.Types.ObjectId.isValid(receiverId)) {
      return res.status(400).json({ status: false, message: "Invalid senderId or receiverId!" });
    }
    if (req.user && String(req.user._id) !== String(senderId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot send gift from another user." });
    }
    const rawCost = Number(diamondCost);
    if (!Number.isFinite(rawCost) || rawCost <= 0) {
      return res.status(400).json({ status: false, message: "Gift cost must be positive!" });
    }

    const {
      clampGiftDiamondPrice,
      computeGiftCost,
      awardGiftIntimacy,
    } = require("../gift/giftEconomy.helper");

    const multiplier = Math.max(1, parseInt(count || 1, 10) || 1);
    const unitCost = clampGiftDiamondPrice(diamondCost, false);
    if (senderId.toString() === receiverId.toString()) {
      return res.status(400).json({ status: false, message: "Self-gifting is not allowed." });
    }
    const sender = await User.findById(senderId);
    const receiver = await User.findById(receiverId);

    if (!sender) {
      return res.status(200).json({ status: false, message: "Sender not found!" });
    }
    if (!receiver) {
      return res.status(200).json({ status: false, message: "Recipient not found!" });
    }

    const requestedCurrency = currencyType || ((sender.diamond || 0) >= unitCost * multiplier ? "diamond" : "coin");
    const costInfo = computeGiftCost(unitCost, multiplier, requestedCurrency, false);
    const vipLv = effectiveVipLevel(sender);
    if ((costInfo.currencyType === "vipCoin" || costInfo.currencyType === "vipStar") && vipLv <= 0) {
      return res.status(403).json({
        status: false,
        message: "Only VIP users can gift using VIP Coins or VIP Stars!",
      });
    }

    const balanceFieldMap = {
      vipStar: "starBalance",
      vipCoin: "vipCoinBalance",
      coin: "coin",
      diamond: "diamond",
    };
    const balanceField = balanceFieldMap[costInfo.currencyType] || "diamond";
    const updatedSender = await User.findOneAndUpdate(
      { _id: sender._id, [balanceField]: { $gte: costInfo.unitsNeeded } },
      {
        $inc: {
          [balanceField]: -costInfo.unitsNeeded,
          spentCoin: costInfo.diamondEquivalent,
          vipExp: multiplier / 10.0,
        },
      },
      { new: true }
    );
    if (!updatedSender) {
      return res.status(200).json({
        status: false,
        message: `Insufficient ${costInfo.currencyType} (need ${costInfo.unitsNeeded})`,
      });
    }

    const totalCost = costInfo.diamondEquivalent;
    const isDiamond = costInfo.currencyType !== "coin";

    const updatedReceiver = await User.findByIdAndUpdate(
      receiver._id,
      {
        $inc: {
          receivedGiftCount: multiplier,
          [isDiamond ? "receivedGiftDiamonds" : "receivedGiftCoins"]: totalCost,
          totalGiftEarnings: totalCost,
          exp: totalCost,
        },
      },
      { new: true }
    );

    const { calculateLevel, calculateVipLevel } = require("../../util/levelConfig");
    const newSenderLevel = calculateLevel(updatedSender.spentCoin);
    const newVipLevel = calculateVipLevel(updatedSender.vipExp);
    const senderLevelUpdate = {};
    if (newSenderLevel > (updatedSender.level || 1)) senderLevelUpdate.level = newSenderLevel;
    if (newVipLevel > (updatedSender.vipLevel || 0)) senderLevelUpdate.vipLevel = newVipLevel;
    if (Object.keys(senderLevelUpdate).length > 0) {
      await User.updateOne({ _id: updatedSender._id }, { $set: senderLevelUpdate });
    }

    if (updatedReceiver) {
      const newReceiverLevel = calculateLevel(updatedReceiver.exp);
      if (newReceiverLevel > (updatedReceiver.level || 1)) {
        await User.updateOne({ _id: updatedReceiver._id }, { $set: { level: newReceiverLevel } });
      }
    }

    const intimacyGain = await awardGiftIntimacy(updatedSender._id, receiver._id, totalCost);

    try {
      const History = require("../history/history.model");
      const isVipCurrency = costInfo.currencyType === "vipCoin" || costInfo.currencyType === "vipStar";
      await History.create({
        userId: updatedSender._id,
        receiverId: receiver._id,
        coin: costInfo.currencyType === "coin" ? costInfo.unitsNeeded : 0,
        diamond: costInfo.currencyType === "diamond" ? costInfo.unitsNeeded : (isVipCurrency ? costInfo.diamondEquivalent : 0),
        paymentGateway: isVipCurrency
          ? `${costInfo.currencyType}:${costInfo.unitsNeeded}`
          : costInfo.currencyType,
        isIncome: false,
        type: 0,
        date: new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" }),
      });
    } catch (histErr) {
      console.log("sendDirectGift history error:", histErr.message);
    }

    return res.status(200).json({
      status: true,
      message: `Sent ${giftName || "Gift"} x${multiplier} to ${receiver.name || "user"}!`,
      senderDiamond: updatedSender.diamond || 0,
      senderCoin: updatedSender.coin || 0,
      senderVipCoin: updatedSender.vipCoinBalance || 0,
      senderVipStar: updatedSender.starBalance || 0,
      usedCurrency: costInfo.currencyType,
      unitsCharged: costInfo.unitsNeeded,
      diamondEquivalent: totalCost,
      intimacyGain,
    });
  } catch (error) {
    console.error("sendDirectGift error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};

// [App] VIP 16 Delete & Recover ID (Up to 3 times)
exports.deleteOrRecoverId = async (req, res) => {
  try {
    const userId = (req.body.userId || req.query.userId || (req.user ? req.user._id : "")).toString().trim();
    const action = (req.body.action || req.query.action || "delete").toString().trim().toLowerCase();
    if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
      return res.status(200).json({ status: false, message: "Valid userId is required." });
    }
    if (req.user && String(req.user._id) !== String(userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot delete or recover another user's ID." });
    }

    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User not found!" });
    }

    const vipLv = effectiveVipLevel(user);
    if (vipLv < 16) {
      return res.status(200).json({
        status: false,
        message: "ID Delete & Recovery is an exclusive VIP 16 perk (up to 3 times)!",
      });
    }

    const used = Number(user.idDeleteRecoverCount || 0);
    if (action === "recover") {
      if (!user.isDeleted) {
        return res.status(200).json({ status: false, message: "This ID is already active!", remainingRecoveries: Math.max(0, 3 - used) });
      }
      if (used >= 3) {
        return res.status(200).json({ status: false, message: "VIP 16 ID Delete & Recovery limit (3/3) reached!" });
      }
      user.isDeleted = false;
      user.deletedAt = null;
      user.idDeleteRecoverCount = used + 1;
      await user.save();
      return res.status(200).json({
        status: true,
        message: `ID recovered successfully! (${3 - user.idDeleteRecoverCount} recoveries remaining)`,
        remainingRecoveries: Math.max(0, 3 - user.idDeleteRecoverCount),
        user,
      });
    }

    if (used >= 3) {
      return res.status(200).json({ status: false, message: "VIP 16 ID Delete & Recovery limit (3/3) already used!" });
    }

    user.isDeleted = true;
    user.deletedAt = new Date();
    user.isOnline = false;
    user.isLive = false;
    await user.save();

    return res.status(200).json({
      status: true,
      message: "ID soft-deleted. You can recover it anytime (up to 3 times total as VIP 16)!",
      remainingRecoveries: Math.max(0, 3 - used),
    });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};




