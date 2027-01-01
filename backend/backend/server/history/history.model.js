const mongoose = require("mongoose");

const historySchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: "User", default: null },
    adminId: { type: mongoose.Schema.Types.ObjectId, ref: "Admin", default: null },
    receiverId: { type: mongoose.Schema.Types.ObjectId, ref: "User", default: null },
    giftId: { type: mongoose.Schema.Types.ObjectId, ref: "Gift", default: null },
    coinPlanId: { type: mongoose.Schema.Types.ObjectId, ref: "CoinPlan" },

    paymentGateway: String,
    transactionId: { type: String, default: undefined },
    date: String,

    isIncome: { type: Boolean, default: true },
    coin: { type: Number, default: 0 },
    diamond: { type: Number, default: 0 },
    dollar: { type: Number, default: 0 },
    type: { type: Number, enum: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15] },
    //0:gift, 1:call, 2:purchase [coin purchase], 3:admin 4:withdraw, 5:exchange, 6:Family Creation, 7:Direct currency transfer, 12:coin transfer, 13:diamond transfer

    //this fields for videoCall
    callUniqueId: { type: String, default: null }, //callRoomId
    callConnect: { type: Boolean, default: false },
    callStartTime: { type: String, default: null },
    callEndTime: { type: String, default: null },
    duration: { type: Number, default: 0 },
    videoCallType: String,
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

historySchema.index({ userId: 1 });
historySchema.index({ receiverId: 1 });
historySchema.index({ giftId: 1 });
historySchema.index({ coinPlanId: 1 });
historySchema.index({ transactionId: 1 }, { unique: true, sparse: true });

module.exports = mongoose.model("History", historySchema);
