import 'dart:developer';

class ApiUrl {
  static const userLocationURL = "http://ip-api.com/json";
}

class Constant {
  ///////////// API //////////

  static const BASE_URL = "https://api.chatallucan.com/";
  static const SECRET_KEY = "chatallucan_secret_key_2026";

  static const settingUrl = "setting";
  static const countryUrl = "flag";
  static const userLogin = "user/login";
  static const sendEmailOtp = "user/sendEmailOtp";
  static const verifyEmailOtp = "user/verifyEmailOtp";
  static const userSignup = "user/signup";
  static const bannerUrl = "banner";
  static const coinsPlanUrl = "coinPlan/appPlan";
  static const liveUser = "liveUser";

  static const followListUrl = "follow/showFriends";
  static const followRequestUrl = "follow/request";
  static const userProfileUrl = "user/profile";
  static const createPostUrl = "post";
  static const getPostUrl = "post";
  static const getSinglePostUrl = "post/postById";
  static const sendLike = "like";
  static const getGiftUrl = 'gift';
  static const sendGiftUrl = "userGift";
  static const postReport = "report";
  static const blockRequest = "block";
  static const blockUserList = "block";
  static const createComment = "comment";
  static const showComment = "comment";
  static const editProfile = "/user";

  static const userThumbListUrl = "liveUser/liveHostList";
  static const createChatTopicUrl = "chatTopic/createRoom";

  static const chatThumbListUrl = "chatTopic/chatList";
  static const oldChatUri = "chat/getOldChat";

  static const makeCallUri = "history/makeCall";

  static const sendChatFileUrl = "chat/createChat";

  static const deletePost = "post";

  // static const withdrawalUri = "redeem";
  static const getWithdrawalUri = "withdraw";
  static const withdrawRequest = "withdrawRequest";
  static const getWithdrawList = "withdrawRequest";
  static const updateFCMUri = "notification/updateFCM";
  static const liveEndHistoryUri = "liveUser/afterLiveHistory";
  static const notificationUri = "notification";

  static const deleteNotification = "notification";
  static const successPurchaseUri = "coinPlan/createHistory";
  static const fakeGift = "userFake/fakeUserCutCoin";
  static const deleteAccount = "/user/deleteUserAccount";
  static const musicUpload = "music/upload";
  static const musicList = "music/list";
  static const musicDelete = "music";
  
  static const walletStats = "wallet/stats";
  static const exchangeDiamonds = "wallet/exchange";
  static const withdrawDiamonds = "wallet/withdraw";
  static const getVerifiedAgents = "admin/getVerifiedAgents";
  
  static const createDiamondRequest = "diamondRequest/create";
  static const listDiamondRequests = "diamondRequest/list";
  static const approveDiamondRequest = "diamondRequest/approve";
  static const rejectDiamondRequest = "diamondRequest/reject";

  static const familyCreate = "family/create";
  static const familyMy = "family/my";
  static const familyAll = "family/all";
  static const familyJoin = "family/join";
  static const getRanking = "ranking";
  static const vipPlanList = "vipPlan/all";
  static const purchaseVipUrl = "user/purchaseVip";

  static String getDomainFromURL(String url) {
    final uri = Uri.parse(url);
    String host = uri.host;
    if (host.startsWith("www.")) {
      return host.substring(4);
    }
    log("object::::::host uri:::$host");
    return host;
  }

  static String resolveImage(String? url) {
    if (url == null || url.isEmpty) return "";
    if (url.startsWith('http')) return url;
    final base = Constant.BASE_URL;
    if (base.endsWith('/') && url.startsWith('/')) {
      return base.substring(0, base.length - 1) + url;
    } else if (!base.endsWith('/') && !url.startsWith('/')) {
      return '$base/$url';
    } else {
      return base + url;
    }
  }
}
