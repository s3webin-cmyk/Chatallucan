const mongoose = require("mongoose");
const config = require("../config");
const User = require("../server/user/user.model");
const UserController = require("../server/user/user.controller");

async function testSignupAndLogin() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    const email = "testsignup@example.com";
    const identity = "test_identity_12345";

    // 1. Cleanup
    await User.deleteMany({ email: email });
    console.log("Cleaned up old test users");

    // 2. Emulate Signup Request
    const signupReq = {
      body: {
        loginType: 1, // Google/Email type
        email: email,
        name: "Test Register User",
        fcm_token: "test_fcm_token",
        gender: "male",
        country: "US"
      },
      file: null
    };

    let signupResStatus = null;
    let signupResJson = null;

    const mockSignupRes = {
      status: function(code) {
        signupResStatus = code;
        return this;
      },
      json: function(data) {
        signupResJson = data;
        return this;
      }
    };

    console.log("Running userSignup...");
    await UserController.userSignup(signupReq, mockSignupRes);

    console.log("Signup response status:", signupResStatus);
    console.log("Signup response data:", JSON.stringify(signupResJson, null, 2));

    if (!signupResJson || !signupResJson.status) {
      throw new Error("Signup failed!");
    }

    const createdUserId = signupResJson.user._id;

    // Verify DB states
    const userInDb = await User.findById(createdUserId);
    console.log("User isApproved in DB:", userInDb.isApproved);
    if (userInDb.isApproved !== true) {
      throw new Error("User was NOT automatically approved in the database!");
    }

    // 3. Emulate Login Request
    const loginReq = {
      body: {
        loginType: 1,
        email: email
      },
      file: null
    };

    let loginResStatus = null;
    let loginResJson = null;

    const mockLoginRes = {
      status: function(code) {
        loginResStatus = code;
        return this;
      },
      json: function(data) {
        loginResJson = data;
        return this;
      }
    };

    console.log("Running userLogin...");
    await UserController.userLogin(loginReq, mockLoginRes);

    console.log("Login response status:", loginResStatus);
    console.log("Login response data:", JSON.stringify(loginResJson, null, 2));

    if (!loginResJson || !loginResJson.status) {
      throw new Error("Login failed (probably pending approval check fail)!");
    }

    // 4. Emulate userGet request (All users list)
    const getReq = {
      query: {
        start: 1,
        limit: 10,
        isApproved: "all"
      },
      admin: {
        role: 0 // SuperAdmin role
      }
    };

    let getResStatus = null;
    let getResJson = null;

    const mockGetRes = {
      status: function(code) {
        getResStatus = code;
        return this;
      },
      json: function(data) {
        getResJson = data;
        return this;
      }
    };

    console.log("Running userGet...");
    await UserController.userGet(getReq, mockGetRes);

    console.log("Get response status:", getResStatus);
    console.log("Total users fetched in list:", getResJson ? getResJson.totalUser : "N/A");

    // Make sure our new user is in the returned list
    const foundUserInList = getResJson.userAll.find(u => u._id.toString() === createdUserId.toString());
    if (!foundUserInList) {
      throw new Error("Registered user not visible in userGet listing even with isApproved=all!");
    }
    console.log("Successfully found registered user in userGet list:", foundUserInList.name);

    console.log("\nALL VERIFICATIONS PASSED SUCCESSFULLY!");
    process.exit(0);
  } catch (err) {
    console.error("Verification failed with error:", err);
    process.exit(1);
  }
}

testSignupAndLogin();
