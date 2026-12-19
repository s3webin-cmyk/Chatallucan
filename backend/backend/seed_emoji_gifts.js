const mongoose = require("mongoose");
const config = require("./config");
const Gift = require("./server/gift/gift.model");

async function seed() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING, {
      useNewUrlParser: true,
      useUnifiedTopology: true,
    });
    console.log("Connected to MongoDB for seeding...");

    const emojiGifts = [
      {
        emojiCharacter: "🌹",
        coin: 10,
        isEmoji: true,
        type: 0,
        platFormType: 2,
        image: ""
      },
      {
        emojiCharacter: "🌅",
        coin: 15,
        isEmoji: true,
        type: 0,
        platFormType: 2,
        image: ""
      },
      {
        emojiCharacter: "☕",
        coin: 99,
        isEmoji: true,
        type: 0,
        platFormType: 2,
        image: ""
      },
      {
        emojiCharacter: "🍦",
        coin: 199,
        isEmoji: true,
        type: 0,
        platFormType: 2,
        image: ""
      },
      {
        emojiCharacter: "😎",
        coin: 299,
        isEmoji: true,
        type: 0,
        platFormType: 2,
        image: ""
      }
    ];

    // Optional: Filter out existing ones to avoid duplicates if re-run
    for (const eg of emojiGifts) {
      const exists = await Gift.findOne({ emojiCharacter: eg.emojiCharacter });
      if (!exists) {
        await Gift.create(eg);
        console.log(`Seeded gift: ${eg.emojiCharacter} for ${eg.coin} Stars`);
      } else {
        console.log(`Gift ${eg.emojiCharacter} already exists, skipping.`);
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
