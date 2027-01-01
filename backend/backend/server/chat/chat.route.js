//express
const express = require("express");
const route = express.Router();
const maxSize = 25 * 1024 * 1024; // 25 MB

const { verifyUserOrSecretKey } = require("../../middleware/auth");

//Controller
const ChatController = require("./chat.controller");

//multer
const multer = require("multer");
const storage = require("../../util/multer");

const ALLOWED_MIME_TYPES = {
  image: new Set(["image/jpeg", "image/png", "image/webp", "image/gif", "image/heic", "image/heif"]),
  video: new Set(["video/mp4", "video/quicktime", "video/webm", "video/x-matroska", "video/3gpp"]),
  audio: new Set(["audio/mpeg", "audio/mp4", "audio/aac", "audio/ogg", "audio/wav", "audio/x-m4a", "audio/webm"]),
};

const fileFilter = (req, file, cb) => {
  const allowed = ALLOWED_MIME_TYPES[file.fieldname];
  if (allowed && allowed.has((file.mimetype || "").toLowerCase())) {
    return cb(null, true);
  }
  return cb(new Error(`Unsupported file type '${file.mimetype}' for field '${file.fieldname}'`), false);
};

const upload = multer({
  storage,
  limits: { fileSize: maxSize },
  fileFilter,
});

//get old chat
route.get("/getOldChat", verifyUserOrSecretKey, ChatController.getOldChat);

//create chat [with image,video,audio]
route.post(
  "/createChat",
  verifyUserOrSecretKey,
  upload.fields([
    { name: "image", maxCount: 1 },
    { name: "video", maxCount: 1 },
    { name: "audio", maxCount: 1 },
  ]),
  ChatController.store
);

//delete Chat
// route.delete(
//   "/deleteChat",
//   checkAccessWithSecretKey(),
//   ChatController.deleteChat
// );

//delete All Chat
// route.delete(
//   "/deleteAllChat",
//   checkAccessWithSecretKey(),
//   ChatController.destroyAllChat
// );

module.exports = route;
