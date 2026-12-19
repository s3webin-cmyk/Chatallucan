const mongoose = require("mongoose");

async function checkOtherDBs() {
  const dbs = ['alive_dream', 'alivedream_db', 'kklive', 'tindo'];
  const MONGO_BASE = "mongodb://127.0.0.1:27017/";

  for (const dbName of dbs) {
    try {
      console.log(`Checking DB: ${dbName}`);
      const conn = await mongoose.createConnection(MONGO_BASE + dbName).asPromise();
      
      const collections = await conn.db.listCollections().toArray();
      const hasVerification = collections.some(c => c.name === 'verificationrequests');
      
      if (hasVerification) {
        const count = await conn.db.collection('verificationrequests').countDocuments();
        console.log(`  - Found verificationrequests with ${count} documents`);
        
        if (count > 0) {
           const recent = await conn.db.collection('verificationrequests').find().sort({createdAt: -1}).limit(1).toArray();
           console.log(`  - Most recent: ${recent[0].createdAt} for user ${recent[0].name}`);
        }
      } else {
        console.log(`  - No verificationrequests collection`);
      }
      
      await conn.close();
    } catch (err) {
      console.error(`  - Error checking ${dbName}: ${err.message}`);
    }
  }
}

checkOtherDBs();
