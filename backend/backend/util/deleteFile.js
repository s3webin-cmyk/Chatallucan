const fs = require("fs");

const deleteFile = (file) => {
  if (file && file.path && fs.existsSync(file.path)) {
    fs.unlinkSync(file.path);
  }
};

exports.deleteFile = deleteFile;

exports.deleteFiles = (files) => {
  if (!files) return;
  if (Array.isArray(files)) {
    files.forEach((file) => deleteFile(file));
  } else if (typeof files === "object") {
    Object.values(files).forEach((fileArray) => {
      if (Array.isArray(fileArray)) {
        fileArray.forEach((file) => deleteFile(file));
      } else {
        deleteFile(fileArray);
      }
    });
  }
};
