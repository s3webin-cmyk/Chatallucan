const mongoose = require('mongoose');

// Connect to MongoDB
mongoose.connect('mongodb://127.0.0.1:27017/tindo').then(async () => {
    try {
        const CoinPlan = mongoose.connection.collection('coinplans');
        const plans = await CoinPlan.find({}).toArray();
        console.log("All CoinPlans from DB:");
        plans.forEach(p => console.log(`Coin: ${p.coin}, PlanType: ${p.planType}, IsActive: ${p.isActive}`));
        
        const Agent = mongoose.connection.collection('agents');
        const agents = await Agent.find().toArray();
        console.log("All Agents:", agents.length);
        agents.forEach(a => console.log(`Agent: ${a.name}, status: ${a.status}`));
    } catch (e) {
        console.error("Error:", e);
    } finally {
        process.exit(0);
    }
});
