const mongoose = require('mongoose');

// Connect to MongoDB
mongoose.connect('mongodb://127.0.0.1:27017/tindo').then(async () => {
    try {
        const CoinPlan = mongoose.connection.collection('coinplans');
        const Admin = mongoose.connection.collection('admins');
        
        // Remove existing test if any
        await CoinPlan.deleteMany({ planType: 1 });
        await Admin.deleteMany({ role: 2, email: "seller@alivedream.in" });

        // Add Agent Packages
        await CoinPlan.insertMany([
            {
                coin: 10000,
                dollar: 100,
                tag: "Popular",
                isActive: true,
                planType: 1,
                currencySymbol: "$",
                platFormType: 0,
                createdAt: new Date(),
                updatedAt: new Date()
            },
            {
                coin: 50000,
                dollar: 450,
                tag: "Agent Exclusive",
                isActive: true,
                planType: 1,
                currencySymbol: "$",
                platFormType: 0,
                createdAt: new Date(),
                updatedAt: new Date()
            }
        ]);

        // Add a verified Agent
        await Admin.insertOne({
            name: "Verified Seller Pro",
            email: "seller@alivedream.in",
            password: "hashedpassword_placeholder",
            uniqueId: "SELLER01",
            role: 2,
            isActive: true, // Needs to be true for the query
            isBlock: false, // Needs to be false for the query
            availableStock: 500000,
            mobileNumber: "+1234567890",
            whatsappLink: "https://wa.me/1234567890",
            createdAt: new Date(),
            updatedAt: new Date()
        });
        
        console.log("Successfully inserted mock agent and packages under 'tindo' DB.");
    } catch (e) {
        console.error("Error:", e);
    } finally {
        process.exit(0);
    }
});
