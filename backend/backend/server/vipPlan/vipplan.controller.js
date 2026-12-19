const VIPPlan = require("./vipplan.model");

// Get all active VIP plans for the app
exports.getPlans = async (req, res) => {
  try {
    const plans = await VIPPlan.find({ isActive: true }).sort({ coin: 1 });

    return res.status(200).json({
      status: true,
      message: "Successfully retrieved VIP plans",
      plans,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// Admin API to create a plan
exports.createPlan = async (req, res) => {
  try {
    if (!req.body.name || !req.body.coin || !req.body.validity) {
      return res.status(200).json({ status: false, message: "Invalid details" });
    }

    const plan = new VIPPlan();
    plan.name = req.body.name;
    plan.coin = req.body.coin;
    plan.validity = req.body.validity;
    plan.description = req.body.description || "";
    
    await plan.save();

    return res.status(200).json({
      status: true,
      message: "VIP Plan created successfully",
      plan,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

exports.updatePlan = async (req, res) => {
  try {
    const { planId } = req.query;
    const plan = await VIPPlan.findById(planId);
    if (!plan) return res.status(200).json({ status: false, message: "Plan not found" });

    plan.name = req.body.name || plan.name;
    plan.coin = req.body.coin || plan.coin;
    plan.validity = req.body.validity || plan.validity;
    plan.description = req.body.description || plan.description;
    if (req.body.isActive !== undefined) {
      plan.isActive = req.body.isActive;
    }

    await plan.save();
    return res.status(200).json({ status: true, message: "VIP Plan updated successfully", plan });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

exports.deletePlan = async (req, res) => {
  try {
    const { planId } = req.query;
    await VIPPlan.findByIdAndDelete(planId);
    return res.status(200).json({ status: true, message: "VIP Plan deleted successfully" });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};
