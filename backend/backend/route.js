const express = require("express");
const app = express.Router();

const adminRouter = require("./server/admin/admin.route");
app.use("/admin", adminRouter);

const DashboardRoute = require("./server/dashboard/dashboard.route");
app.use("/dashboard", DashboardRoute);

const UserRoute = require("./server/user/user.route");
app.use("/user", UserRoute);

const UserFakeRoute = require("./server/userFake/userFake.route");
app.use("/userFake", UserFakeRoute);

const SettingRoute = require("./server/setting/setting.route");
app.use("/setting", SettingRoute);

const SalaryRoute = require("./server/salary/salary.route");
app.use("/salary", SalaryRoute);

const FlagRoute = require("./server/flag/flag.route");
app.use("/flag", FlagRoute);

const BannerRoute = require("./server/banner/banner.route");
app.use("/banner", BannerRoute);

const LoginRoute = require("./server/login/login.route");
app.use("/login", LoginRoute);

const CoinPlanRoute = require("./server/coinPlan/coinPlan.route");
app.use("/coinPlan", CoinPlanRoute);

const CoinSellRoute = require("./server/coinSell/coinSell.route");
app.use("/coinSell", CoinSellRoute);

const FollowRoute = require("./server/follow/follow.route");
app.use("/follow", FollowRoute);

const PostRoute = require("./server/post/post.route");
app.use("/post", PostRoute);

const GiftRoute = require("./server/gift/gift.route");
app.use("/gift", GiftRoute);

const EmojiRoute = require("./server/emoji/emoji.route");
app.use("/emoji", EmojiRoute);

const UserGiftRoute = require("./server/userGift/userGift.route");
app.use("/userGift", UserGiftRoute);

const LikeRoute = require("./server/like/like.route");
app.use("/like", LikeRoute);


const ChatTopicRoute = require("./server/chatTopic/chatTopic.route");
app.use("/chatTopic", ChatTopicRoute);

const ChatRoute = require("./server/chat/chat.route");
app.use("/chat", ChatRoute);

const LiveUserRoute = require("./server/liveUser/liveUser.route");
app.use("/liveUSer", LiveUserRoute);

const WithdrawRequestRoute = require("./server/withDrawRequest/withDrawRequest.route");
app.use("/withdrawRequest", WithdrawRequestRoute);

const WithdrawRoute = require("./server/withdraw/withdraw.route");
app.use("/withdraw", WithdrawRoute);

const HistoryRoute = require("./server/history/history.route");
app.use("/history", HistoryRoute);

const VerificationRoute = require("./server/verification/verification.route");
app.use("/verification", VerificationRoute);

const StoryRoute = require("./server/story/story.route");
app.use("/story", StoryRoute);

const MessageRequestRoute = require("./server/messageRequest/messageRequest.route");
app.use("/messageRequest", MessageRequestRoute);

const PKBattleRoute = require("./server/pkBattle/pkBattle.route");
app.use("/pkBattle", PKBattleRoute);

const MusicRoute = require("./server/music/music.route");
app.use("/music", MusicRoute);

const FamilyRoute = require("./server/family/family.route");
app.use("/family", FamilyRoute);

const RankingRoute = require("./server/ranking/ranking.route");
app.use("/ranking", RankingRoute);


const WalletRoute = require("./server/wallet/wallet.route");
app.use("/wallet", WalletRoute);

const VipPlanRoute = require("./server/vipPlan/vipplan.route");
app.use("/vipPlan", VipPlanRoute);

const RewardRoute = require("./server/reward/reward.route");
app.use("/reward", RewardRoute);

const MonthlyCardRoute = require("./server/monthlyCard/monthlyCard.route");
app.use("/monthlyCard", MonthlyCardRoute);

const CouponRoute = require("./server/coupon/coupon.route");
app.use("/coupon", CouponRoute);

const RelationshipRoute = require("./server/relationship/relationship.route");
app.use("/relationship", RelationshipRoute);

const RoomTaskRoute = require("./server/roomTask/roomTask.route");
app.use("/roomTask", RoomTaskRoute);

const IntimacyBondRoute = require("./server/intimacyBond/intimacyBond.route");
app.use("/intimacyBond", IntimacyBondRoute);


const CommentRoute = require("./server/comment/comment.route");
app.use("/comment", CommentRoute);

const ReportRoute = require("./server/report/report.route");
app.use("/report", ReportRoute);

const BlockRoute = require("./server/block/block.route");
app.use("/block", BlockRoute);

const RedeemRoute = require("./server/redeem/redeem.route");
app.use("/redeem", RedeemRoute);

const NotificationRoute = require("./server/notification/notification.route");
app.use("/notification", NotificationRoute);

const DiamondRequestRoute = require("./server/diamondRequest/diamondRequest.route");
app.use("/diamondRequest", DiamondRequestRoute);

const AppAdminRoute = require("./server/appAdmin/appAdmin.route");
app.use("/appAdmin", AppAdminRoute);

const AppAgentRoute = require("./server/appAgent/appAgent.route");
app.use("/appAgent", AppAgentRoute);

const VipBadgeRoute = require("./server/vipBadge/vipBadge.route");
app.use("/vipBadge", VipBadgeRoute);

const YouTubeRoute = require("./server/youtube/youtube.route");
app.use("/youtube", YouTubeRoute);

const AppAssetRoute = require("./server/appAsset/appAsset.route");
app.use("/appAssets", AppAssetRoute);

module.exports = app;
