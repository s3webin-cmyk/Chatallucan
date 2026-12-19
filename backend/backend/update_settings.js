const mongoose = require('mongoose');
const config = require('./config');
const Setting = require('./server/setting/setting.model');

async function updateSettings() {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log('Connected to DB');

    let setting = await Setting.findOne();
    if (!setting) {
        console.log('No setting document found, creating one...');
        setting = new Setting();
    }

    // Update flags
    setting.isStory = true;
    setting.isQRCode = true;
    setting.isVerification = true;
    setting.isHashtags = true;
    setting.isVideoCall = true;
    setting.isLiveStreaming = true;
    setting.isMessageRequest = true;
    setting.isPKBattle = true;
    setting.isAICaption = true;
    setting.isWatermark = true;
    setting.isAdActive = true;
    setting.isContentFiltering = true;
    setting.isFake = true;

    await setting.save();
    console.log('Settings updated successfully');
    console.log(JSON.stringify(setting, null, 2));

    process.exit();
}

updateSettings();
