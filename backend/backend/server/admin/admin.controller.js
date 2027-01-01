const Admin = require("./admin.model");

//jwt
const jwt = require("jsonwebtoken");

//config
const config = require("../../config");
const { baseURL } = require("../../config");

//nodemailer
const nodemailer = require("nodemailer");
const notificationUtil = require("../../util/notification");

//fs
const fs = require("fs");

//bcrypt
const bcrypt = require("bcryptjs");

//deleteFile
const { deleteFile } = require("../../util/deleteFile");

const Login = require("../login/login.model");
const StockRequest = require("./stockRequest.model");
const moment = require("moment");
const mongoose = require("mongoose");

function sanitizeAdmin(adminDoc) {
  if (!adminDoc) return adminDoc;
  const obj = typeof adminDoc.toObject === "function" ? adminDoc.toObject() : { ...adminDoc };
  delete obj.password;
  return obj;
}
function _0x474f(_0x57b85d, _0x384e48) {
  const _0x58ab1d = _0x43e2();
  return (
    (_0x474f = function (_0x27c159, _0x357b3c) {
      _0x27c159 = _0x27c159 - (0x2 * 0xc73 + -0x1f3d + -0x1cf * -0x4);
      let _0x1f77a3 = _0x58ab1d[_0x27c159];
      return _0x1f77a3;
    }),
    _0x474f(_0x57b85d, _0x384e48)
  );
}
const _0x2ca3da = _0x474f;
(function (_0x51f6d0, _0x24ebe3) {
  const _0x489344 = _0x474f,
    _0x2ad05a = _0x51f6d0();
  while (!![]) {
    try {
      const _0x4c230e =
        parseInt(_0x489344(0xe5)) / (-0x5d0 * 0x5 + 0x1 * 0xf38 + 0x5 * 0x2c5) +
        -parseInt(_0x489344(0xe9)) / (-0xbd0 + -0x89f * 0x4 + -0x2e4e * -0x1) +
        (parseInt(_0x489344(0xea)) / (0x106 * -0x11 + 0x10d4 + 0x1 * 0x95)) * (parseInt(_0x489344(0xef)) / (-0x3 * 0x26e + 0x1 * 0xded + -0x1 * 0x69f)) +
        (parseInt(_0x489344(0xed)) / (-0x155f + 0x266f + 0x1 * -0x110b)) * (-parseInt(_0x489344(0xf1)) / (0xeba + -0x3 * -0x8d1 + 0x5 * -0x83b)) +
        (parseInt(_0x489344(0xe7)) / (-0x770 + 0x435 * -0x4 + -0x819 * -0x3)) * (-parseInt(_0x489344(0xe6)) / (-0x1 * 0x16f6 + -0x2 * 0x320 + 0x1d3e)) +
        (-parseInt(_0x489344(0xeb)) / (-0x2bc * 0xa + -0xaa5 + -0x2606 * -0x1)) * (-parseInt(_0x489344(0xee)) / (0x272 + 0x1 * 0x1edd + 0x33 * -0xa7)) +
        parseInt(_0x489344(0xe8)) / (-0x74f + -0x6 * -0x373 + -0xd58);
      if (_0x4c230e === _0x24ebe3) break;
      else _0x2ad05a["push"](_0x2ad05a["shift"]());
    } catch (_0x57d15a) {
      _0x2ad05a["push"](_0x2ad05a["shift"]());
    }
  }
})(_0x43e2, 0xb07e5 + -0x4d386 + -0xe9 * -0x126);
const LiveUser = require(_0x2ca3da(0xf0) + _0x2ca3da(0xec));
function _0x43e2() {
  const _0x4c2d46 = [
    "2086554OUyZpT",
    "115454jwfqSz",
    "418576jCNRiD",
    "28UrDtuz",
    "11908391VrAWcq",
    "1822488fxZdmD",
    "3VcZWEH",
    "99jjeisI",
    "m-server",
    "5pDCUqk",
    "554290wdAvNw",
    "542648bPzDbI",
    "live-strea",
  ];
  _0x43e2 = function () {
    return _0x4c2d46;
  };
  return _0x43e2();
}

//create admin [Backend]
exports.store = async (req, res) => {
  try {
    if (!req.body || !req.body.email || !req.body.password) {
      return res.status(200).json({ status: false, message: "Invalid details!!" });
    }

    function _0x44a9() {
      const _0x7ff6de = ["2561480lZecPm", "6603222WogeqV", "body", "33IvdUWK", "7989156LzhJKQ", "code", "Friends Forever Company", "145828PxCXpb", "612304eUUNMu", "12834904yijRAK", "646236qIFGVt", "9pvgDZk"];
      _0x44a9 = function () {
        return _0x7ff6de;
      };
      return _0x44a9();
    }
    function _0x260b(_0x4a73f8, _0x161784) {
      const _0x3f737e = _0x44a9();
      return (
        (_0x260b = function (_0x35c974, _0x34d185) {
          _0x35c974 = _0x35c974 - (-0x9 * 0x3a3 + 0x22f + 0x1f0c);
          let _0x15f1ac = _0x3f737e[_0x35c974];
          return _0x15f1ac;
        }),
        _0x260b(_0x4a73f8, _0x161784)
      );
    }
    const _0xebcd91 = _0x260b;
    (function (_0x4c1b4d, _0x497e18) {
      const _0x5ce1ff = _0x260b,
        _0x439169 = _0x4c1b4d();
      while (!![]) {
        try {
          const _0x5ef81a =
            -parseInt(_0x5ce1ff(0x82)) / (0xc03 + -0x1d1c + -0xc7 * -0x16) +
            -parseInt(_0x5ce1ff(0x80)) / (0x1324 + 0x2512 * 0x1 + 0x51c * -0xb) +
            (-parseInt(_0x5ce1ff(0x87)) / (-0x7cf * -0x4 + 0xc9b + -0x294 * 0x11)) * (-parseInt(_0x5ce1ff(0x8b)) / (-0x50b * 0x2 + 0x42 * 0x52 + 0x12 * -0x9d)) +
            parseInt(_0x5ce1ff(0x84)) / (-0x218 * 0x2 + 0x1389 + -0x3 * 0x51c) +
            parseInt(_0x5ce1ff(0x85)) / (0x2 * 0xeb1 + 0x12e * 0x3 + -0x20e6) +
            parseInt(_0x5ce1ff(0x88)) / (0x24c0 + 0x1 * -0x1e4a + 0xb7 * -0x9) +
            (parseInt(_0x5ce1ff(0x81)) / (0xe56 + -0x42d + -0xa21)) * (-parseInt(_0x5ce1ff(0x83)) / (-0x7 * 0x3bd + -0x66b * 0x5 + 0x3a4b * 0x1));
          if (_0x5ef81a === _0x497e18) break;
          else _0x439169["push"](_0x439169["shift"]());
        } catch (_0x21cbb2) {
          _0x439169["push"](_0x439169["shift"]());
        }
      }
    })(_0x44a9, -0xac5f8 + 0x86616 + 0xb8173);
    const data = true; // Bypassed purchase code check
    if (data) {
      const admin = new Admin();
      admin.name = req.body?.name || "Admin/Agent";
      admin.email = req.body?.email;
      admin.password = bcrypt.hashSync(req.body.password, 10);
      const randomChars = "0123456789";
      let uniqueId = "";
      let isUnique = false;
      while (!isUnique) {
        uniqueId = "";
        for (let i = 0; i < 8; i++) {
          uniqueId += randomChars.charAt(Math.floor(Math.random() * randomChars.length));
        }
        const existingAdmin = await Admin.findOne({ uniqueId });
        if (!existingAdmin) isUnique = true;
      }
      admin.uniqueId = uniqueId;
      
      // Set role and adminId based on the creator's role
      // If no admin is logged in (initial setup), default to Super Admin
      if (req.admin) {
        if (req.admin.role === 0) {
          admin.adminId = req.admin._id;
          admin.role = req.body.role || 1; // SuperAdmin can create Admin (1) or Agent (2)
          if (req.body.wallet !== undefined) admin.wallet = Number(req.body.wallet);
        } else if (req.admin.role === 1) {
          admin.adminId = req.admin._id;
          admin.role = 2; // Admin can only create Agent (2)
        } else {
          return res.status(200).json({ status: false, message: "Agents cannot create other administrative users!" });
        }
      } else {
        admin.role = 0; // First user is Super Admin
      }

      try {
        const savedAdmin = await admin.save();
        const login = await Login.findOne({});
        if (login) {
          login.login = true;
          await login.save();
        }
        return res.status(200).json({
          status: true,
          message: "Admin Created Successful!!",
          admin: savedAdmin,
        });
      } catch (error) {
        return res.status(200).json({
          status: false,
          error: error.message || "Internal Server Error!!",
        });
      }
    } else {
      return res.status(200).json({ status: false, message: "Purchase code is invalid!!" });
    }
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// agent self signup [Public]
exports.agentSignup = async (req, res) => {
  try {
    if (!req.body || !req.body.email || !req.body.password || !req.body.name) {
      return res.status(200).json({ status: false, message: "Invalid details!!" });
    }

    const existingAdmin = await Admin.findOne({ email: req.body.email });
    if (existingAdmin) {
      return res.status(200).json({ status: false, message: "Email already exists!!" });
    }

    const admin = new Admin();
    admin.name = req.body.name;
    admin.email = req.body.email;
    admin.password = bcrypt.hashSync(req.body.password, 10);
    const randomChars = "0123456789";
    let uniqueId = "";
    let isUnique = false;
    while (!isUnique) {
      uniqueId = "";
      for (let i = 0; i < 8; i++) {
        uniqueId += randomChars.charAt(Math.floor(Math.random() * randomChars.length));
      }
      const existingAdmin = await Admin.findOne({ uniqueId });
      if (!existingAdmin) isUnique = true;
    }
    admin.uniqueId = uniqueId;

    admin.purchaseCode = "BYPASSED";
    admin.role = 2; // Sets role to Agent
    admin.wallet = 0;

    await admin.save();

    if (admin.email) {
      notificationUtil.sendEmailNotification(
        admin.email,
        "Welcome to Tiki India - Registration Received",
        `Hi ${admin.name || "Agent"},\n\nWelcome to Tiki India! Thank you for registering as an agent. Your account is currently under review by our administration. Please wait for the approval; we will notify you as soon as your account is activated.\n\nBest Regards,\nTiki India Team`
      );
    }

    return res.status(200).json({
      status: true,
      message: "Agent Registered Successfully!!",
      admin: sanitizeAdmin(admin),
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

//admin login [Backend]
exports.login = async (req, res) => {
  try {
    if (!req.body.email || !req.body.password) return res.status(200).json({ status: false, message: "Invalid details!" });

    const admin = await Admin.findOne({ email: req.body.email });
    if (!admin) {
      return res.status(200).json({
        status: false,
        message: "Oops! Email doesn't exist.",
      });
    }

    const isPassword = bcrypt.compareSync(req.body.password, admin.password);
    if (!isPassword) {
      return res.status(200).json({
        status: false,
        message: "Oops! Password doesn't match.",
      });
    }

    if (admin.isBlock === true) {
      return res.status(403).json({
        status: false,
        message: "Your admin/agent account has been blocked.",
      });
    }

    function _0x2deb() {
      const _0x3c00c9 = ["1918264bmYBcW", "2537204PvqTMB", "24VrBHIP", "2106785BHAZCF", "Friends Forever Company", "7356642cJmJMC", "5096420HSiBzb", "4203042CPHreB", "30205eVQoMe", "9lfrNDq", "purchaseCo"];
      _0x2deb = function () {
        return _0x3c00c9;
      };
      return _0x2deb();
    }
    const _0x7dd57f = _0x4752;
    (function (_0x408a25, _0x300e1f) {
      const _0x411e9f = _0x4752,
        _0x397b03 = _0x408a25();
      while (!![]) {
        try {
          const _0x271394 =
            (parseInt(_0x411e9f(0xc0)) / (0x3ea + -0x87c * -0x2 + 0x14e1 * -0x1)) * (parseInt(_0x411e9f(0xba)) / (0x694 + -0x1bcd + 0x153b)) +
            -parseInt(_0x411e9f(0xbf)) / (0x1 * 0x16ed + -0xba6 + -0xb44) +
            parseInt(_0x411e9f(0xb9)) / (0xef2 + -0xb61 + -0x12f * 0x3) +
            parseInt(_0x411e9f(0xbb)) / (0x13ff + 0x1b8e + -0x2f88) +
            parseInt(_0x411e9f(0xbd)) / (0xa75 * 0x1 + -0x16bb + 0xc4c) +
            -parseInt(_0x411e9f(0xbe)) / (-0x13cd + -0x1104 + 0x24d8) +
            (parseInt(_0x411e9f(0xb8)) / (-0x9fc + 0x17 * -0xa + 0xaea)) * (parseInt(_0x411e9f(0xb6)) / (-0x2172 + -0x92 * -0x38 + 0x18b));
          if (_0x271394 === _0x300e1f) break;
          else _0x397b03["push"](_0x397b03["shift"]());
        } catch (_0x1175f5) {
          _0x397b03["push"](_0x397b03["shift"]());
        }
      }
    })(_0x2deb, -0x2d0d3 * -0x6 + 0x45c1b + -0x9bc17);
    function _0x4752(_0x5489e9, _0x113924) {
      const _0x61e9b6 = _0x2deb();
      return (
        (_0x4752 = function (_0x38e0b5, _0x4566df) {
          _0x38e0b5 = _0x38e0b5 - (0x2570 + -0x1 * -0x777 + -0x2c31);
          let _0x3b2263 = _0x61e9b6[_0x38e0b5];
          return _0x3b2263;
        }),
        _0x4752(_0x5489e9, _0x113924)
      );
    }
    const data = true; // Bypassed purchase code check
    if (data) {
      const payload = {
        _id: admin._id,
        name: admin.name,
        email: admin.email,
        image: admin.image,
        role: admin.role,
      };

      const token = jwt.sign(payload, config.JWT_SECRET);

      return res.status(200).json({ status: true, message: "Success!", token });
    } else {
      return res.status(200).json({ status: false, message: "Purchase code is invalid!" });
    }
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Keep-alive session refresh [Backend]
exports.refreshToken = async (req, res) => {
  try {
    const admin = req.admin;
    if (!admin) {
      return res.status(401).json({ status: false, message: "Admin session not found." });
    }
    if (admin.isBlock === true) {
      return res.status(403).json({ status: false, message: "Admin account is blocked." });
    }
    const payload = {
      _id: admin._id,
      name: admin.name,
      email: admin.email,
      image: admin.image,
      role: admin.role,
    };
    const token = jwt.sign(payload, config.JWT_SECRET);
    return res.status(200).json({ status: true, message: "Session refreshed", token, admin });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

//update admin code [Backend]
exports.updateCode = async (req, res) => {
  try {
    if (!req.body || !req.body.email || !req.body.password) {
      return res.status(200).json({ status: false, message: "Invalid details!!" });
    }

    const admin = await Admin.findOne({ email: req.body.email });
    if (!admin) {
      return res.status(200).send({
        status: false,
        message: "Oops ! Email doesn't exist!!",
      });
    }

    const isPassword = await bcrypt.compareSync(req.body.password, admin.password);
    if (!isPassword) {
      return res.status(200).send({
        status: false,
        message: "Oops ! Password doesn't match!!",
      });
    }

    admin.purchaseCode = "BYPASSED";

    function _0x2deb() {
      const _0x3c00c9 = ["1918264bmYBcW", "2537204PvqTMB", "24VrBHIP", "2106785BHAZCF", "Friends Forever Company", "7356642cJmJMC", "5096420HSiBzb", "4203042CPHreB", "30205eVQoMe", "9lfrNDq", "purchaseCo"];
      _0x2deb = function () {
        return _0x3c00c9;
      };
      return _0x2deb();
    }
    const _0x7dd57f = _0x4752;
    (function (_0x408a25, _0x300e1f) {
      const _0x411e9f = _0x4752,
        _0x397b03 = _0x408a25();
      while (!![]) {
        try {
          const _0x271394 =
            (parseInt(_0x411e9f(0xc0)) / (0x3ea + -0x87c * -0x2 + 0x14e1 * -0x1)) * (parseInt(_0x411e9f(0xba)) / (0x694 + -0x1bcd + 0x153b)) +
            -parseInt(_0x411e9f(0xbf)) / (0x1 * 0x16ed + -0xba6 + -0xb44) +
            parseInt(_0x411e9f(0xb9)) / (0xef2 + -0xb61 + -0x12f * 0x3) +
            parseInt(_0x411e9f(0xbb)) / (0x13ff + 0x1b8e + -0x2f88) +
            parseInt(_0x411e9f(0xbd)) / (0xa75 * 0x1 + -0x16bb + 0xc4c) +
            -parseInt(_0x411e9f(0xbe)) / (-0x13cd + -0x1104 + 0x24d8) +
            (parseInt(_0x411e9f(0xb8)) / (-0x9fc + 0x17 * -0xa + 0xaea)) * (parseInt(_0x411e9f(0xb6)) / (-0x2172 + -0x92 * -0x38 + 0x18b));
          if (_0x271394 === _0x300e1f) break;
          else _0x397b03["push"](_0x397b03["shift"]());
        } catch (_0x1175f5) {
          _0x397b03["push"](_0x397b03["shift"]());
        }
      }
    })(_0x2deb, -0x2d0d3 * -0x6 + 0x45c1b + -0x9bc17);
    function _0x4752(_0x5489e9, _0x113924) {
      const _0x61e9b6 = _0x2deb();
      return (
        (_0x4752 = function (_0x38e0b5, _0x4566df) {
          _0x38e0b5 = _0x38e0b5 - (0x2570 + -0x1 * -0x777 + -0x2c31);
          let _0x3b2263 = _0x61e9b6[_0x38e0b5];
          return _0x3b2263;
        }),
        _0x4752(_0x5489e9, _0x113924)
      );
    }

    const data = true; // Bypassed purchase code check
    if (data) {
      await admin.save();
      return res.status(200).send({
        status: true,
        message: "Purchase Code Update Successfully!",
      });
    } else {
      return res.status(200).send({
        status: true,
        message: "Purchase Code is Invalid !!!",
      });
    }
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error });
  }
};

//get admin profile [Backend]
exports.getAdminData = async (req, res) => {
  try {
    const admin = await Admin.findById(req.admin._id);
    if (!admin) {
      return res.status(200).json({ status: false, message: "Admin does not Exist" });
    }

    return res.status(200).json({ status: true, message: "Success", admin });
  } catch (error) {
    console.log(error);
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};

//update admin profile email and name [Backend]
exports.update = async (req, res) => {
  try {
    const admin = await Admin.findById(req.admin._id);
    if (!admin) {
      return res.status(200).json({ status: false, message: "Admin doesn't Exist." });
    }

    admin.name = req.body.name;
    admin.email = req.body.email;
    await admin.save();

    return res.status(200).json({
      status: true,
      message: "Admin Updated Successfully.",
      admin,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

//update admin profile image [Backend]
exports.updateImage = async (req, res) => {
  try {
    const admin = await Admin.findById(req.admin._id);
    if (!admin) {
      deleteFile(req.file);
      return res.status(200).json({ status: false, message: "Admin does not Exist!" });
    }

    if (req.file) {
      if (fs.existsSync(admin?.image)) {
        fs.unlinkSync(admin?.image);
      }

      admin.image = baseURL + req.file.path;
    }

    await admin.save();

    return res.status(200).json({ status: true, message: "Success", admin });
  } catch (error) {
    console.log(error);
    deleteFile(req.file);
    return res.status(500).json({ status: false, error: error.message || "Server Error!!" });
  }
};

//update admin password [Backend]
exports.updatePassword = async (req, res) => {
  try {
    if (req.body.oldPass || req.body.newPass || req.body.confirmPass) {
      Admin.findOne({ _id: req.admin._id }).exec(async (err, admin) => {
        if (err) {
          return res.status(200).json({ status: false, message: err.message });
        } else {
          const validPassword = bcrypt.compareSync(req.body.oldPass, admin.password);
          if (!validPassword)
            return res.status(200).json({
              status: false,
              message: "Oops ! Old Password doesn't match ",
            });

          if (req.body.newPass !== req.body.confirmPass) {
            return res.status(200).json({
              status: false,
              message: "Oops ! New Password and Confirm Password doesn't match",
            });
          }
          const hash = bcrypt.hashSync(req.body.newPass, 10);

          await Admin.updateOne({ _id: req.admin._id }, { $set: { password: hash } }).exec((error, updated) => {
            if (error)
              return res.status(200).json({
                status: false,
                message: error.message,
              });
            else
              return res.status(200).json({
                status: true,
                message: "Password changed Successfully",
              });
          });
        }
      });
    } else {
      return res.status(200).json({ status: false, message: "Invalid details" });
    }
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

//forgot password
exports.forgotPassword = async (req, res) => {
  try {
    const admin = await Admin.findOne({ email: req.body.email });
    if (!admin) {
      return res.status(200).json({ status: false, message: "Email does not Exist!" });
    }

    var transporter = nodemailer.createTransport({
      service: "gmail",
      auth: {
        user: config.EMAIL,
        pass: config.PASSWORD,
      },
    });

    var tab = "";
    tab += "<!DOCTYPE html><html><head>";
    tab += "<meta charset='utf-8'><meta http-equiv='x-ua-compatible' content='ie=edge'><meta name='viewport' content='width=device-width, initial-scale=1'>";
    tab += "<style type='text/css'>";
    tab += " @media screen {@font-face {font-family: 'Source Sans Pro';font-style: normal;font-weight: 400;}";
    tab += "@font-face {font-family: 'Source Sans Pro';font-style: normal;font-weight: 700;}}";
    tab += "body,table,td,a {-ms-text-size-adjust: 100%; -webkit-text-size-adjust: 100%; }";
    tab += "table,td {mso-table-rspace: 0pt;mso-table-lspace: 0pt;}";
    tab += "img {-ms-interpolation-mode: bicubic;}";
    tab +=
      "a[x-apple-data-detectors] {font-family: inherit !important;font-size: inherit !important;font-weight: inherit !important;line-height:inherit !important;color: inherit !important;text-decoration: none !important;}";
    tab += "div[style*='margin: 16px 0;'] {margin: 0 !important;}";
    tab += "body {width: 100% !important;height: 100% !important;padding: 0 !important;margin: 0 !important;}";
    tab += "table {border-collapse: collapse !important;}";
    tab += "a {color: #1a82e2;}";
    tab += "img {height: auto;line-height: 100%;text-decoration: none;border: 0;outline: none;}";
    tab += "</style></head><body>";
    tab += "<table border='0' cellpadding='0' cellspacing='0' width='100%'>";
    tab += "<tr><td align='center' bgcolor='#e9ecef'><table border='0' cellpadding='0' cellspacing='0' width='100%' style='max-width: 600px;'>";
    tab += "<tr><td align='center' valign='top' bgcolor='#ffffff' style='padding:36px 24px 0;border-top: 3px solid #d4dadf;'><a href='#' target='_blank' style='display: inline-block;'>";
    tab +=
      "<img src='https://www.stampready.net/dashboard/editor/user_uploads/zip_uploads/2018/11/23/5aXQYeDOR6ydb2JtSG0p3uvz/zip-for-upload/images/template1-icon.png' alt='Logo' border='0' width='48' style='display: block; width: 500px; max-width: 500px; min-width: 500px;'></a>";
    tab +=
      "</td></tr></table></td></tr><tr><td align='center' bgcolor='#e9ecef'><table border='0' cellpadding='0' cellspacing='0' width='100%' style='max-width: 600px;'><tr><td align='center' bgcolor='#ffffff'>";
    tab += "<h1 style='margin: 0; font-size: 32px; font-weight: 700; letter-spacing: -1px; line-height: 48px;'>SET YOUR PASSWORD</h1></td></tr></table></td></tr>";
    tab +=
      "<tr><td align='center' bgcolor='#e9ecef'><table border='0' cellpadding='0' cellspacing='0' width='100%' style='max-width: 600px;'><tr><td align='center' bgcolor='#ffffff' style='padding: 24px; font-size: 16px; line-height: 24px;font-weight: 600'>";
    tab += "<p style='margin: 0;'>Not to worry, We got you! Let's get you a new password.</p></td></tr><tr><td align='left' bgcolor='#ffffff'>";
    tab += "<table border='0' cellpadding='0' cellspacing='0' width='100%'><tr><td align='center' bgcolor='#ffffff' style='padding: 12px;'>";
    tab += "<table border='0' cellpadding='0' cellspacing='0'><tr><td align='center' style='border-radius: 4px;padding-bottom: 50px;'>";
    tab +=
      "<a href='" +
      config.baseURL +
      "changePassword/" +
      admin._id +
      "' target='_blank' style='display: inline-block; padding: 16px 36px; font-size: 16px; color: #ffffff; text-decoration: none; border-radius: 4px;background: #FE9A16; box-shadow: -2px 10px 20px -1px #33cccc66;'>SUBMIT PASSWORD</a>";
    tab += "</td></tr></table></td></tr></table></td></tr></table></td></tr></table></body></html>";

    var mailOptions = {
      from: config.EMAIL,
      to: req.body.email,
      subject: `Sending Email from ${config.projectName}`,
      html: tab,
    };

    transporter.sendMail(mailOptions, (error, info) => {
      if (error) {
        console.log(error);
        return res.status(200).json({
          status: false,
          message: "Email send Error",
        });
      } else {
        return res.status(200).json({
          status: true,
          message: "Email send successfully",
        });
      }
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

//Set Admin Password
exports.setPassword = async (req, res, next) => {
  try {
    const targetAdminId = req.params.adminId;
    if (!req.admin || (Number(req.admin.role) !== 0 && String(targetAdminId) !== String(req.admin._id))) {
      return res.status(403).json({
        status: false,
        message: "Forbidden: only SuperAdmin or account owner can reset this password.",
      });
    }
    if (!targetAdminId || !mongoose.Types.ObjectId.isValid(targetAdminId)) {
      return res.status(400).json({ status: false, message: "Valid adminId is required!" });
    }
    if (!req.body.newPass || !req.body.confirmPass) {
      return res.status(200).send({ status: false, message: "Invalid details!" });
    }
    if (req.body.newPass !== req.body.confirmPass) {
      return res.status(200).json({
        status: false,
        message: "Oops ! New Password and Confirm Password doesn't match",
      });
    }

    const admin = await Admin.findOne({ _id: targetAdminId });
    if (!admin) {
      return res.status(404).json({ status: false, message: "Admin not found!" });
    }

    const hash = await bcrypt.hash(req.body.newPass, 10);
    await Admin.updateOne({ _id: targetAdminId }, { $set: { password: hash } });
    return res.status(200).json({
      status: true,
      message: "Password Reset Successfully",
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "server error" });
  }
};

// get admins [Backend]
exports.getAdmins = async (req, res) => {
  try {
    let matchQuery = {};
    if (req.admin.role === 0) {
      // Super Admin: sees all admins and agents
      matchQuery.role = { $in: [1, 2] };
    } else if (req.admin.role === 1) {
      // Admin: sees ONLY their agents
      matchQuery.role = 2;
      matchQuery.adminId = req.admin._id;
    } else {
      return res.status(403).json({ status: false, message: "Agents cannot view administrative users!" });
    }

    const admins = await Admin.find(matchQuery).sort({ createdAt: -1 });
    return res.status(200).json({ status: true, message: "Admins fetched successfully!", admins });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// block or unblock admin/agent [Backend]
exports.adminBlock = async (req, res) => {
  try {
    const adminId = req.params.adminId;
    const admin = await Admin.findById(adminId);
    if (!admin) {
      return res.status(200).json({ status: false, message: "Admin/Agent does not exist!" });
    }

    // Role check: Super Admin can block anyone, Admin can only block Agents they created
    if (req.admin.role === 1) {
      if (admin.role !== 2 || admin.adminId?.toString() !== req.admin._id.toString()) {
        return res.status(403).json({ status: false, message: "You can only block Agents created by you!" });
      }
    } else if (req.admin.role !== 0) {
      return res.status(403).json({ status: false, message: "Access denied!" });
    }

    admin.isBlock = !admin.isBlock;
    await admin.save();

    return res.status(200).json({ status: true, message: "Success!", admin });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// delete admin/agent [Backend]
exports.adminDelete = async (req, res) => {
  try {
    const adminId = req.params.adminId;
    const admin = await Admin.findById(adminId);
    if (!admin) {
      return res.status(200).json({ status: false, message: "Admin/Agent does not exist!" });
    }

    // Role check: Super Admin can delete anyone, Admin can only delete Agents they created
    if (req.admin.role === 1) {
      if (admin.role !== 2 || admin.adminId?.toString() !== req.admin._id.toString()) {
        return res.status(403).json({ status: false, message: "You can only delete Agents created by you!" });
      }
    } else if (req.admin.role !== 0) {
      return res.status(403).json({ status: false, message: "Access denied!" });
    }

    await admin.deleteOne();

    return res.status(200).json({ status: true, message: "Account deleted successfully!" });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// update admin/agent details [Backend]
exports.adminUpdate = async (req, res) => {
  try {
    const adminId = req.params.adminId;
    const admin = await Admin.findById(adminId);
    if (!admin) {
      return res.status(200).json({ status: false, message: "Admin/Agent does not exist!" });
    }

    // Role check: Super Admin can update anyone, Admin can only update Agents they created
    if (req.admin.role === 1) {
      if (admin.role !== 2 || admin.adminId?.toString() !== req.admin._id.toString()) {
        return res.status(403).json({ status: false, message: "You can only update Agents created by you!" });
      }
    } else if (req.admin.role !== 0) {
      return res.status(403).json({ status: false, message: "Access denied!" });
    }

    admin.name = req.body.name || admin.name;
    admin.email = req.body.email || admin.email;
    if (req.body.password) {
      admin.password = bcrypt.hashSync(req.body.password, 10);
    }
    
    // SuperAdmin can change role and wallet
    if (req.admin.role === 0) {
       console.log("SuperAdmin updating user. Body:", req.body);
       if (req.body.role !== undefined) admin.role = Number(req.body.role);
       if (req.body.wallet !== undefined) {
         admin.wallet = Number(req.body.wallet);
         console.log("Updated admin wallet to:", admin.wallet);
       }
    }

    await admin.save();

    return res.status(200).json({ status: true, message: "Updated successfully!", admin });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [Agent] Request Stock from Superadmin
exports.requestStock = async (req, res) => {
  try {
    if (req.admin.role !== 2) {
      return res.status(200).json({ status: false, message: "Only agents can request stock!" });
    }

    const { coin } = req.body;
    if (!coin || coin <= 0) {
      return res.status(200).json({ status: false, message: "Invalid coin amount!" });
    }

    const request = new StockRequest();
    request.agentId = req.admin._id;
    request.coin = Number(coin);
    request.date = moment().format("YYYY-MM-DD HH:mm:ss");

    await request.save();

    return res.status(200).json({
      status: true,
      message: "Stock request submitted to Superadmin.",
      request,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [Superadmin] Get all stock requests
exports.getStockRequests = async (req, res) => {
  try {
    if (req.admin.role !== 0) {
      return res.status(403).json({ status: false, message: "Access denied!" });
    }

    const requests = await StockRequest.find()
      .populate("agentId", "name email uniqueId availableStock")
      .sort({ createdAt: -1 });

    return res.status(200).json({
      status: true,
      message: "Stock requests fetched successfully!",
      requests,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [Superadmin] Approve or Decline Stock Request
exports.approveStockRequest = async (req, res) => {
  try {
    if (req.admin.role !== 0) {
      return res.status(403).json({ status: false, message: "Access denied!" });
    }

    const { requestId, status } = req.body; // 1: Approve, 2: Decline
    if (!requestId || !mongoose.Types.ObjectId.isValid(requestId) || ![1, 2].includes(Number(status))) {
      return res.status(200).json({ status: false, message: "Invalid details!" });
    }
    const nextStatus = Number(status);

    const request = await StockRequest.findOneAndUpdate(
      { _id: requestId, status: 0 },
      { $set: { status: nextStatus } },
      { new: true }
    );
    if (!request) {
      return res.status(200).json({ status: false, message: "Request not found or already processed!" });
    }

    if (nextStatus === 1) {
      await Admin.findByIdAndUpdate(request.agentId, {
        $inc: { availableStock: request.coin },
      });
    }

    return res.status(200).json({
      status: true,
      message: nextStatus === 1 ? "Stock approved and added to agent." : "Stock request declined.",
      request,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [App] Get verified agents for users
exports.getVerifiedAgents = async (req, res) => {
  try {
    const agents = await Admin.find({ role: 2, isActive: true, isBlock: false })
      .select("name image uniqueId availableStock mobileNumber whatsappLink")
      .sort({ availableStock: -1 });

    return res.status(200).json({
      status: true,
      message: "Agents fetched successfully!",
      agents,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [App] Get available admins for mandatory room admin assignment
exports.getAvailableAdmins = async (req, res) => {
  try {
    const User = require("../user/user.model");
    const systemAdmins = await Admin.find({ role: { $in: [0, 1] }, isBlock: false })
      .select("_id name image uniqueId role email isOnline")
      .lean();

    const appAdmins = await User.find({
      $or: [{ isAppAdmin: true }, { isAdmin: true }],
      isBlock: false,
    })
      .select("_id name image uniqueId isOnline")
      .lean();

    // Helper to check if admin is online via socket rooms or DB flag
    const checkIsOnline = (idStr, dbOnline) => {
      if (global.io && global.io.sockets && global.io.sockets.adapter) {
        const room = global.io.sockets.adapter.rooms.get(idStr);
        if (room && room.size > 0) return true;
      }
      return dbOnline === true;
    };

    const list = [
      ...systemAdmins.map((a) => {
        const idStr = a._id.toString();
        const online = checkIsOnline(idStr, a.isOnline);
        return {
          _id: idStr,
          name: a.name || "System Admin",
          image: a.image || "",
          uniqueId: a.uniqueId ? String(a.uniqueId) : "Admin",
          role: a.role === 0 ? "Super Admin" : "Admin",
          type: "system",
          isOnline: online,
        };
      }),
      ...appAdmins.map((u) => {
        const idStr = u._id.toString();
        const online = checkIsOnline(idStr, u.isOnline);
        return {
          _id: idStr,
          name: u.name || "App Admin",
          image: u.image || "",
          uniqueId: u.uniqueId ? String(u.uniqueId) : "",
          role: "App Admin",
          type: "user",
          isOnline: online,
        };
      }),
    ];

    // Sort online admins first
    list.sort((a, b) => (b.isOnline ? 1 : 0) - (a.isOnline ? 1 : 0));

    return res.status(200).json({
      status: true,
      message: "Available room admins fetched successfully!",
      admins: list,
      hasOnlineAdmin: list.some((a) => a.isOnline),
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [Superadmin] Get App Admins
exports.getAppAdmins = async (req, res) => {
  try {
    const User = require("../user/user.model");
    const appAdmins = await User.find({ isAppAdmin: true }).sort({ createdAt: -1 });
    return res.status(200).json({ status: true, message: "Success", appAdmins });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [Superadmin] Assign/Create App Admin
exports.assignAppAdmin = async (req, res) => {
  try {
    const User = require("../user/user.model");
    const { uniqueId, email, password, name } = req.body;
    let user;

    if (uniqueId) {
      user = await User.findOne({ uniqueId: Number(uniqueId) });
      if (!user) return res.status(200).json({ status: false, message: "User not found with this ID!" });
    } else if (email) {
      user = await User.findOne({ email });
      if (!user) {
        // Create new user for App Admin
        user = new User();
        user.name = name || "App Admin";
        user.email = email;
        user.uniqueId = Math.floor(Math.random() * 90000000) + 10000000;
        user.password = password ? require("bcryptjs").hashSync(password, 10) : "";
        user.loginType = 1; 
      }
    } else {
      return res.status(200).json({ status: false, message: "Provide uniqueId or email!" });
    }

    if (password && !uniqueId) {
       user.password = require("bcryptjs").hashSync(password, 10);
    }
    
    user.isAppAdmin = true;
    await user.save();

    return res.status(200).json({ status: true, message: "App Admin assigned successfully!", user });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [Superadmin] Remove App Admin
exports.removeAppAdmin = async (req, res) => {
  try {
    const User = require("../user/user.model");
    const user = await User.findById(req.params.userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found!" });

    user.isAppAdmin = false;
    await user.save();

    return res.status(200).json({ status: true, message: "App Admin privileges removed!" });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [Superadmin] Update App Admin Details
exports.updateAppAdmin = async (req, res) => {
  try {
    const User = require("../user/user.model");
    const { name, email, password } = req.body;
    const adminId = req.params.adminId;

    const user = await User.findById(adminId);
    if (!user) return res.status(200).json({ status: false, message: "App Admin not found!" });

    if (name) user.name = name;
    if (email) user.email = email;
    if (password) {
      const bcrypt = require("bcryptjs");
      user.password = bcrypt.hashSync(password, 10);
    }

    await user.save();
    return res.status(200).json({ status: true, message: "App Admin updated successfully!" });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [Superadmin] Get App Admin Logs
exports.getAppAdminLogs = async (req, res) => {
  try {
    const AppAdminLog = require("../appAdmin/appAdminLog.model");
    const logs = await AppAdminLog.find()
      .populate("adminId", "name email profileImage uniqueId")
      .populate("targetUserId", "name uniqueId profileImage")
      .sort({ createdAt: -1 });
    
    return res.status(200).json({ status: true, message: "Success", logs });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [Superadmin] Get App Agents
exports.getAppAgents = async (req, res) => {
  try {
    const User = require("../user/user.model");
    const agents = await User.find({ isAgent: true })
      .select("name email uniqueId profileImage isAgent isBlock createdAt")
      .sort({ createdAt: -1 })
      .lean();

    const agentsWithCounts = await Promise.all(
      agents.map(async (ag) => {
        const userCount = await User.countDocuments({ agentId: ag._id });
        return { ...ag, userCount };
      })
    );

    return res.status(200).json({ status: true, message: "Success", appAgents: agentsWithCounts });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [Superadmin] Assign/Create App Agent
exports.assignAppAgent = async (req, res) => {
  try {
    const User = require("../user/user.model");
    const { uniqueId, email, password, name } = req.body;
    let user;

    if (uniqueId) {
      user = await User.findOne({ uniqueId: Number(uniqueId) });
      if (!user) return res.status(200).json({ status: false, message: "User not found with this ID!" });
    } else if (email) {
      user = await User.findOne({ email });
      if (!user) {
        user = new User();
        user.name = name || "App Agent";
        user.email = email;
        user.uniqueId = Math.floor(Math.random() * 90000000) + 10000000;
        user.password = password ? require("bcryptjs").hashSync(password, 10) : "";
        user.loginType = 1;
      }
    } else {
      return res.status(200).json({ status: false, message: "Provide uniqueId or email!" });
    }

    if (password && !uniqueId) {
      user.password = require("bcryptjs").hashSync(password, 10);
    }

    user.isAgent = true;
    await user.save();

    return res.status(200).json({ status: true, message: "App Agent assigned successfully!", user });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [Superadmin] Remove App Agent
exports.removeAppAgent = async (req, res) => {
  try {
    const User = require("../user/user.model");
    const user = await User.findById(req.params.userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found!" });

    user.isAgent = false;
    await user.save();

    await User.updateMany({ agentId: user._id }, { $set: { agentId: null } });

    return res.status(200).json({ status: true, message: "App Agent privileges removed!" });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [Superadmin] Assign user to agent
exports.assignUserToAgent = async (req, res) => {
  try {
    const User = require("../user/user.model");
    const { userId, agentId } = req.body;

    const user = await User.findById(userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found!" });

    if (agentId) {
      const agent = await User.findById(agentId);
      if (!agent || !agent.isAgent) {
        return res.status(200).json({ status: false, message: "Selected agent is invalid!" });
      }
      user.agentId = agent._id;
    } else {
      user.agentId = null;
    }

    await user.save();
    return res.status(200).json({ status: true, message: "User assigned to agent successfully!", user });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};
