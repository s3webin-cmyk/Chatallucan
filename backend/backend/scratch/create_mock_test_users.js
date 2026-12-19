const mongoose = require("mongoose");
const config = require("../config");
const User = require("../server/user/user.model");
const Post = require("../server/post/post.model");
const Comment = require("../server/comment/comment.model");
const Like = require("../server/like/like.model");
const Story = require("../server/story/story.model");
const Follow = require("../server/follow/follow.model");
const LiveUser = require("../server/liveUser/liveUser.model");
const LiveStreamingHistory = require("../server/liveStreamingHistory/liveStreamingHistory.model");
const moment = require("moment");

async function run() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    const realEmail = "sonalchakroborty108@gmail.com";
    const fakeEmail = "eva.sterling@example.com";

    // 1. Clean up old test data to allow running multiple times cleanly
    const oldUsers = await User.find({ email: { $in: [realEmail, fakeEmail] } });
    const oldUserIds = oldUsers.map(u => u._id);

    if (oldUserIds.length > 0) {
      console.log(`Cleaning up old records associated with users: ${oldUserIds.join(", ")}`);
      await Post.deleteMany({ userId: { $in: oldUserIds } });
      await Story.deleteMany({ userId: { $in: oldUserIds } });
      await Follow.deleteMany({ $or: [{ from: { $in: oldUserIds } }, { to: { $in: oldUserIds } }] });
      await Like.deleteMany({ userId: { $in: oldUserIds } });
      await Comment.deleteMany({ userId: { $in: oldUserIds } });
      await LiveUser.deleteMany({ userId: { $in: oldUserIds } });
      await LiveStreamingHistory.deleteMany({ userId: { $in: oldUserIds } });
      await User.deleteMany({ _id: { $in: oldUserIds } });
    }

    // 2. Create Normal User
    const realUser = new User({
      name: "Sonal Chakraborty",
      email: realEmail,
      identity: "TP1A.220905.001",
      profileImage: "https://ui-avatars.com/api/?name=Sonal+Chakraborty&background=821CED&color=fff",
      isFake: false,
      isApproved: true,
      isOnline: true,
      isLive: false,
      isBusy: false,
      coin: 5000,
      diamond: 1000,
      uniqueId: 10000001,
      gender: "female",
      dob: "15/08/1998",
      age: 27,
      country: "India",
      date: moment().format("YYYY-MM-DD, HH:mm:ss A")
    });
    await realUser.save();
    console.log("Created real user Sonal Chakraborty");

    // 3. Create Fake User
    const fakeUser = new User({
      name: "Eva Sterling",
      email: fakeEmail,
      identity: "TP1A.220905.002",
      profileImage: "https://ui-avatars.com/api/?name=Eva+Sterling&background=FF2D55&color=fff",
      isFake: true,
      isApproved: true,
      isOnline: true,
      isLive: true, // Mark active streaming status
      isBusy: true,
      coin: 2000,
      diamond: 500,
      uniqueId: 20000002,
      gender: "female",
      dob: "12/12/1999",
      age: 26,
      country: "United States",
      date: moment().format("YYYY-MM-DD, HH:mm:ss A")
    });
    await fakeUser.save();
    console.log("Created fake user Eva Sterling");

    // 4. Follow relations
    const follow1 = new Follow({ from: realUser._id, to: fakeUser._id, friends: true });
    const follow2 = new Follow({ from: fakeUser._id, to: realUser._id, friends: true });
    await Promise.all([follow1.save(), follow2.save()]);
    
    // Update follower count fields on users
    realUser.followers = 1;
    realUser.following = 1;
    await realUser.save();
    
    fakeUser.followers = 1;
    fakeUser.following = 1;
    await fakeUser.save();
    console.log("Established bidirectional follow relations");

    // 5. Create Posts
    const realPost = new Post({
      userId: realUser._id,
      postImage: "https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=800&auto=format&fit=crop",
      description: "Enjoying a lovely sunset in the city! 🌇",
      date: moment().format("YYYY-MM-DD, HH:mm:ss A"),
      isFake: false,
      views: 120
    });
    await realPost.save();

    const fakePost = new Post({
      userId: fakeUser._id,
      postImage: "https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=800&auto=format&fit=crop",
      description: "Catch me live in 5 minutes! Don't forget to send stars! 🌟✨",
      date: moment().format("YYYY-MM-DD, HH:mm:ss A"),
      isFake: true,
      views: 340
    });
    await fakePost.save();
    console.log("Created posts");

    // 6. Likes and Comments (Real user interacts with Fake user, and vice versa)
    const like1 = new Like({ postId: fakePost._id, userId: realUser._id });
    const like2 = new Like({ postId: realPost._id, userId: fakeUser._id });
    await Promise.all([like1.save(), like2.save()]);

    const comment1 = new Comment({
      postId: fakePost._id,
      userId: realUser._id,
      comment: "Can't wait for your live session! 😍",
      date: moment().format("YYYY-MM-DD, HH:mm:ss A")
    });
    const comment2 = new Comment({
      postId: realPost._id,
      userId: fakeUser._id,
      comment: "Wow, gorgeous sunset Sonal!",
      date: moment().format("YYYY-MM-DD, HH:mm:ss A")
    });
    await Promise.all([comment1.save(), comment2.save()]);
    console.log("Created likes and comments");

    // 7. Stories (created recently)
    const realStory = new Story({
      userId: realUser._id,
      image: "https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=500&auto=format&fit=crop",
      createdAt: new Date()
    });
    const fakeStory = new Story({
      userId: fakeUser._id,
      image: "https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=500&auto=format&fit=crop",
      createdAt: new Date()
    });
    await Promise.all([realStory.save(), fakeStory.save()]);
    console.log("Created stories");

    // 8. Make Fake User GO LIVE (create LiveStreamingHistory & LiveUser)
    const liveHistory = new LiveStreamingHistory({
      userId: fakeUser._id,
      startTime: new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" }),
      coverImage: "https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=800&auto=format&fit=crop",
      profileImage: fakeUser.profileImage,
      duration: 0,
      coin: 0,
      diamond: 0,
      userView: 12
    });
    await liveHistory.save();

    // Generate a mock token matching the channel ID (channel is liveHistory._id.toString())
    const channelId = liveHistory._id.toString();
    const mockToken = "mock_rtc_token_" + channelId.substring(0, 10);

    const liveUserDoc = new LiveUser({
      name: fakeUser.name,
      country: fakeUser.country,
      profileImage: fakeUser.profileImage,
      coverImage: liveHistory.coverImage,
      dob: fakeUser.dob,
      token: mockToken,
      channel: channelId,
      coin: fakeUser.coin,
      diamond: fakeUser.diamond,
      agoraUID: 20002,
      userId: fakeUser._id,
      liveStreamingId: liveHistory._id,
      isMultiLive: false,
      isAudioLive: false,
      totalViews: 45,
      type: 0,
      seats: [
        { userId: null, agoraUID: null, name: null, profileImage: null, isMuted: false, isVideoMuted: false, isLocked: false },
        { userId: null, agoraUID: null, name: null, profileImage: null, isMuted: false, isVideoMuted: false, isLocked: false },
        { userId: null, agoraUID: null, name: null, profileImage: null, isMuted: false, isVideoMuted: false, isLocked: false },
        { userId: null, agoraUID: null, name: null, profileImage: null, isMuted: false, isVideoMuted: false, isLocked: false },
        { userId: null, agoraUID: null, name: null, profileImage: null, isMuted: false, isVideoMuted: false, isLocked: false },
        { userId: null, agoraUID: null, name: null, profileImage: null, isMuted: false, isVideoMuted: false, isLocked: false },
        { userId: null, agoraUID: null, name: null, profileImage: null, isMuted: false, isVideoMuted: false, isLocked: false },
        { userId: null, agoraUID: null, name: null, profileImage: null, isMuted: false, isVideoMuted: false, isLocked: false }
      ]
    });
    await liveUserDoc.save();

    // Link live details on the fake user document
    fakeUser.channel = channelId;
    fakeUser.token = mockToken;
    fakeUser.liveStreamingId = liveHistory._id;
    fakeUser.agoraUID = 20002;
    await fakeUser.save();

    console.log(`Eva Sterling is now LIVE! Room Channel ID: ${channelId}`);
    console.log("=== POPULATION COMPLETED SUCCESSFULLY ===");

    await mongoose.disconnect();
    process.exit(0);
  } catch (err) {
    console.error("Population failed:", err);
    process.exit(1);
  }
}

run();
