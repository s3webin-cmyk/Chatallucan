import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'package:chat_all_u_can/app/API_Models/chat_thumblist_model.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/Messages/controllers/messages_controller.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/ChatSettingsScreen.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/CoustomeWidget/receiver_message_bubble.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/CoustomeWidget/sender_message_bubble.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/LiveVideoCall.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/controllers/CommentScreenController.dart';
import 'package:chat_all_u_can/app/modules/ads/app_ads.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/AudioLiveScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/GiftPkOverlay.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/PkRewardDialog.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/RoomMusicBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/RoomYouTubePlayerWidget.dart';
import 'package:chat_all_u_can/app/modules/messageRequest/controllers/message_request_controller.dart';
import 'package:chat_all_u_can/app/modules/messageRequest/views/message_request_view.dart';
import 'package:chat_all_u_can/app/modules/pkBattle/controllers/pk_battle_controller.dart';
import 'package:chat_all_u_can/app/modules/pkBattle/views/pk_battle_overlay.dart';
import 'package:chat_all_u_can/app/services/agora_audio_helper.dart';

String _readSource(String relativePath) {
  return File(relativePath).readAsStringSync();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (MethodCall call) async {
      return Directory.systemTemp.path;
    });
    const prefsChannel = MethodChannel('plugins.flutter.io/shared_preferences');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(prefsChannel, (MethodCall call) async {
      if (call.method == 'getAll') return <String, Object>{};
      return true;
    });
    await GetStorage.init();
  });

  setUp(() async {
    Get.reset();
    userID = 'user_alpha';
    userName = 'Alpha';
    userCoins.value = 100;
    userDiamond.value = 50;
    isMessageRequestActive = true;
    await getstorage.remove('authToken');
    await getstorage.remove('UserDiamonds');
  });

  group('High #3 & #4 - 1-on-1 Calls', () {
    test('RandomMwtching uses local socket, omits callDisconnect on accept, emits callCancel on pop', () {
      final src = _readSource('lib/app/modules/Messages/views/RandomMwtching.dart');
      expect(src, contains('io.Socket? _callSocket;'));
      expect(src, contains('setAuth'));
      expect(src, contains('setExtraHeaders'));
      expect(src, contains('_emitCancelAndDisconnect()'));
      expect(src, contains('isOutgoingCaller: true'));
      expect(src, contains('callerId: widget.callerId'));
      // On accept branch, it must NOT emit callDisconnect before Get.off(LivevideoCall)
      final acceptIdx = src.indexOf('data["accept"] == true');
      final getOffIdx = src.indexOf('Get.off(() => LivevideoCall(');
      expect(acceptIdx, greaterThan(-1));
      expect(getOffIdx, greaterThan(acceptIdx));
      expect(src.substring(acceptIdx, getOffIdx), isNot(contains('callDisconnect')));
    });

    test('LivevideoCall.shouldBillCurrentUser checks real callerId instead of callId == userID', () {
      expect(
        LivevideoCall.shouldBillCurrentUser(
          callerId: 'user_alpha',
          currentUserId: 'user_alpha',
        ),
        isTrue,
      );
      expect(
        LivevideoCall.shouldBillCurrentUser(
          callerId: 'user_beta',
          currentUserId: 'user_alpha',
        ),
        isFalse,
      );
      expect(
        LivevideoCall.shouldBillCurrentUser(
          callerId: null,
          currentUserId: 'user_alpha',
          isOutgoingCaller: true,
        ),
        isTrue,
      );
      expect(
        LivevideoCall.shouldBillCurrentUser(
          callerId: '',
          currentUserId: 'user_alpha',
          isOutgoingCaller: false,
        ),
        isFalse,
      );
      final src = _readSource('lib/app/modules/Messages/views/LiveVideoCall.dart');
      expect(src, isNot(contains('widget.callId == userID')));
      expect(src, contains('io.Socket? _callSocket;'));
      expect(src, contains('_emitCallDisconnectOnce()'));
    });
  });

  group('High #5 - PK Battle controller, overlay & bottom sheet', () {
    test('PKBattleController.buildHeaders includes secret key and Bearer authToken', () async {
      final hNoToken = PKBattleController.buildHeaders(json: true);
      expect(hNoToken['key'], Constant.SECRET_KEY);
      expect(hNoToken['Content-Type'], 'application/json');
      expect(hNoToken.containsKey('Authorization'), isFalse);

      await getstorage.write('authToken', 'jwt_pk_123');
      final hWithToken = PKBattleController.buildHeaders(json: true);
      expect(hWithToken['key'], Constant.SECRET_KEY);
      expect(hWithToken['Authorization'], 'Bearer jwt_pk_123');
    });

    test('PKBattleOverlay parses score/diamonds and computes expiry safely', () {
      expect(PKBattleOverlay.parseSideScore({'score': 42}), 42);
      expect(PKBattleOverlay.parseSideScore({'diamonds': 17}), 17);
      expect(PKBattleOverlay.parseSideScore({'score': '99'}), 99);
      expect(PKBattleOverlay.parseSideScore(null), 0);

      final now = DateTime.utc(2027, 1, 1, 12, 0, 0);
      expect(
        PKBattleOverlay.computeSecondsLeft({
          'startedAt': now.subtract(const Duration(seconds: 30)).toIso8601String(),
          'durationSeconds': 180,
        }, now: now),
        150,
      );
      expect(
        PKBattleOverlay.computeSecondsLeft({
          'expiresAt': now.add(const Duration(seconds: 75)).toIso8601String(),
        }, now: now),
        75,
      );
      expect(
        PKBattleOverlay.computeSecondsLeft({'expiresAt': 'not-a-date'}, now: now),
        0,
      );
    });

    test('PKBattleBottomSheet and PKBattleController use aligned backend routes', () {
      final ctrlSrc = _readSource('lib/app/modules/pkBattle/controllers/pk_battle_controller.dart');
      expect(ctrlSrc, contains('pkBattle/completeBattle'));
      expect(ctrlSrc, contains('pkBattle/activeHosts'));
      expect(ctrlSrc, contains('pkBattle/claimChallengeReward'));
      expect(ctrlSrc, isNot(contains('pkBattle/end/')));
      expect(ctrlSrc, isNot(contains('pkBattle/active\'')));

      final sheetSrc = _readSource('lib/app/modules/home/views/Live Streaming/PKBattleBottomSheet.dart');
      expect(sheetSrc, contains('pkBattle/claimChallengeReward'));
      expect(sheetSrc, isNot(contains('pkBattle/claimChallenge"')));
      expect(sheetSrc, contains('Authorization'));
    });
  });

  group('High #13 - Live gifting serialization & giftRejected rollback', () {
    test('all 5 live screens handle giftRejected and serialize giftItem.toJson()', () {
      for (final file in [
        'AudioLiveScreen.dart',
        'AudioStreamingScreen.dart',
        'LiveStreamingScreen.dart',
        'VideoLiveScreen.dart',
        'TruthDareAudioScreen.dart',
      ]) {
        final src = _readSource('lib/app/modules/home/views/Live Streaming/$file');
        expect(src, contains('giftRejected'), reason: '$file missing giftRejected');
        expect(src, contains('giftItem.toJson()'), reason: '$file missing giftItem.toJson()');
        expect(src, isNot(contains('"gift": giftItem,')), reason: '$file emits raw Gift');
        expect(src, isNot(contains('giftItem.coin!')), reason: '$file force-unwraps coin');
      }
    });
  });

  group('High #17 & Low #4 - Messages & unread count', () {
    test('MessagesController.computeUnreadTotal ignores fake chats and never sums coins', () {
      final total = MessagesController.computeUnreadTotal([
        ChatList(coin: 500, message: 'Sent gift', isFake: false),
        ChatList(coin: 0, message: 'Hello', isFake: true),
        {'unreadCount': 3, 'coin': 999, 'isFake': false},
        {'unreadCount': 5, 'isFake': true},
        {'unread': 2, 'isFake': false},
      ]);
      expect(total, 5);
    });

    test('Message_Show guards msg is! Map, adds clientMsgId, removes Level 5+ lock, uses UserCoins', () {
      final src = _readSource('lib/app/modules/Messages/views/Message_Show.dart');
      expect(src, contains('if (msg is! Map)'));
      expect(src, contains('clientMsgId'));
      expect(src, isNot(contains('Level 5+')));
      expect(src, isNot(contains('"userCoins"')));
      expect(src, contains('amountController.dispose'));
      expect(src, contains('setAuth'));
      expect(src, contains('setExtraHeaders'));
    });
  });

  group('High #23 - GiftPkOverlay', () {
    testWidgets('renders both Support buttons, guards empty avatar URLs, no hardcoded fake names', (tester) async {
      await tester.pumpWidget(
        const GetMaterialApp(
          home: Scaffold(
            body: GiftPkOverlay(
              liveStreamingId: 'room_1',
              initialPkState: {
                'isActive': true,
                'user1': {'name': 'Host One', 'profileImage': ''},
                'user2': {'name': 'Host Two', 'profileImage': ''},
                'score1': 10,
                'score2': 20,
                'remainingTime': 30,
              },
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Host One'), findsOneWidget);
      expect(find.text('Host Two'), findsOneWidget);
      expect(find.text('Support'), findsNWidgets(2));
      expect(tester.takeException(), isNull);

      final src = _readSource('lib/app/modules/home/views/Live Streaming/GiftPkOverlay.dart');
      expect(src, isNot(contains('Dipak Roy')));
      expect(src, isNot(contains('"yoo"')));
      expect(src, contains('liveSocket.off("pkScoreUpdated"'));
      expect(src, contains('liveSocket.off("pkStarted"'));
      expect(src, contains('liveSocket.off("pkEnded"'));
    });
  });

  group('Medium #1, #2, #9 - AudioLiveScreen & PkRewardDialog', () {
    test('resolveClearedAt reads clearedAt or chatClearedAt', () {
      expect(AudioLiveScreen.resolveClearedAt({'clearedAt': '2027-01-01T00:00:00Z'}), '2027-01-01T00:00:00Z');
      expect(AudioLiveScreen.resolveClearedAt({'chatClearedAt': '2027-01-02T00:00:00Z'}), '2027-01-02T00:00:00Z');
      expect(AudioLiveScreen.resolveClearedAt({'clearedAt': 'null'}), '');
      expect(AudioLiveScreen.resolveClearedAt(null), '');
    });

    test('resolveInviteSeatIndex prefers requested seatIndex when valid and free', () {
      final seats = [
        {'userId': null},
        {'userId': 'u1'},
        {'userId': null},
      ];
      expect(AudioLiveScreen.resolveInviteSeatIndex({'seatIndex': 2}, seats, 8), 2);
      // Occupied seat falls back to first open seat (0)
      expect(AudioLiveScreen.resolveInviteSeatIndex({'seatIndex': 1}, seats, 8), 0);
      // Out-of-range seat falls back to first open seat (0)
      expect(AudioLiveScreen.resolveInviteSeatIndex({'seatIndex': 12}, seats, 8), 0);
    });

    testWidgets('PkRewardDialog does not mint phantom local diamonds or write UserDiamonds', (tester) async {
      userDiamond.value = 50;
      bool claimed = false;
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: PkRewardDialog(
              diamondCount: 15,
              onClaimed: () => claimed = true,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Get'));
      await tester.pump();
      expect(claimed, isTrue);
      expect(userDiamond.value, 50);
      expect(getstorage.read('UserDiamonds'), isNull);

      final src = _readSource('lib/app/modules/home/views/Live Streaming/AudioLiveScreen.dart');
      expect(src, isNot(contains('diamondCount: 15')));
      expect(src, contains('_refreshWalletFromServer()'));
    });
  });

  group('Medium #6, #7, #8 - Music, Config, Tasks & Agora helper', () {
    test('RoomMusicController clears context and wires Agora mixing controls', () {
      final ctrl = RoomMusicController();
      ctrl.attachRoomContext(liveRoomId: 'room_42');
      ctrl.isPlaying.value = true;
      ctrl.currentTrackTitle.value = 'Song';
      ctrl.clearRoomContext();
      expect(ctrl.isPlaying.value, isFalse);
      expect(ctrl.currentTrackTitle.value, '');

      final src = _readSource('lib/app/modules/home/views/Live Streaming/RoomMusicBottomSheet.dart');
      expect(src, contains('startAudioMixing'));
      expect(src, contains('setAudioMixingPosition'));
      expect(src, contains('adjustAudioMixingVolume'));
    });

    test('RoomConfigBottomSheet disposes titleController; RoomTasksBottomSheet checks mounted', () {
      final cfgSrc = _readSource('lib/app/modules/My_App/views/RoomConfigBottomSheet.dart');
      expect(cfgSrc, contains('titleController.dispose();'));
      expect(cfgSrc, contains('RoomTopic'));

      final tasksSrc = _readSource('lib/app/modules/home/views/Live Streaming/RoomTasksBottomSheet.dart');
      expect(tasksSrc, contains('if (!mounted) return;'));
    });

    test('agora_audio_helper prunes released engine sets and serializes creation', () async {
      await releaseAgoraEngineSafely(null);
      expect(debugTrackedReleasingEnginesCount, 0);
      expect(debugTrackedReleasedEnginesCount, 0);
      final src = _readSource('lib/app/services/agora_audio_helper.dart');
      expect(src, contains('_releasingEngineFutures.remove(engine)'));
      expect(src, contains('_releasedAgoraEngines.remove(engine)'));
      expect(src, contains('_pendingEngineCreate'));
    });
  });

  group('Medium #16 & Low #5 - Bubbles, ChatSettings, Comments, Ads & MessageRequests', () {
    testWidgets('Sender & Receiver bubbles render Video UI for type 3 and Voice UI for type 4', (tester) async {
      await tester.pumpWidget(
        const GetMaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                SenderMessageBubble(
                  message: 'https://example.com/a.mp4',
                  time: '10:00 AM',
                  profilePic: '',
                  messageType: 3,
                  index: 0,
                ),
                SenderMessageBubble(
                  message: 'https://example.com/a.m4a',
                  time: '10:01 AM',
                  profilePic: '',
                  messageType: 4,
                  index: 1,
                ),
                ReceiverMessageBubble(
                  message: 'https://example.com/b.mp4',
                  time: '10:02 AM',
                  profilePic: '',
                  messageType: 3,
                ),
                ReceiverMessageBubble(
                  message: 'https://example.com/b.m4a',
                  time: '10:03 AM',
                  profilePic: '',
                  messageType: 4,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Video'), findsNWidgets(2));
      expect(find.text('Voice message'), findsNWidgets(2));
      expect(find.text('🎁 Gift'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ChatSettingsScreen renders safely with real API wiring & disabled stubs', (tester) async {
      await tester.pumpWidget(
        const GetMaterialApp(
          home: ChatSettingsScreen(
            name: 'Peer',
            image: '',
            chatRoomId: 'topic_1',
            receiverId: 'user_2',
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Chat Settings'), findsOneWidget);
      expect(find.text('Coming soon'), findsOneWidget);
      expect(find.text('Unavailable'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    test('messageShow_controller preserves video URL, clears lists, handles sendChatFile', () {
      final src = _readSource('lib/app/modules/Messages/controllers/messageShow_controller.dart');
      expect(src, contains('element.video'));
      expect(src, contains('oldChatList.clear()'));
      expect(src, contains('onFileUploaded'));
    });

    test('CommentScreenController & CommentScreen dispose cleanly and use Constant.BASE_URL', () {
      final ctrlSrc = _readSource('lib/app/modules/Show_Post/controllers/CommentScreenController.dart');
      expect(ctrlSrc, contains('commentfield.dispose()'));
      expect(ctrlSrc, contains('scrollController.dispose()'));
      expect(ctrlSrc, contains('scrollController.hasClients'));
      expect(ctrlSrc, contains('createCommentModel?.status != true'));

      final viewSrc = _readSource('lib/app/modules/Show_Post/views/CommentScreen.dart');
      expect(viewSrc, contains('_focusNode.dispose()'));
      expect(viewSrc, contains('Constant.BASE_URL'));
      expect(viewSrc, isNot(contains('"https://api.chatallucan.com/"')));

      // Instantiation & clean disposal
      final ctrl = CommentScreenController();
      ctrl.onClose();
    });

    test('AppInterstitialAd.dispose() and AppBannerAd guard mounted/null safely', () {
      AppInterstitialAd.dispose();
      final src = _readSource('lib/app/modules/ads/app_ads.dart');
      expect(src, contains('if (!mounted)'));
      expect(src, contains('_bannerAd = null;'));
      expect(src, contains('_interstitialAd = null;'));
    });

    testWidgets('MessageRequestView uses readable dark text on light Card', (tester) async {
      final ctrl = Get.put(MessageRequestController());
      ctrl.isLoading.value = false;
      ctrl.incomingRequests.assignAll([
        {
          '_id': 'req_1',
          'message': 'Hi there!',
          'sender': {'name': 'Alice', 'profileImage': ''},
        }
      ]);
      await tester.pumpWidget(
        const GetMaterialApp(home: MessageRequestView()),
      );
      await tester.pump();
      final msgText = tester.widget<Text>(find.text('Hi there!'));
      expect(msgText.style?.color, Colors.black54);
    });
  });

  group('Low #1 - RoomYouTubePlayerWidget.sanitizeVideoId', () {
    test('returns empty string for non-YouTube input and extracts valid IDs', () {
      expect(RoomYouTubePlayerWidget.sanitizeVideoId(''), '');
      expect(RoomYouTubePlayerWidget.sanitizeVideoId('not a youtube link'), '');
      expect(RoomYouTubePlayerWidget.sanitizeVideoId('https://evil.example.com/watch?v=abc'), '');
      expect(RoomYouTubePlayerWidget.sanitizeVideoId('https://vimeo.com/123456789'), '');
      expect(RoomYouTubePlayerWidget.sanitizeVideoId('dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
      expect(
        RoomYouTubePlayerWidget.sanitizeVideoId('https://youtu.be/dQw4w9WgXcQ?si=xyz'),
        'dQw4w9WgXcQ',
      );
    });
  });

  group('Audit Bugfixes #14-#18, #22-#24, #31-#32', () {
    test('#14 VideoLiveScreen uses videoFile multipart field and attaches Bearer authToken', () {
      final src = _readSource('lib/app/modules/home/views/Live Streaming/VideoLiveScreen.dart');
      expect(src, contains('http.MultipartFile.fromPath("videoFile", video.path)'));
      expect(src, isNot(contains('http.MultipartFile.fromPath("video", video.path)')));
      expect(src, contains('"Authorization": "Bearer \$token"'));
    });

    test('#15 AudioLiveScreen awaits pkBattle/challenge, parses battleId/battle._id/data._id, sends targetId', () {
      final src = _readSource('lib/app/modules/home/views/Live Streaming/AudioLiveScreen.dart');
      expect(src, contains("await http.post("));
      expect(src, contains("data['battleId'] ?? data['battle']?['_id'] ?? data['data']?['_id']"));
      expect(src, contains("'targetId': challengeeId"));
      expect(src, isNot(contains("'challengeeId': challengeeId")));
      expect(src, contains("data['targetId'] ?? data['challengeeId']"));
    });

    test('#16 LiveStreamingScreen queries liveUser/liveHostList and handles non-200 safely', () {
      final src = _readSource('lib/app/modules/home/views/Live Streaming/LiveStreamingScreen.dart');
      expect(src, contains("liveUser/liveHostList"));
      expect(src, isNot(contains("Uri.parse('\${Constant.BASE_URL}liveUser')")));
      expect(src, contains('if (r.statusCode != 200) return <dynamic>[];'));
    });

    test('#17 RoomConfigBottomSheet attaches userId and Bearer authToken on uploadSkin & deleteSkin', () {
      final src = _readSource('lib/app/modules/My_App/views/RoomConfigBottomSheet.dart');
      expect(src, contains('request.fields["userId"] = effectiveUserId'));
      expect(src, contains('"userId": effectiveUserId'));
      expect(src, contains('"Authorization": "Bearer \$token"'));
    });

    test('#18 RoomTasksBottomSheet fixes double-slash URLs and removes 404 claimAchievementReward', () {
      final src = _readSource('lib/app/modules/home/views/Live Streaming/RoomTasksBottomSheet.dart');
      expect(src, contains('\${Constant.BASE_URL}roomTask/daily'));
      expect(src, contains('\${Constant.BASE_URL}roomTask/update'));
      expect(src, isNot(contains('\${Constant.BASE_URL}/roomTask/')));
      expect(src, isNot(contains('claimAchievementReward')));
      expect(src, contains('"Authorization": "Bearer \$token"'));
    });

    test('#22 Message_Show includes count in DM gift chat socket payload', () {
      final src = _readSource('lib/app/modules/Messages/views/Message_Show.dart');
      expect(src, contains('"count": messageShowController.dropdownvalue.value'));
    });

    test('#23 sendchatfile_services & Message_Show prevent 3x duplicate DB saves and handle video (messageType 3)', () {
      final svcSrc = _readSource('lib/app/API_Services/sendchatfile_services.dart');
      expect(svcSrc, contains('messageType == "3"'));
      expect(svcSrc, contains("fromPath('video', sendData.path)"));
      expect(svcSrc, isNot(contains('socket.emit("chat"')));

      final msgSrc = _readSource('lib/app/modules/Messages/views/Message_Show.dart');
      final onFileStart = msgSrc.indexOf('messageShowController.onFileUploaded =');
      final onFileEnd = msgSrc.indexOf('connect();', onFileStart);
      expect(onFileStart, greaterThan(-1));
      expect(onFileEnd, greaterThan(onFileStart));
      expect(msgSrc.substring(onFileStart, onFileEnd), isNot(contains('.emit("chat"')));
    });

    test('#24 ChatSettingsScreen aligns _followUser and _reportUser query params/body with backend', () {
      final src = _readSource('lib/app/modules/Messages/views/ChatSettingsScreen.dart');
      expect(src, contains('"userFromId": userID'));
      expect(src, contains('"userToId": widget.receiverId'));
      expect(src, contains('"reportType": "1"'));
      expect(src, contains('"profileId": widget.receiverId'));
      expect(src, contains('"report": "Reported from chat settings"'));
      expect(src, contains('"image": widget.image.isNotEmpty ? widget.image : "report"'));
      expect(src, contains('"Authorization": "Bearer \$token"'));
    });

    test('#31 GiftPkOverlay handles actionDenied rollback and cleans up listener', () {
      final src = _readSource('lib/app/modules/home/views/Live Streaming/GiftPkOverlay.dart');
      expect(src, contains('liveSocket.on("actionDenied", _onActionDenied)'));
      expect(src, contains('liveSocket.off("actionDenied", _onActionDenied)'));
      expect(src, contains('data["action"] == "supportPK"'));
      expect(src, contains('_pendingSupportQueue.removeLast()'));
    });

    testWidgets('#31 GiftPkOverlay renders initial PK scores cleanly', (tester) async {
      await tester.pumpWidget(
        const GetMaterialApp(
          home: Scaffold(
            body: GiftPkOverlay(
              liveStreamingId: 'room_1',
              initialPkState: {
                'isActive': true,
                'score1': 30,
                'score2': 20,
                'remainingTime': 45,
                'user1': {'name': 'HostA', 'profileImage': '', 'userId': 'u1'},
                'user2': {'name': 'HostB', 'profileImage': '', 'userId': 'u2'},
              },
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('30'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('#32 TruthDareAudioScreen no longer calls disabled reward/claimPKReward', () {
      final src = _readSource('lib/app/modules/home/views/Live Streaming/TruthDareAudioScreen.dart');
      expect(src, isNot(contains('reward/claimPKReward')));
    });
  });
}
