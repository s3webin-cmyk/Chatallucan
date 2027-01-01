const Setting = require("./setting.model");

const SECRET_SETTING_FIELDS = [
  "stripeSecretKey",
  "razorSecretKey",
  "agoraCertificate",
  "googlePlayKey",
  "privateKey",
];

function stripSettingSecrets(rawSetting) {
  if (!rawSetting) return rawSetting;
  const sanitized =
    typeof rawSetting.toObject === "function"
      ? rawSetting.toObject()
      : { ...rawSetting };
  for (const key of SECRET_SETTING_FIELDS) {
    delete sanitized[key];
  }
  return sanitized;
}

//create setting
exports.store = async (req, res) => {
  try {
    const setting = new Setting();
    await setting.save();

    return res.status(200).json({
      status: true,
      message: "Success",
      setting,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

//get setting data
exports.index = async (req, res) => {
  try {
    const setting = global.settingJSON ? global.settingJSON : null;
    if (!setting) return res.status(200).json({ status: false, message: "No data found!" });

    return res.status(200).json({
      status: true,
      message: "Success!!",
      setting: stripSettingSecrets(setting),
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

//update the setting data
exports.update = async (req, res) => {
  try {
    const setting = await Setting.findOne({});
    if (!setting) return res.status(200).json({ status: false, message: "Setting data does not Exist!" });

    setting.agoraKey = req.body.agoraKey ? req.body.agoraKey : setting.agoraKey;
    setting.agoraCertificate = req.body.agoraCertificate ? req.body.agoraCertificate : setting.agoraCertificate;

    setting.privacyPolicyLink = req.body.privacyPolicyLink ? req.body.privacyPolicyLink : setting.privacyPolicyLink;
    setting.privacyPolicyText = req.body.privacyPolicyText ? req.body.privacyPolicyText : setting.privacyPolicyText;
    setting.termAndCondition = req.body.termAndCondition ? req.body.termAndCondition : setting.termAndCondition;
    setting.googlePlayEmail = req.body.googlePlayEmail ? req.body.googlePlayEmail : setting.googlePlayEmail;
    setting.googlePlayKey = req.body.googlePlayKey ? req.body.googlePlayKey : setting.googlePlayKey;
    setting.stripePublishableKey = req.body.stripePublishableKey ? req.body.stripePublishableKey : setting.stripePublishableKey;
    setting.stripeSecretKey = req.body.stripeSecretKey ? req.body.stripeSecretKey : setting.stripeSecretKey;
    setting.videoCallCharge = req.body.videoCallCharge ? req.body.videoCallCharge : setting.videoCallCharge;
    setting.diamond = req.body.diamond ? req.body.diamond : setting.diamond;
    setting.withdrawLimit = req.body.withdrawLimit ? req.body.withdrawLimit : setting.withdrawLimit;
    setting.razorPayId = req.body.razorPayId ? req.body.razorPayId : setting.razorPayId;
    setting.razorSecretKey = req.body.razorSecretKey ? req.body.razorSecretKey : setting.razorSecretKey;

    setting.welcomeMessage = req.body.welcomeMessage ? req.body.welcomeMessage : setting.welcomeMessage;
    setting.redirectAppUrl = req.body.redirectAppUrl;
    setting.redirectMessage = req.body.redirectMessage;
    setting.contactSupport = req.body.contactSupport ? req.body.contactSupport : setting.contactSupport;
    setting.howToWithdraw = req.body.howToWithdraw ? req.body.howToWithdraw : setting.howToWithdraw;
    setting.privateKey = req.body.privateKey
      ? (typeof req.body.privateKey === "string" ? JSON.parse(req.body.privateKey.trim()) : req.body.privateKey)
      : setting.privateKey;
    setting.adminCommission = req.body.adminCommission ? req.body.adminCommission : setting.adminCommission;
    setting.pkGiftUnlockPoints = req.body.pkGiftUnlockPoints ? req.body.pkGiftUnlockPoints : setting.pkGiftUnlockPoints;

    await setting.save();

    updateSettingFile(setting);

    return res.status(200).json({
      status: true,
      message: "Success!!",
      setting: stripSettingSecrets(setting),
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

//handle setting switch
exports.handleSwitch = async (req, res) => {
  try {
    const setting = await Setting.findOne().sort({ createdAt: -1 });
    if (!setting) {
      return res.status(200).json({ status: false, message: "Setting data does not Exist!" });
    }

    const type = req.query.type ? req.query.type.trim() : "";
    console.log("HandleSwitch Type Received:", type);

    if (type === "app") {
      setting.isAppActive = !setting.isAppActive;
    } else if (type === "story") {
      setting.isStory = !setting.isStory;
    } else if (type === "qrCode") {
      setting.isQRCode = !setting.isQRCode;
    } else if (type === "verification") {
      setting.isVerification = !setting.isVerification;
    } else if (type === "hashtags") {
      setting.isHashtags = !setting.isHashtags;
    } else if (type === "videoCall") {
      setting.isVideoCall = !setting.isVideoCall;
    } else if (type === "liveStreaming") {
      setting.isLiveStreaming = !setting.isLiveStreaming;
    } else if (type === "messageRequest") {
      setting.isMessageRequest = !setting.isMessageRequest;
    } else if (type === "pkBattle") {
      setting.isPKBattle = !setting.isPKBattle;
    } else if (type === "aiCaption") {
      setting.isAICaption = !setting.isAICaption;
    } else if (type === "watermark") {
      setting.isWatermark = !setting.isWatermark;
    } else if (type === "adActive") {
      setting.isAdActive = !setting.isAdActive;
    } else if (type === "contentFiltering") {
      setting.isContentFiltering = !setting.isContentFiltering;
    } else if (type === "multiLive") {
      setting.isMultiLive = !setting.isMultiLive;
    } else if (type === "audioBoard") {
      setting.isAudioBoard = !setting.isAudioBoard;
    } else if (type === "fake") {
      setting.isFake = !setting.isFake;
    } else {
      console.log("HandleSwitch Failed Match for:", type);
      return res.status(200).json({ status: false, message: "type must be passed valid." });
    }

    await setting.save();

    updateSettingFile(setting);

    return res.status(200).json({
      status: true,
      message: "Success!!",
      setting: stripSettingSecrets(setting),
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
