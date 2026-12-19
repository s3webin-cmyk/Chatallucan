const mongoose = require('mongoose');
const config = require('./server/config/config');

mongoose.connect(config.MONGODB_URL, { useNewUrlParser: true, useUnifiedTopology: true })
  .then(async () => {
    const Gift = require('./server/gift/gift.model');
    const gifts = await Gift.find();
    console.log("Total gifts:", gifts.length);
    gifts.forEach(g => console.log(`ID: ${g._id}, Name: ${g.name}, Coin: ${g.coin}, Image: ${g.image}`));
    process.exit(0);
  });
