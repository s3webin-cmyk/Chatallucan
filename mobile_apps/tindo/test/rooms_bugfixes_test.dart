import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'package:chat_all_u_can/app/Branch_IO/BranchIOController.dart';
import 'package:chat_all_u_can/app/WebPages/BannerWeb.dart';
import 'package:chat_all_u_can/app/WebPages/contactSupportWeb.dart';
import 'package:chat_all_u_can/app/WebPages/howToWithdrawWeb.dart';
import 'package:chat_all_u_can/app/WebPages/privacyPolicyWeb.dart';
import 'package:chat_all_u_can/app/WebPages/safe_webview_page.dart';
import 'package:chat_all_u_can/app/WebPages/termAndConditionWeb.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/Live_User_controller.dart';
import 'package:chat_all_u_can/app/modules/Splash_Screen/controllers/splash_screen_controller.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/second_user_profile.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/user_profile_view.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/LiveStreaming_controller.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/PartyController.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/AudioLiveScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/AudioStreamingScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/BlindDateListScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/LiveStreamingScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/RoomModeBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/RoomYouTubePlayerWidget.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/TruthDareAudioScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/VideoLiveScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/VideoRoomScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/YouTubeSearchBottomSheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
      return '/tmp/chatallucan_rooms_test';
    });
    const prefsChannel = MethodChannel('plugins.flutter.io/shared_preferences');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(prefsChannel, (MethodCall methodCall) async {
      if (methodCall.method == 'getAll') return <String, Object>{};
      return true;
    });
    await GetStorage.init();
  });

  setUp(() async {
    Get.reset();
    Get.testMode = false;
    userID = 'user_self_1';
    userName = 'SelfUser';
    userProfile.value = '';
    privacyPolicyLink = '';
    termAndCondition = '';
    contactSupport = '';
    howToWithdraw = '';
    await getstorage.write('isAgeVerified18', true);
  });

  group('Bug #11 - BlindDateListScreen', () {
    test('isBlindDateRoom filters real audio rooms and excludes video/fake rooms', () {
      expect(
        BlindDateListScreen.isBlindDateRoom({
          '_id': 'r1',
          'isAudioLive': true,
          'video': '',
          'isFake': false,
        }),
        isTrue,
      );
      expect(
        BlindDateListScreen.isBlindDateRoom({
          '_id': 'r2',
          'isAudioLive': true,
          'isFake': true,
        }),
        isFalse,
      );
      expect(
        BlindDateListScreen.isBlindDateRoom({
          '_id': 'r3',
          'isVideoRoom': true,
          'isAudioLive': false,
        }),
        isFalse,
      );
      expect(
        BlindDateListScreen.isBlindDateRoom({
          '_id': 'r4',
          'liveType': 'audio',
        }),
        isTrue,
      );
    });

    test('resolve helpers handle missing image and null name safely', () {
      final room = <String, dynamic>{
        'profileImage': '',
        'coverImage': null,
        'name': null,
        'roomName': '',
      };
      expect(BlindDateListScreen.resolveRoomImage(room), '');
      expect(BlindDateListScreen.resolveHostAvatar(room), '');
      expect(BlindDateListScreen.resolveHostName(room), 'Host');
      expect(BlindDateListScreen.resolveRoomTitle(room), 'Blind Pick room');
    });

    testWidgets('renders real audio rooms and taps without NoSuchMethodError', (tester) async {
      final errors = <FlutterErrorDetails>[];
      final prev = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(d);
      try {
        final pCtrl = Get.put(PartyController(), permanent: true);
        await tester.pump(const Duration(milliseconds: 50));
        pCtrl.isLoading.value = false;
        pCtrl.liveUsers.assignAll([
          {
            '_id': 'audio_room_1',
            'liveStreamingId': 'audio_room_1',
            'userId': 'user_self_1',
            'name': null,
            'roomName': null,
            'profileImage': '',
            'coverImage': '',
            'video': '',
            'token': '',
            'channel': 'chan_1',
            'isAudioLive': true,
            'isFake': false,
          }
        ]);

        await tester.pumpWidget(const GetMaterialApp(home: BlindDateListScreen()));
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Blind Pick room'), findsOneWidget);
        expect(find.text('Host'), findsOneWidget);

        await tester.tap(find.text('Live'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpWidget(const GetMaterialApp(home: SizedBox.shrink()));
        await tester.pump(const Duration(seconds: 5));
        expect(errors, isEmpty);
      } finally {
        FlutterError.onError = prev;
      }
    });
  });

  group('Bug #12 - BranchIOController deep links', () {
    testWidgets('unwraps nested Get.to lambdas for self and other profiles', (tester) async {
      final controller = Get.put(BranchIOController());
      await tester.pumpWidget(
        const GetMaterialApp(home: Scaffold(body: Text('Root'))),
      );

      await controller.handleBranchLinkData({
        '+clicked_branch_link': true,
        'shareType': '1',
        'UserID': 'user_self_1',
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(UserProfileView), findsOneWidget);

      await controller.handleBranchLinkData({
        '+clicked_branch_link': true,
        'shareType': '1',
        'UserID': 'other_user_99',
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SecondUserProfileView), findsOneWidget);
      await tester.pumpWidget(const GetMaterialApp(home: SizedBox.shrink()));
      await tester.pump(const Duration(milliseconds: 100));
    });

    test('routes shareType 3 through DeepLinkRoomService roomJoiner', () async {
      final controller = Get.put(BranchIOController());
      String? joinedRoomId;
      await controller.handleBranchLinkData(
        {
          '+clicked_branch_link': true,
          'shareType': '3',
          'liveStrimingid': 'room_deep_42',
        },
        roomJoiner: (roomId) async {
          joinedRoomId = roomId;
        },
      );
      expect(joinedRoomId, 'room_deep_42');
    });
  });

  group('Bug #14 - TruthDare gift parser & RoomModeBottomSheet', () {
    test('parseTruthDareGiftPayload supports both Map and List payloads safely', () {
      final fromMap = TruthDareAudioScreen.parseTruthDareGiftPayload({
        'userId': 'u1',
        'userName': 'Alex',
        'giftImage': 'img/rose.png',
      });
      expect(fromMap, isNotNull);
      expect(fromMap!['senderUserName'], 'Alex');
      expect(fromMap['senderUserId'], 'u1');
      expect(fromMap['giftImage'], 'img/rose.png');
      expect(fromMap['coin'], 0);

      final fromList = TruthDareAudioScreen.parseTruthDareGiftPayload([
        {
          'coin': '25',
          'count': '2',
          'senderUserName': 'Bob',
          'senderUserId': 'u2',
          'gift': {'image': 'img/crown.png'},
        },
        {'_id': 'u2', 'name': 'Bob'},
        {},
      ]);
      expect(fromList, isNotNull);
      expect(fromList!['coin'], 25);
      expect(fromList['count'], 2);
      expect(fromList['totalDiamonds'], 50);
      expect(fromList['giftImage'], 'img/crown.png');

      expect(TruthDareAudioScreen.parseTruthDareGiftPayload(null), isNull);
      expect(TruthDareAudioScreen.parseTruthDareGiftPayload([]), isNull);
    });

    testWidgets('RoomModeBottomSheet switches to TruthDare via replacement without throwing', (tester) async {
      String? switchedTo;
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  Get.bottomSheet(
                    RoomModeBottomSheet(
                      token: '',
                      channelName: 'ch1',
                      mongoID: 'm1',
                      clientRole: ClientRoleType.clientRoleBroadcaster,
                      liveRoomId: 'r1',
                      liveHostId: 'user_self_1',
                      onSwitchMode: (m) => switchedTo = m,
                    ),
                  );
                },
                child: const Text('OpenModes'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('OpenModes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('Truth & Dare'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 500));
      expect(switchedTo, 'truthDare');
      expect(
        find.byType(TruthDareAudioScreen, skipOffstage: false),
        findsOneWidget,
      );
      await tester.pumpWidget(const GetMaterialApp(home: SizedBox.shrink()));
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('Bug #22 & #29 - inviteSeat userId guard & PK key alignment', () {
    test('AudioLiveScreen.isInviteForCurrentUser filters room-wide inviteSeat', () {
      expect(
        AudioLiveScreen.isInviteForCurrentUser({'userId': 'user_self_1', 'name': 'Host'}, 'user_self_1'),
        isTrue,
      );
      expect(
        AudioLiveScreen.isInviteForCurrentUser({'userId': 'other_user', 'name': 'Host'}, 'user_self_1'),
        isFalse,
      );
      expect(
        AudioLiveScreen.isInviteForCurrentUser({'name': 'Host'}, 'user_self_1'),
        isFalse,
      );
    });

    test('PK score & punishment parsers accept both legacy and backend keys', () {
      final legacy = AudioLiveScreen.parsePkScoreUpdate({'hostAScore': 120, 'hostBScore': 80});
      expect(legacy['score1'], 120);
      expect(legacy['score2'], 80);

      final backend = AudioLiveScreen.parsePkScoreUpdate({'score1': '300', 'score2': 150});
      expect(backend['score1'], 300);
      expect(backend['score2'], 150);

      expect(AudioLiveScreen.parsePkPunishment({'punishment': 'Sing a song'}), 'Sing a song');
      expect(AudioLiveScreen.parsePkPunishment({'dareText': 'Do 10 pushups'}), 'Do 10 pushups');
    });
  });

  group('Bug #27 & #28 - Socket safety, disposal & controller timer cleanup', () {
    test('AppVariable socket getters do not throw LateInitializationError', () {
      expect(() => socket.connected, returnsNormally);
      expect(() => liveSocket.connected, returnsNormally);
      expect(() => liveStreamingSocket.connected, returnsNormally);
    });

    test('LiveUsercontroller cancels periodic timer in onClose', () {
      Get.put(LiveUsercontroller());
      expect(Get.isRegistered<LiveUsercontroller>(), isTrue);
      Get.delete<LiveUsercontroller>();
      expect(Get.isRegistered<LiveUsercontroller>(), isFalse);
    });

    test('LiveStreamingController handles null gift service gracefully', () async {
      final ctrl = LiveStreamingController();
      expect(ctrl.getGiftList, isEmpty);
      ctrl.dispose();
    });

    test('SplashScreenController handles missing user gracefully', () {
      final ctrl = SplashScreenController();
      expect(() => ctrl.ensureGlobalSocketConnected(), returnsNormally);
      ctrl.dispose();
    });

    testWidgets('Live screens mount and dispose early without LateInitializationError', (tester) async {
      final errors = <FlutterErrorDetails>[];
      final prev = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(d);
      try {
        for (final screen in <Widget>[
          const AudioLiveScreen(
            token: '',
            liveRoomId: 'r_audio',
            clientRole: ClientRoleType.clientRoleBroadcaster,
            channelName: 'ch_audio',
            liveHostId: 'user_self_1',
            mongoID: 'm_audio',
          ),
          const VideoRoomScreen(
            token: '',
            liveRoomId: 'r_vid',
            clientRole: ClientRoleType.clientRoleBroadcaster,
            channelName: 'ch_vid',
            liveHostId: 'user_self_1',
            mongoID: 'm_vid',
          ),
          const AudioStreamingScreen(
            token: '',
            channelName: 'ch_as',
            liveUserId: 'user_self_1',
            clientRole: ClientRoleType.clientRoleBroadcaster,
            liveStreamingId: 'r_as',
            liveUserName: 'Host',
            liveUserImage: '',
            mongoId: 'm_as',
            userCoin: '0',
            followStatus: 'false',
          ),
          const VideoLiveScreen(
            token: '',
            liveRoomId: 'r_vl',
            clientRole: ClientRoleType.clientRoleBroadcaster,
            channelName: 'ch_vl',
            liveHostId: 'user_self_1',
            mongoID: 'm_vl',
          ),
          const LiveStreamingScreen(
            token: '',
            channelName: 'ch_ls',
            liveUserId: 'user_self_1',
            clientRole: ClientRoleType.clientRoleBroadcaster,
            liveStreamingId: 'r_ls',
            liveUserName: 'Host',
            liveUserImage: '',
            mongoId: 'm_ls',
            userCoin: '0',
            followStatus: 'false',
            isMultiLive: false,
          ),
          const TruthDareAudioScreen(
            token: '',
            liveRoomId: 'r_td',
            clientRole: ClientRoleType.clientRoleBroadcaster,
            channelName: 'ch_td',
            liveHostId: 'user_self_1',
            mongoID: 'm_td',
          ),
        ]) {
          await tester.pumpWidget(GetMaterialApp(home: screen));
          await tester.pump(const Duration(milliseconds: 50));
          await tester.pumpWidget(const GetMaterialApp(home: SizedBox.shrink()));
          await tester.pump(const Duration(seconds: 5));
        }
        await tester.pump(const Duration(seconds: 5));
        if (Get.isRegistered<LiveUsercontroller>()) {
          await Get.delete<LiveUsercontroller>(force: true);
        }
        Get.reset();
        final nonImageErrors = errors
            .where((e) => e.exception is! NetworkImageLoadException)
            .toList();
        expect(nonImageErrors, isEmpty);
      } finally {
        FlutterError.onError = prev;
      }
    });
  });

  group('Bug #36 - YouTube sanitizer & mounted guards', () {
    test('RoomYouTubePlayerWidget.sanitizeVideoId extracts ID from all YouTube URL forms', () {
      expect(
        RoomYouTubePlayerWidget.sanitizeVideoId('https://www.youtube-nocookie.com/embed/dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
      expect(
        RoomYouTubePlayerWidget.sanitizeVideoId('https://www.youtube.com/watch?feature=share&v=dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
      expect(
        RoomYouTubePlayerWidget.sanitizeVideoId('https://youtu.be/dQw4w9WgXcQ?si=abc'),
        'dQw4w9WgXcQ',
      );
      expect(
        RoomYouTubePlayerWidget.sanitizeVideoId('https://youtube.com/shorts/dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
      expect(
        RoomYouTubePlayerWidget.sanitizeVideoId('dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
    });

    testWidgets('YouTubeSearchBottomSheet disposes safely while search is pending', (tester) async {
      final errors = <FlutterErrorDetails>[];
      final prev = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(d);
      try {
        await tester.pumpWidget(
          GetMaterialApp(
            home: Scaffold(
              body: YouTubeSearchBottomSheet(
                onVideoSelected: (_, __, ___, ____) {},
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpWidget(const GetMaterialApp(home: SizedBox.shrink()));
        await tester.pump(const Duration(milliseconds: 100));
        expect(errors, isEmpty);
      } finally {
        FlutterError.onError = prev;
      }
    });
  });

  group('Bug #39 - WebPages URL validation & AppBar fallback', () {
    test('SafeWebViewPage.isValidWebUrl accepts only valid http/https URLs', () {
      expect(SafeWebViewPage.isValidWebUrl(''), isFalse);
      expect(SafeWebViewPage.isValidWebUrl('   '), isFalse);
      expect(SafeWebViewPage.isValidWebUrl('null'), isFalse);
      expect(SafeWebViewPage.isValidWebUrl('javascript:alert(1)'), isFalse);
      expect(SafeWebViewPage.isValidWebUrl('https://chatallucan.com/privacy'), isTrue);
      expect(SafeWebViewPage.isValidWebUrl('http://example.com'), isTrue);
    });

    testWidgets('WebPages render AppBar and safe fallback when URLs are empty', (tester) async {
      for (final page in const <Widget>[
        PrivacyPolicyWeb(),
        TermAndConditionweb(),
        ContactSupportWeb(),
        HowToWithdrawWeb(),
        BannerWeb(uri: ''),
      ]) {
        await tester.pumpWidget(MaterialApp(home: page));
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.text('Go Back'), findsOneWidget);
      }
    });
  });
}
