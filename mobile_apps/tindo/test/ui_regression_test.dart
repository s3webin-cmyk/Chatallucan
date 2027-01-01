import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:chat_all_u_can/app/API_Models/createchat_topic_model.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/Coins/views/MyWalletView.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/global_room_manager.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/controllers/show_post_controller.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/views/show_post_view.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/FramesStoreView.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/VipCenterView.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/CoustomeWidget/room_invite_card.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/LuxuryGiftSheet.dart';
import 'package:chat_all_u_can/app/services/deep_link_room_service.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/PartyController.dart';
import 'package:chat_all_u_can/app/modules/home/views/VideoChatPanelView.dart';
import 'package:chat_all_u_can/app/custom/AvatarFrameWidget.dart';
import 'package:chat_all_u_can/app/modules/story/controllers/story_controller.dart';
import 'package:chat_all_u_can/app/modules/story/views/InstagramStoryTray.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/LiveRoomSwipeViewer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
      return '/tmp/chatallucan_test';
    });
    const prefsChannel = MethodChannel('plugins.flutter.io/shared_preferences');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(prefsChannel, (MethodCall methodCall) async {
      if (methodCall.method == 'getAll') return <String, Object>{};
      return true;
    });
    await GetStorage.init();
    userID = '6a38e270ddc99dfbc63c2dfd';
    userName = 'TestUser';
    userVipLevel.value = 1;
    userCoins.value = 5000;
  });

  setUp(() {
    Get.reset();
    Get.testMode = true;
  });

  testWidgets('FramesStoreView renders without UserProfileController pre-registered', (tester) async {
    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d);
    try {
      await tester.pumpWidget(
        const GetMaterialApp(home: FramesStoreView()),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Dress Up & Store'), findsOneWidget);
      expect(find.text('Avatar Frames'), findsOneWidget);
      expect(errors, isEmpty);
    } finally {
      FlutterError.onError = prev;
    }
  });

  testWidgets('VipCenterView renders without UserProfileController pre-registered', (tester) async {
    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d);
    try {
      await tester.pumpWidget(
        const GetMaterialApp(home: VipCenterView()),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('VIP Center'), findsOneWidget);
      expect(errors, isEmpty);
    } finally {
      FlutterError.onError = prev;
    }
  });

  testWidgets('MyWalletView renders VIP Coins without GetX Obx error', (tester) async {
    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d);
    try {
      await tester.pumpWidget(
        const GetMaterialApp(home: MyWalletView()),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Wallet'), findsOneWidget);
      expect(find.text('VIP Coins'), findsOneWidget);
      expect(errors, isEmpty);
    } finally {
      FlutterError.onError = prev;
    }
  });

  testWidgets('ShowPostView lays out feed posts without unbounded RenderFlex error', (tester) async {
    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d);
    try {
      final ctrl = Get.put(ShowPostController(), permanent: true);
      ctrl.isLoding.value = false;
      ctrl.notData.value = false;
      final fakePosts = [
        {
          '_id': 'post_1',
          'userId': 'other_user',
          'name': 'VeryLongUserNameThatMustTruncateCleanlyWithoutOverflowOrUnboundedFlexCrash',
          'profileImage': '',
          'postImage': 'https://example.com/photo.jpg',
          'video': null,
          'isLive': false,
          'isLike': false,
          'like': 12,
          'comment': 2,
          'description': 'Hello world post!',
          'createdAt': '2026-12-26T17:00:00.000Z',
          'totalViews': 100,
        }
      ];
      ctrl.postData = fakePosts;
      ctrl.typeSpecificData[0] = fakePosts;

      await tester.pumpWidget(
        const GetMaterialApp(
          home: Scaffold(
            body: ShowPostView(hideAppBar: true, postType: 0),
          ),
        ),
      );
      // Force post-loaded state even if ShowPostView.initState started async fetch
      ctrl.isLoding.value = false;
      ctrl.notData.value = false;
      ctrl.postData = fakePosts;
      ctrl.typeSpecificData[0] = fakePosts;
      ctrl.update();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('12 likes'), findsOneWidget);
      expect(find.text('View all 2 comments'), findsOneWidget);
      expect(errors, isEmpty);
    } finally {
      FlutterError.onError = prev;
    }
  });

  testWidgets('GlobalRoomManager.exitRoomToApp returns cleanly to root route without popping app', (tester) async {
    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d);
    try {
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  Get.to(() => Scaffold(
                        body: Builder(
                          builder: (roomCtx) => ElevatedButton(
                            onPressed: () {
                              globalRoomManager.exitRoomToApp(context: roomCtx);
                              globalRoomManager.exitRoomToApp(context: roomCtx);
                            },
                            child: const Text('ExitRoom'),
                          ),
                        ),
                      ));
                },
                child: const Text('OpenRoom'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('OpenRoom'));
      await tester.pumpAndSettle();
      expect(find.text('ExitRoom'), findsOneWidget);

      await tester.tap(find.text('ExitRoom'));
      await tester.pumpAndSettle();
      expect(find.text('OpenRoom'), findsOneWidget);
      expect(errors, isEmpty);
    } finally {
      FlutterError.onError = prev;
    }
  });

  test('CreateChatTopicModel handles String status cleanly without type cast error', () {
    final model = CreateChatTopicModel.fromJson({
      'status': 'true',
      'message': 'Success',
      'chatTopic': {'_id': 'topic_123'},
    });
    expect(model.status, isTrue);
    expect(model.chatTopic?.id, 'topic_123');
  });

  testWidgets('RoomInviteBoxCard hides raw URL and keeps extracted roomId intact', (tester) async {
    const raw = '🎉 Join hey!come and lets chat\'s live room!\n👉 https://api.chatallucan.com/live/6b278cee353c32a884f0faab';
    expect(DeepLinkRoomService.extractRoomId(raw), '6b278cee353c32a884f0faab');
    expect(DeepLinkRoomService.formatRoomInviteDisplayText(raw).contains('https://'), isFalse);

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: RoomInviteBoxCard(rawMessage: raw)),
    ));
    expect(find.text('Live Room Invitation'), findsOneWidget);
    expect(find.text('Join Room'), findsOneWidget);
    expect(find.textContaining('https://'), findsNothing);
  });

  test('LuxuryGiftModel enforces 10..3000 diamond range and 4-currency PK equivalence', () {
    expect(LuxuryGiftModel.clampDiamond(5), 10);
    expect(LuxuryGiftModel.clampDiamond(50000), 3000);
    final gift = LuxuryGiftModel(id: 'g1', name: 'Test', diamondPrice: 200, image: '');
    expect(gift.costInCurrency('diamond', 1), 200);
    expect(gift.costInCurrency('coin', 1), 200);
    expect(gift.costInCurrency('vipCoin', 1), 20);
    expect(gift.costInCurrency('vipStar', 1), 2);
    expect(gift.diamondEquivalentFor('vipCoin', 1), 200);
    expect(gift.diamondEquivalentFor('vipStar', 1), 200);
  });

  test('isAnimatedMediaUrl recognizes GIF and WebP with query params', () {
    expect(isAnimatedMediaUrl('https://api.chatallucan.com/storage/123_avatar.gif?t=999'), isTrue);
    expect(isAnimatedMediaUrl('https://api.chatallucan.com/storage/frame.WEBP'), isTrue);
    expect(isAnimatedMediaUrl('https://api.chatallucan.com/storage/photo.jpg?t=123'), isFalse);
    expect(isAnimatedMediaUrl(''), isFalse);
  });

  testWidgets('VideoChatPanelView renders video chat rooms cleanly without overflow', (tester) async {
    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d);
    try {
      Get.delete<PartyController>(force: true);
      final pCtrl = Get.put(PartyController(), permanent: true);
      // Let onInit's async fetchPartyData fail cleanly in offline test env before seeding test data
      await tester.pump(const Duration(milliseconds: 300));
      pCtrl.isLoading.value = false;
      pCtrl.liveUsers.assignAll([
        {
          '_id': 'vid_room_1',
          'userId': 'host_1',
          'name': 'Alex',
          'roomName': 'Night Cinema Hangout',
          'isVideoRoom': true,
          'mode': 'videoRoom',
          'view': [
            {'userId': 'host_1', 'isAdd': true}
          ],
        }
      ]);
      await tester.pumpWidget(const GetMaterialApp(home: VideoChatPanelView()));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Video Chat'), findsOneWidget);
      expect(find.text('Start Video Chat Room'), findsOneWidget);
      expect(find.text('Night Cinema Hangout'), findsOneWidget);
      expect(errors, isEmpty);
    } finally {
      FlutterError.onError = prev;
    }
  });

  testWidgets('AvatarFrameWidget never auto-applies frame from vipLevel or shared userProfile URL', (tester) async {
    userProfile.value = 'https://api.chatallucan.com/storage/male.png';
    await getstorage.write('currentFrame', 'frame_frost_stag');
    userVipLevel.value = 16;

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AvatarFrameWidget(
            imageUrl: 'https://api.chatallucan.com/storage/male.png',
            size: 50,
            frameId: '',
            vipLevel: 16,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));

    // Container outer box must stay at avatar size 50 (no frameScale multiplier)
    final sized = tester.widget<SizedBox>(find.byType(SizedBox).first);
    expect(sized.width, 50.0);
    expect(sized.height, 50.0);
  });

  testWidgets('InstagramStoryTray lays out story circles cleanly without errors', (tester) async {
    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d);
    try {
      Get.delete<StoryController>(force: true);
      Get.put(StoryController(), permanent: true);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: InstagramStoryTray())));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Your story'), findsOneWidget);
      expect(errors, isEmpty);
    } finally {
      FlutterError.onError = prev;
    }
  });

  testWidgets('LiveRoomSwipeViewer disables PageView swiping for audio rooms', (tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        home: LiveRoomSwipeViewer(
          rooms: [
            {
              '_id': 'audio_1',
              'liveStreamingId': 'audio_1',
              'name': 'Audio Host 1',
              'isAudioLive': true,
              'type': 2,
            },
            {
              '_id': 'audio_2',
              'liveStreamingId': 'audio_2',
              'name': 'Audio Host 2',
              'isAudioLive': true,
              'type': 2,
            },
          ],
          initialIndex: 0,
          activeRoomBuilder: (room) => Center(child: Text(room['name']?.toString() ?? '')),
        ),
      ),
    );
    final pv = tester.widget<PageView>(find.byType(PageView));
    expect(pv.physics, isA<NeverScrollableScrollPhysics>());
    expect(LiveRoomSwipeViewer.isAudioRoom({'isAudioLive': true, 'type': 2}), isTrue);
    expect(LiveRoomSwipeViewer.isAudioRoom({'isVideoRoom': true, 'type': 1}), isFalse);
  });
}
