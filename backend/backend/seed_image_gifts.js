const mongoose = require("mongoose");
const config = require("./config");
const Gift = require("./server/gift/gift.model");

async function seed() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING, {
      useNewUrlParser: true,
      useUnifiedTopology: true,
    });
    console.log("Connected to MongoDB for seeding image gifts...");

    const imageGifts = [
      {
        coin: 10,
        isEmoji: false,
        type: 0,
        platFormType: 2,
        image: "Images/coin.png"
      },
      {
        coin: 50,
        isEmoji: false,
        type: 0,
        platFormType: 2,
        image: "Images/coin2.png"
      },
      {
        coin: 100,
        isEmoji: false,
        type: 0,
        platFormType: 2,
        image: "Images/rocket.png"
      },
      {
        coin: 500,
        isEmoji: false,
        type: 0,
        platFormType: 2,
        image: "Images/diamond.png"
      },
      {
        coin: 1000,
        isEmoji: false,
        type: 0,
        platFormType: 2,
        image: "Images/atm-card.png"
      }
    ];

    for (const g of imageGifts) {
      const exists = await Gift.findOne({ coin: g.coin, isEmoji: false });
      if (!exists) {
        await Gift.create(g);
        console.log(`Seeded image gift for ${g.coin}`);
      } else {
        await Gift.updateOne({ _id: exists._id }, g);
        console.log(`Gift for ${g.coin} already exists, updated.`);
      }
    }

    console.log("Seeding completed successfully!");
    process.exit(0);
  } catch (error) {
    console.error("Seeding failed:", error);
    process.exit(1);
  }
}

seed();
