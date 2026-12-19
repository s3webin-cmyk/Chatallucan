const MonthlyCard = require("./monthlyCard.model");
const User = require("../user/user.model");
const dayjs = require("dayjs");

// Admin: Create Card
exports.createCard = async (req, res) => {
  try {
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
    const user = await User.findById(req.user._id);
    const card = await MonthlyCard.findById(req.query.cardId);

    if (!user || !card) {
      return res.status(200).json({ status: false, message: "Invalid user or card" });
    }

    user.monthlyCardExpiry = dayjs().add(card.validity, 'day').toDate();
    user.monthlyCardPlan = card._id;
    // Initial coins for purchasing
    user.coin += card.dailyCoin;
    await user.save();

    return res.status(200).json({ status: true, message: "Card purchased successfully", data: user });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};
