require("dotenv").config();

module.exports = {
  PORT: process.env.PORT || 3000,
  MONGODB_CONNECTION_STRING: process.env.MONGO_URI,
  BASE_URL: process.env.BASE_URL,
  baseURL: process.env.BASE_URL,
  JWT_SECRET: process.env.JWT_SECRET,
  JWT_EXPIRE: process.env.JWT_EXPIRE,
  secretKey: process.env.SECRET_KEY,
  projectName: process.env.APP_NAME,
};
