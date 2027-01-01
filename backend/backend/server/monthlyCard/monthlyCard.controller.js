const MonthlyCard = require("./monthlyCard.model");
const User = require("../user/user.model");
const mongoose = require("mongoose");
const dayjs = require("dayjs");

// Admin: Create Card
exports.createCard = async (req, res) => {
  try {
    const price = Number(req.body.price);
    const validity = Number(req.body.validity || 30);
    if (!Number.isFinite(price) || price <= 0 || !Number.isFinite(validity) || validity <= 0) {
      return res.status(400).json({ status: false, message: "Valid positive price and validity are required." });
    }
    const card = new MonthlyCard(req.body);
    await card.save();
    return res.status(200).json({ status: true, message: "Card created", data: card });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};

// Admin & App: Get all Cards
exports.getCards = async (req, res) => {
  try {
    const cards = await MonthlyCard.find().sort({ price: 1 });
    return res.status(200).json({ status: true, message: "Success", data: cards });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};

// App: Purchase Card
exports.purchaseCard = async (req, res) => {
  try {
    if (!req.user || !req.user._id) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const cardId = req.query.cardId || (req.body && req.body.cardId);
    if (!cardId || !mongoose.Types.ObjectId.isValid(cardId)) {
      return res.status(400).json({ status: false, message: "Valid cardId is required" });
    }

    const card = await MonthlyCard.findById(cardId);
    if (!card) {
      return res.status(404).json({ status: false, message: "Invalid card" });
    }

    const cost = Number(card.price);
    if (!Number.isFinite(cost) || cost <= 0) {
      return res.status(400).json({ status: false, message: "Invalid monthly card price configuration" });
    }
    const dailyCoin = Math.max(0, Number(card.dailyCoin) || 0);
    const validityDays = Math.max(1, Math.floor(Number(card.validity) || 30));
    const expiryDate = dayjs().add(validityDays, "day").toDate();

    // Atomically charge card.price before granting card expiry & initial coins
    const updatedUser = await User.findOneAndUpdate(
      { _id: req.user._id, coin: { $gte: cost } },
      {
        $inc: { coin: dailyCoin - cost },
        $set: {
          monthlyCardExpiry: expiryDate,
          monthlyCardPlan: card._id,
        },
      },
      { new: true }
    );

    if (!updatedUser) {
      const exists = await User.findById(req.user._id).select("_id");
      if (!exists) {
        return res.status(404).json({ status: false, message: "Invalid user" });
      }
      return res.status(400).json({
        status: false,
        message: `Insufficient coins! This monthly card costs ${cost} coins.`,
      });
    }

    return res.status(200).json({ status: true, message: "Card purchased successfully", data: updatedUser });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};
