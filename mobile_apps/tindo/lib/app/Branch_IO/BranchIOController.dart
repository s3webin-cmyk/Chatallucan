import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_branch_sdk/flutter_branch_sdk.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/views/BranchIOProstScreen.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/second_user_profile.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/user_profile_view.dart';
import 'package:chat_all_u_can/app/services/deep_link_room_service.dart';
import 'package:share_plus/share_plus.dart';

class BranchIOController extends GetxController {
  final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();
  BranchContentMetaData metadata = BranchContentMetaData();
  BranchUniversalObject? buo;
  BranchLinkProperties lp = BranchLinkProperties();
  BranchEvent? eventStandard;
  BranchEvent? eventCustom;

  StreamSubscription<Map>? streamSubscription;
  StreamController<String> controllerData = StreamController<String>();
  StreamController<String> controllerInitSession = StreamController<String>();
  RxString imageURL = ''.obs;
//To Setup Data For Generation Of Deep Link

  void listenDynamicLinks() async {
    await streamSubscription?.cancel();
    streamSubscription = FlutterBranchSdk.initSession().listen((data) {
      log('listenDynamicLinks - DeepLink Data: $data');
      if (!controllerData.isClosed) {
        controllerData.sink.add(data.toString());
      }
      handleBranchLinkData(data);
    }, onError: (error) {
      log('InitSesseion error: ${error.toString()}');
    });
  }

  /// Handles parsed Branch deep-link payload cleanly without nested Get.to lambdas
  /// and routes live-room links through DeepLinkRoomService (age + entry verification).
  Future<void> handleBranchLinkData(
    Map<dynamic, dynamic> data, {
    Future<void> Function(String roomId)? roomJoiner,
  }) async {
    if (data['+clicked_branch_link'] != true) return;

    final shareType = (data['shareType'] ?? '').toString().trim();
    log('------------------------------------Link clicked----$shareType------------------------------------------');
    branchIOVisit.value = true;

    if (shareType == "1") {
      final targetUserId = (data['UserID'] ?? data['userId'] ?? '').toString().trim();
      if (targetUserId.isEmpty) return;
      if (targetUserId == userID) {
        Get.to(() => const UserProfileView());
      } else {
        Get.to(() => SecondUserProfileView(userID: targetUserId));
      }
      log('Custom string: $shareType');
      log('Custom number: $targetUserId');
    } else if (shareType == "2") {
      final targetUserId = (data['userId'] ?? '').toString().trim();
      final postId = (data['postId'] ?? '').toString().trim();
      if (targetUserId.isEmpty || postId.isEmpty) return;
      log('Custom string: $shareType');
      log('Custom number: $targetUserId');
      log('Custom number: $postId');
      log('------------------------------------------------------------------------------------------------');
      Get.offAll(() => GetSinglePostScreen(
            secounduserID: targetUserId,
            postID: postId,
          ));
    } else if (shareType == "3") {
      final roomId = (data['liveStrimingid'] ??
              data['liveStreamingId'] ??
              data['mongoId'] ??
              '')
          .toString()
          .trim();
      if (roomId.isEmpty) return;
      final joiner = roomJoiner ?? DeepLinkRoomService.joinLiveRoomById;
      await joiner(roomId);
    }
  }

  @override
  void onClose() {
    streamSubscription?.cancel();
    if (!controllerData.isClosed) controllerData.close();
    if (!controllerInitSession.isClosed) controllerInitSession.close();
    super.onClose();
  }

  //// ====== ShareType ====== \\\\
  //// ====== 1=Profile,2=Post,3=LiveStriminiUser ====== \\\\
  void initDeepLinkDataProfile(
      {required int shareType, required String profileUserID}) {
    metadata = BranchContentMetaData()
      ..addCustomMetadata("shareType", shareType)
      ..addCustomMetadata('UserID', profileUserID);

    buo = BranchUniversalObject(
        canonicalIdentifier: 'flutter/branch',
        canonicalUrl: 'https://chatallucan.com',
        title: 'Chat All U Can',
        imageUrl: imageURL.value,
        contentDescription: 'Share Profile',
        contentMetadata: metadata,
        keywords: ['Chat All U Can', 'Branding', 'Profile'],
        publiclyIndex: true,
        locallyIndex: true,
        expirationDateInMilliSec: DateTime.now()
            .add(const Duration(days: 365))
            .millisecondsSinceEpoch);

    lp = BranchLinkProperties(
        channel: 'facebook',
        feature: 'sharing',
        stage: 'new share',
        campaign: 'campaign',
        tags: ['one', 'two', 'three'])
      ..addControlParam('\$uri_redirect_mode', '1')
      ..addControlParam('\$ios_nativelink', true)
      ..addControlParam('\$match_duration', 7200)
      ..addControlParam('\$always_deeplink', true)
      ..addControlParam('\$android_redirect_timeout', 750)
      ..addControlParam('referring_user_id', 'user_id');

    eventStandard = BranchEvent.standardEvent(BranchStandardEvent.ADD_TO_CART)
      //--optional Event data
      ..transactionID = '12344555'
      ..currency = BranchCurrencyType.BRL
      ..revenue = 1.5
      ..shipping = 10.2
      ..tax = 12.3
      ..coupon = 'test_coupon'
      ..affiliation = 'test_affiliation'
      ..eventDescription = 'Event_description'
      ..searchQuery = 'item 123'
      ..adType = BranchEventAdType.BANNER
      ..addCustomData(
          'Custom_Event_Property_Key1', 'Custom_Event_Property_val1')
      ..addCustomData(
          'Custom_Event_Property_Key2', 'Custom_Event_Property_val2');

    eventCustom = BranchEvent.customEvent('Custom_event')
      ..addCustomData(
          'Custom_Event_Property_Key1', 'Custom_Event_Property_val1')
      ..addCustomData(
          'Custom_Event_Property_Key2', 'Custom_Event_Property_val2');
  }

  void initDeepLinkDataLiveStriming({
    required int shareType,
    required String token,
    required String liveuserid,
    required String channelName,
    required String liveStrimingid,
    required String liveusername,
    required String liveuserimage,
    required String mongoId,
    required String diamond,
  }) {
    metadata = BranchContentMetaData()
      ..addCustomMetadata("shareType", shareType)
      ..addCustomMetadata("token", token)
      ..addCustomMetadata("liveuserid", liveuserid)
      ..addCustomMetadata("channelName", channelName)
      ..addCustomMetadata("liveStrimingid", liveStrimingid)
      ..addCustomMetadata("liveusername", liveusername)
      ..addCustomMetadata("liveuserimage", liveuserimage)
      ..addCustomMetadata("mongoId", mongoId)
      ..addCustomMetadata("diamond", diamond);
    buo = BranchUniversalObject(
        canonicalIdentifier: 'flutter/branch',
        canonicalUrl: 'https://chatallucan.com',
        title: 'Chat All U Can',
        imageUrl: imageURL.value,
        contentDescription: 'Share Live Stream',
        contentMetadata: metadata,
        keywords: ['Chat All U Can', 'Live', 'Streaming'],
        publiclyIndex: true,
        locallyIndex: true,
        expirationDateInMilliSec: DateTime.now()
            .add(const Duration(days: 365))
            .millisecondsSinceEpoch);

    lp = BranchLinkProperties(
        channel: 'facebook',
        feature: 'sharing',
        stage: 'new share',
        campaign: 'campaign',
        tags: ['one', 'two', 'three'])
      ..addControlParam('\$uri_redirect_mode', '1')
      ..addControlParam('\$ios_nativelink', true)
      ..addControlParam('\$match_duration', 7200)
      ..addControlParam('\$always_deeplink', true)
      ..addControlParam('\$android_redirect_timeout', 750)
      ..addControlParam('referring_user_id', 'user_id');

    eventStandard = BranchEvent.standardEvent(BranchStandardEvent.ADD_TO_CART)
      //--optional Event data
      ..transactionID = '12344555'
      ..currency = BranchCurrencyType.BRL
      ..revenue = 1.5
      ..shipping = 10.2
      ..tax = 12.3
      ..coupon = 'test_coupon'
      ..affiliation = 'test_affiliation'
      ..eventDescription = 'Event_description'
      ..searchQuery = 'item 123'
      ..adType = BranchEventAdType.BANNER
      ..addCustomData(
          'Custom_Event_Property_Key1', 'Custom_Event_Property_val1')
      ..addCustomData(
          'Custom_Event_Property_Key2', 'Custom_Event_Property_val2');

    eventCustom = BranchEvent.customEvent('Custom_event')
      ..addCustomData(
          'Custom_Event_Property_Key1', 'Custom_Event_Property_val1')
      ..addCustomData(
          'Custom_Event_Property_Key2', 'Custom_Event_Property_val2');
  }

  void initDeepLinkDataPost(
      {required int shareType,
      required String userId,
      required String postId}) {
    metadata = BranchContentMetaData()
      ..addCustomMetadata("shareType", shareType)
      ..addCustomMetadata("userId", userId)
      ..addCustomMetadata("postId", postId);

    buo = BranchUniversalObject(
        canonicalIdentifier: 'flutter/branch',
        canonicalUrl: 'https://chatallucan.com',
        title: 'Chat All U Can',
        imageUrl: imageURL.value,
        contentDescription: 'Share Post',
        contentMetadata: metadata,
        keywords: ['Chat All U Can', 'Branding', 'Social'],
        publiclyIndex: true,
        locallyIndex: true,
        expirationDateInMilliSec: DateTime.now()
            .add(const Duration(days: 365))
            .millisecondsSinceEpoch);

    lp = BranchLinkProperties(
        channel: 'facebook',
        feature: 'sharing',
        stage: 'new share',
        campaign: 'campaign',
        tags: ['one', 'two', 'three'])
      ..addControlParam('\$uri_redirect_mode', '1')
      ..addControlParam('\$ios_nativelink', true)
      ..addControlParam('\$match_duration', 7200)
      ..addControlParam('\$always_deeplink', true)
      ..addControlParam('\$android_redirect_timeout', 750)
      ..addControlParam('referring_user_id', 'user_id');

    eventStandard = BranchEvent.standardEvent(BranchStandardEvent.ADD_TO_CART)
      //--optional Event data
      ..transactionID = '12344555'
      ..currency = BranchCurrencyType.BRL
      ..revenue = 1.5
      ..shipping = 10.2
      ..tax = 12.3
      ..coupon = 'test_coupon'
      ..affiliation = 'test_affiliation'
      ..eventDescription = 'Event_description'
      ..searchQuery = 'item 123'
      ..adType = BranchEventAdType.BANNER
      ..addCustomData(
          'Custom_Event_Property_Key1', 'Custom_Event_Property_val1')
      ..addCustomData(
          'Custom_Event_Property_Key2', 'Custom_Event_Property_val2');

    eventCustom = BranchEvent.customEvent('Custom_event')
      ..addCustomData(
          'Custom_Event_Property_Key1', 'Custom_Event_Property_val1')
      ..addCustomData(
          'Custom_Event_Property_Key2', 'Custom_Event_Property_val2');
  }

  void generateLink() async {
    try {
      BranchResponse response =
          await FlutterBranchSdk.getShortUrl(buo: buo!, linkProperties: lp);
      if (response.success) {
        Share.share(response.result);
      } else {
        // Fallback to basic share if Branch fails
        Share.share("Check out Chat All U Can! https://chatallucan.com");
      }
    } catch (e) {
      Share.share("Check out Chat All U Can! https://chatallucan.com");
    }
  }

  void showSnackBar({required String message, int duration = 1}) {
    final state = scaffoldMessengerKey.currentState;
    if (state == null) return;
    state.removeCurrentSnackBar();
    state.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: Duration(seconds: duration),
      ),
    );
  }
}
