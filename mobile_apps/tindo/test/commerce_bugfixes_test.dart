import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import 'package:chat_all_u_can/app/API_Models/family_model.dart';
import 'package:chat_all_u_can/app/API_Models/ranking_model.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/success_purchas_service.dart';
import 'package:chat_all_u_can/app/PaymentMethod/stripe_pay.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/Coins/controllers/coins_controller.dart';
import 'package:chat_all_u_can/app/modules/Coins/views/StarPlansGrid.dart';
import 'package:chat_all_u_can/app/modules/Coins/views/coins_view.dart';
import 'package:chat_all_u_can/app/modules/Messages/controllers/messageShow_controller.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/Message_Show.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/VideoCallreceive.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/SecondUserProfileController.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/family_controller.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/user_profile_controller.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/AdminDashboardScreen.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/AvatarFramePickerSheet.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/Backpack_View.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/CreateFamilyView.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/DressupStoreBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/FamilyView.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/home_controller.dart';

typedef _HttpResponder = FutureOr<({int statusCode, String body})> Function(Uri uri, String method);

class _MockHttpOverrides extends HttpOverrides {
  final _HttpResponder responder;
  final List<Uri> recordedUris = [];

  _MockHttpOverrides(this.responder);

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _MockHttpClient(this);
  }
}

class _MockHttpClient implements HttpClient {
  final _MockHttpOverrides overrides;
  _MockHttpClient(this.overrides);

  @override
  bool autoUncompress = true;

  @override
  Duration? connectionTimeout;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  int? maxConnectionsPerHost;

  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    overrides.recordedUris.add(url);
    return _MockHttpClientRequest(url, method, overrides.responder);
  }

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);

  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('POST', url);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpClientRequest implements HttpClientRequest {
  @override
  final Uri uri;
  @override
  final String method;
  final _HttpResponder responder;

  _MockHttpClientRequest(this.uri, this.method, this.responder);

  @override
  Encoding encoding = utf8;

  @override
  final HttpHeaders headers = _MockHttpHeaders();

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  bool persistentConnection = true;

  @override
  int contentLength = -1;

  @override
  void add(List<int> data) {}

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future addStream(Stream<List<int>> stream) async {}

  @override
  Future<HttpClientResponse> close() async {
    final res = await responder(uri, method);
    return _MockHttpClientResponse(res.statusCode, utf8.encode(res.body));
  }

  @override
  Future<HttpClientResponse> get done => close();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpHeaders implements HttpHeaders {
  final Map<String, List<String>> _map = {};

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _map[name.toLowerCase()] = [value.toString()];
  }

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    _map.putIfAbsent(name.toLowerCase(), () => []).add(value.toString());
  }

  @override
  String? value(String name) => _map[name.toLowerCase()]?.firstOrNull;

  @override
  void forEach(void Function(String name, List<String> values) action) {
    _map.forEach(action);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpClientResponse extends Stream<List<int>> implements HttpClientResponse {
  @override
  final int statusCode;
  final List<int> _bytes;

  _MockHttpClientResponse(this.statusCode, this._bytes);

  @override
  int get contentLength => _bytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  HttpHeaders get headers => _MockHttpHeaders();

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => false;

  @override
  String get reasonPhrase => statusCode == 200 ? 'OK' : 'Error';

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_bytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
      return '/tmp/chatallucan_commerce_test';
    });
    const prefsChannel = MethodChannel('plugins.flutter.io/shared_preferences');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(prefsChannel, (MethodCall methodCall) async {
      if (methodCall.method == 'getAll') return <String, Object>{};
      return true;
    });
    const razorpayChannel = MethodChannel('razorpay_flutter');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(razorpayChannel, (MethodCall methodCall) async {
      return null;
    });
    await GetStorage.init();
    userID = '6a38e270ddc99dfbc63c2dfd';
    userName = 'CommerceTestUser';
    userVipLevel.value = 1;
    userCoins.value = 5000;
    userDiamond.value = 250;
  });

  setUp(() {
    Get.reset();
    Get.testMode = true;
    userID = '6a38e270ddc99dfbc63c2dfd';
    userCoins.value = 5000;
    userDiamond.value = 250;
  });

  // =========================================================================
  // BUG #13: Stripe decimal amount parsing + CoinsController.tabController dispose
  // =========================================================================
  test('Bug #13: StripeService.calculateAmountInCents handles decimals and rejects invalid values', () {
    expect(StripeService.calculateAmountInCents('4.99'), '499');
    expect(StripeService.calculateAmountInCents('10'), '1000');
    expect(StripeService.calculateAmountInCents('19.995'), '2000');
    expect(StripeService.calculateAmountInCents(' 0.99 '), '99');
    expect(() => StripeService.calculateAmountInCents('0'), throwsFormatException);
    expect(() => StripeService.calculateAmountInCents('-5.0'), throwsFormatException);
    expect(() => StripeService.calculateAmountInCents('abc'), throwsFormatException);
  });

  testWidgets('Bug #13: CoinsController disposes tabController cleanly in onClose()', (tester) async {
    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d);
    try {
      final ctrl = Get.put(CoinsController());
      expect(ctrl.tabController.length, 2);
      await tester.pump(const Duration(milliseconds: 50));
      await Get.delete<CoinsController>();
      expect(errors, isEmpty);
    } finally {
      FlutterError.onError = prev;
    }
  });

  // =========================================================================
  // BUG #25: /user/profile query params (loginUserId + profileUserId) & userProfile key
  // =========================================================================
  testWidgets('Bug #25: MessageShow, AvatarFramePickerSheet, and BackpackView send loginUserId+profileUserId and read userProfile',
      (tester) async {
    final mock = _MockHttpOverrides((uri, method) {
      if (uri.path.endsWith('/user/profile')) {
        return (
          statusCode: 200,
          body: jsonEncode({
            'status': true,
            'userProfile': {
              '_id': 'target_user_99',
              'age': 27,
              'gender': 'male',
              'totalGiftEarnings': 4321,
              'level': 9,
              'currentFrame': 'frame_royal_gold',
              'chatBubble': 'bubble_emerald',
              'purchasedFrames': ['frame_silver', 'frame_royal_gold'],
              'purchasedChatBubbles': ['bubble_cyber', 'bubble_emerald'],
              'purchasedAnimations': ['anim_golden_phoenix', 'anim_cyber_supercar'],
              'equippedEntryAnimation': 'anim_cyber_supercar',
              'profileImage': 'storage/avatar.png',
            },
          }),
        );
      }
      if (uri.path.endsWith('/user/animations')) {
        return (statusCode: 200, body: jsonEncode({'status': true, 'animations': []}));
      }
      if (uri.path.endsWith('/user/storeBubbles')) {
        return (statusCode: 200, body: jsonEncode({'status': true, 'bubbles': []}));
      }
      return (statusCode: 200, body: jsonEncode({'status': false}));
    });

    await HttpOverrides.runZoned(() async {
      // 1. MessageShow
      await tester.pumpWidget(
        const GetMaterialApp(
          home: MessageShow(
            images: '',
            name: 'Peer',
            userId2: 'target_user_99',
            chatRoomId: '',
            senderId: '6a38e270ddc99dfbc63c2dfd',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Lv.9'), findsOneWidget);
      expect(find.text('4321'), findsOneWidget);

      // 2. AvatarFramePickerSheet
      await tester.pumpWidget(
        const GetMaterialApp(
          home: Scaffold(body: AvatarFramePickerSheet()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Active'), findsOneWidget); // anim_cyber_supercar active

      // 3. BackpackView
      userVipLevel.value = 0;
      await tester.pumpWidget(
        const GetMaterialApp(home: BackpackView()),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Owned: 2'), findsOneWidget);
    }, createHttpClient: mock.createHttpClient);

    final profileCalls = mock.recordedUris.where((u) => u.path.endsWith('/user/profile')).toList();
    expect(profileCalls.length, greaterThanOrEqualTo(3));
    for (final uri in profileCalls) {
      expect(uri.queryParameters.containsKey('loginUserId'), isTrue, reason: 'Missing loginUserId on $uri');
      expect(uri.queryParameters.containsKey('profileUserId'), isTrue, reason: 'Missing profileUserId on $uri');
      expect(uri.queryParameters.containsKey('userId'), isFalse, reason: 'Deprecated userId param on $uri');
    }
  });

  // =========================================================================
  // BUG #26: Family null crash, 30 Diamonds fee text, image URL resolve, dispose
  // =========================================================================
  test('Bug #26: FamilyController.applyMyFamilyResponse handles family: null safely', () {
    final ctrl = FamilyController();
    ctrl.applyMyFamilyResponse({'status': true, 'family': null});
    expect(ctrl.myFamily.value, isNull);

    ctrl.applyMyFamilyResponse({
      'status': true,
      'family': {
        '_id': 'fam_1',
        'name': 'Phoenix',
        'bio': 'Rise',
        'image': 'storage/fam.png',
        'ownerId': userID,
        'members': [],
        'level': 3,
      }
    });
    expect(ctrl.myFamily.value, isNotNull);
    expect(ctrl.myFamily.value!.name, 'Phoenix');
    expect(Constant.resolveImage(ctrl.myFamily.value!.image), '${Constant.BASE_URL}storage/fam.png');
  });

  testWidgets('Bug #26: FamilyView & CreateFamilyView show 30 Diamonds fee and dispose cleanly', (tester) async {
    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d);
    try {
      final famCtrl = Get.put(FamilyController());
      famCtrl.isLoading.value = false;
      famCtrl.myFamily.value = null;
      famCtrl.allFamilies.assignAll([
        Family(
          id: 'fam_2',
          name: 'Alpha Squad',
          bio: 'Test bio',
          image: 'storage/fam_logo.png',
          level: 2,
          members: [],
        ),
      ]);

      await tester.pumpWidget(const GetMaterialApp(home: FamilyView()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Create My Family (30 Diamonds)'), findsOneWidget);
      expect(find.textContaining('3000 Stars'), findsNothing);

      // Dashboard with member having empty profileImage must not crash
      famCtrl.myFamily.value = Family(
        id: 'fam_1',
        name: 'Alpha Squad',
        bio: 'Test bio',
        image: 'storage/fam_logo.png',
        ownerId: userID,
        level: 2,
        members: [
          Member(userId: 'm1', name: 'MemberOne', profileImage: '', role: 'member'),
        ],
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('MemberOne'), findsOneWidget);

      await tester.pumpWidget(const GetMaterialApp(home: CreateFamilyView()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Creation fee: 30 Diamonds will be deducted.'), findsOneWidget);
      expect(find.textContaining('3000 Stars'), findsNothing);

      // Unmount CreateFamilyView to exercise dispose() of text controllers
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      expect(errors, isEmpty);
    } finally {
      FlutterError.onError = prev;
    }
  });

  // =========================================================================
  // BUG #27: VideoCallreceive uses local sockets and does not clobber global socket
  // =========================================================================
  testWidgets('Bug #27: VideoCallreceive preserves global socket and cancels timer on dispose', (tester) async {
    final sentinelSocket = io.io(
      'http://127.0.0.1:1',
      io.OptionBuilder().setTransports(['websocket']).disableAutoConnect().build(),
    );
    socket = sentinelSocket;

    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d);
    try {
      await tester.pumpWidget(
        const GetMaterialApp(
          home: VideoCallreceive(
            callerName: 'Caller',
            callerImage: '',
            callID: 'call_123',
            receiveCallData: {
              'callId': 'call_123',
              'token': 'tok',
              'channel': 'chan',
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(identical(socket, sentinelSocket), isTrue, reason: 'VideoCallreceive must not overwrite global socket');

      // Dispose widget; timer must cancel cleanly with no pending timers
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pump(const Duration(milliseconds: 50));
      expect(identical(socket, sentinelSocket), isTrue);
      expect(errors, isEmpty);
    } finally {
      sentinelSocket.dispose();
      FlutterError.onError = prev;
    }
  });

  test('Bug #27: VideoCallreceive.runEmitAfterConnect waits for connect and flush before returning', () async {
    // 1. Already connected: emits immediately, waits flushDelay before completing.
    final events1 = <String>[];
    final sw = Stopwatch()..start();
    final ok1 = await VideoCallreceive.runEmitAfterConnect(
      isConnected: true,
      waitForConnect: (_) async {
        events1.add('wait');
        return true;
      },
      emitEvents: () => events1.add('emit'),
      flushDelay: const Duration(milliseconds: 40),
    );
    sw.stop();
    expect(ok1, isTrue);
    expect(events1, ['emit']);
    expect(sw.elapsedMilliseconds, greaterThanOrEqualTo(30));

    // 2. Delayed connect: waits for onConnect, emits once, flushes before returning.
    final events2 = <String>[];
    final ok2 = await VideoCallreceive.runEmitAfterConnect(
      isConnected: false,
      waitForConnect: (timeout) async {
        events2.add('connecting');
        await Future<void>.delayed(const Duration(milliseconds: 20));
        events2.add('connected');
        return true;
      },
      emitEvents: () => events2.add('emit'),
      flushDelay: const Duration(milliseconds: 20),
    );
    expect(ok2, isTrue);
    expect(events2, ['connecting', 'connected', 'emit']);

    // 3. Connect timeout/disposed: returns false and never emits.
    final events3 = <String>[];
    final ok3 = await VideoCallreceive.runEmitAfterConnect(
      isConnected: false,
      waitForConnect: (_) async => false,
      emitEvents: () => events3.add('emit'),
      flushDelay: const Duration(milliseconds: 20),
    );
    expect(ok3, isFalse);
    expect(events3, isEmpty);
  });

  testWidgets('Bug #27: VideoCallreceive accept defers navigation and decline waits before closing', (tester) async {
    final sentinelSocket = io.io(
      'http://127.0.0.1:1',
      io.OptionBuilder().setTransports(['websocket']).disableAutoConnect().build(),
    );
    socket = sentinelSocket;

    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d);
    try {
      // Accept flow: tapping accept must NOT synchronously dispose VideoCallreceive before connect/flush.
      await tester.pumpWidget(
        const GetMaterialApp(
          home: VideoCallreceive(
            callerName: 'Caller',
            callerImage: '',
            callID: 'call_accept_1',
            receiveCallData: {
              'callId': 'call_accept_1',
              'token': 'tok',
              'channel': 'chan',
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byIcon(Icons.call));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(VideoCallreceive), findsOneWidget,
          reason: 'Accept must wait for videoCallRoom connect/emit/flush before Get.off');
      expect(identical(socket, sentinelSocket), isTrue);

      // Unmount while awaiting connect: completer unblocks cleanly with zero navigation/errors.
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pump(const Duration(milliseconds: 50));
      expect(errors, isEmpty);

      // Decline flow: push real route (Get.testMode=false), tap decline, verify flush wait before pop.
      Get.testMode = false;
      try {
        await tester.pumpWidget(
          const GetMaterialApp(
            home: Scaffold(body: Center(child: Text('HomeRoute'))),
          ),
        );
        await tester.pump();
        unawaited(Get.to(() => const VideoCallreceive(
              callerName: 'Caller',
              callerImage: '',
              callID: 'call_decline_1',
              receiveCallData: {
                'callId': 'call_decline_1',
                'token': 'tok',
                'channel': 'chan',
              },
            )));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(VideoCallreceive), findsOneWidget);

        await tester.tap(find.byIcon(Icons.call_end));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(VideoCallreceive), findsOneWidget,
            reason: 'Decline must wait for connect/flush window before Get.back()');

        // Advance past the 1500ms connect timeout so Decline completes and pops back.
        await tester.pump(const Duration(milliseconds: 1700));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(VideoCallreceive), findsNothing);
        expect(find.text('HomeRoute'), findsOneWidget);
        expect(identical(socket, sentinelSocket), isTrue);
        expect(errors, isEmpty);
      } finally {
        Get.testMode = true;
      }
    } finally {
      sentinelSocket.dispose();
      FlutterError.onError = prev;
    }
  });

  test('Bug #27: Message_Show routes all chat and gift emits through (_chatSocket ?? socket)', () {
    final file = File('lib/app/modules/Messages/views/Message_Show.dart');
    expect(file.existsSync(), isTrue, reason: 'Expected Message_Show.dart at package root');
    final source = file.readAsStringSync();

    final roomScopedEmits = RegExp(r'\(_chatSocket\s*\?\?\s*socket\)\.emit\(\s*["\x27]chat["\x27]').allMatches(source).length;
    expect(roomScopedEmits, greaterThanOrEqualTo(3),
        reason: 'sendMessage, _handleSendLuxuryGift, and giftsheet must all use (_chatSocket ?? socket).emit("chat", ...)');

    final lines = source.split('\n');
    final rawGlobalEmits = <String>[];
    for (int idx = 0; idx < lines.length; idx++) {
      final line = lines[idx];
      if (RegExp(r'\bsocket\.emit\(\s*["\x27]chat["\x27]').hasMatch(line) &&
          !line.contains('(_chatSocket ?? socket).emit')) {
        rawGlobalEmits.add('L${idx + 1}: ${line.trim()}');
      }
    }
    expect(rawGlobalEmits, isEmpty,
        reason: 'Found raw global socket.emit("chat", ...) in Message_Show.dart: $rawGlobalEmits');
  });

  // =========================================================================
  // BUG #28: Safe casts, null guards, Obx reactivity, scrollController.hasClients, dispose
  // =========================================================================
  test('Bug #28: CoinsController, UserProfileController, SecondUserProfileController, HomeController handle doubles/strings/nulls safely',
      () async {
    // CoinsController double/string numeric fields
    final coinsCtrl = Get.put(CoinsController());
    coinsCtrl.applyWalletStatsResponse({
      'status': true,
      'data': {
        'stars': 100.0,
        'diamonds': '200',
        'starBalance': 12.5,
        'vipCoinBalance': '34',
        'vipLevel': 2.0,
        'hideDiamondsForVip1': false,
      }
    });
    expect(coinsCtrl.vipStars.value, 12);
    expect(coinsCtrl.vipCoins.value, 34);
    await Get.delete<CoinsController>();

    // UserProfileController null coin & double/string fields
    final profileCtrl = UserProfileController();
    profileCtrl.applyProfileData({
      'status': true,
      'userProfile': {
        'coin': null,
        'diamond': 45.9,
        'vipCoinBalance': '18',
        'starBalance': 7.0,
        'totalViews': '99',
        'level': '4',
        'vipLevel': 2.0,
        'vipExp': '12.5',
        'isVip': true,
      }
    });
    expect(userCoins.value, 0);
    expect(userDiamond.value, 45);
    expect(userVipCoins.value, 18);
    expect(userVipStars.value, 7);
    expect(userTotalViews.value, 99);
    expect(userLevel.value, 4);
    expect(userVipLevel.value, 2);
    expect(userVipExp.value, 12.5);

    // SecondUserProfileController null postData guard
    final secondCtrl = SecondUserProfileController();
    await secondCtrl.followRequest(); // must not crash when postData is null

    // HomeController null notification & banner safety
    final homeCtrl = HomeController();
    expect(homeCtrl.countries, ['Global']);
  });

  testWidgets('Bug #28: MessageShowController keeps Obx intact across clearState/oldChat and MessageShow checks hasClients',
      (tester) async {
    final msgCtrl = Get.put(MessageShowController());
    final initialRx = msgCtrl.oldchatAllDataloding;
    msgCtrl.clearState();
    expect(identical(msgCtrl.oldchatAllDataloding, initialRx), isTrue,
        reason: 'clearState() must mutate .value instead of replacing RxBool');

    await tester.pumpWidget(
      const GetMaterialApp(
        home: MessageShow(
          images: '',
          name: 'Peer',
          userId2: '',
          chatRoomId: '',
          senderId: 'u1',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));

    // Unmount cleanly (verifies focusNode & controller dispose)
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    await tester.pump(const Duration(milliseconds: 50));
  });

  // =========================================================================
  // BUG #36: CoinsView PayU copy, diamond non-overwrite, and mounted guards
  // =========================================================================
  testWidgets('Bug #36: CoinsView displays PayU copy (no Razorpay) and guards setState after dispose', (tester) async {
    final completer = Completer<({int statusCode, String body})>();
    final mock = _MockHttpOverrides((uri, method) => completer.future);

    await HttpOverrides.runZoned(() async {
      await tester.pumpWidget(const GetMaterialApp(home: CoinsView()));
      await tester.pump(const Duration(milliseconds: 50));
      // Loading spinner while plans request is in flight; dispose widget before completing HTTP
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      completer.complete((
        statusCode: 200,
        body: jsonEncode({'status': true, 'coinPlan': []}),
      ));
      await tester.pump(const Duration(milliseconds: 50));
    }, createHttpClient: mock.createHttpClient);

    // Render normally with immediate response to verify PayU copy
    final fastMock = _MockHttpOverrides((uri, method) => (
          statusCode: 200,
          body: jsonEncode({'status': true, 'coinPlan': []}),
        ));
    await HttpOverrides.runZoned(() async {
      await tester.pumpWidget(const GetMaterialApp(home: CoinsView()));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.text('Pay with PayU'), findsOneWidget);
      expect(find.textContaining('Razorpay'), findsNothing);
    }, createHttpClient: fastMock.createHttpClient);
  });

  // =========================================================================
  // BUG #37: Responsive RenderFlex overflows at 360x640 with 1.25x textScaler
  // =========================================================================
  testWidgets('Bug #37: StarPlansGrid, DressupStoreBottomSheet, and AdminDashboardScreen have 0 overflow at 360x640 @ 1.25x text',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d);

    final mock = _MockHttpOverrides((uri, method) {
      if (uri.path.endsWith('/user/dressups')) {
        return (
          statusCode: 200,
          body: jsonEncode({
            'status': true,
            'catalog': [
              {
                'id': 'casual_tank',
                'name': 'Casual Summer Tank',
                'price': 0,
                'unlockMethod': 'free',
                'unlockLabel': 'Starter',
                'isClaimEligible': false,
              },
              {
                'id': 'royal_suit',
                'name': 'Royal Crown Suit',
                'price': 5000,
                'unlockMethod': 'coin',
                'unlockLabel': 'Store Item',
                'isClaimEligible': false,
              },
            ],
            'unlockedDressups': ['casual_tank'],
            'currentDressup': 'casual_tank',
          }),
        );
      }
      if (uri.path.endsWith('/appAdmin/checkAdmin')) {
        return (
          statusCode: 200,
          body: jsonEncode({
            'status': true,
            'isAdmin': true,
            'isOwner': true,
            'isPrimaryOwner': true,
            'hasFullAccess': true,
            'balance': {'diamond': 100, 'coin': 200},
          }),
        );
      }
      return (statusCode: 200, body: jsonEncode({'status': true}));
    });

    try {
      await HttpOverrides.runZoned(() async {
        // 1. StarPlansGrid
        await tester.pumpWidget(
          const MediaQuery(
            data: MediaQueryData(size: Size(360, 640), textScaler: TextScaler.linear(1.25)),
            child: GetMaterialApp(
              home: Scaffold(body: SingleChildScrollView(child: StarPlansGrid())),
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 100));

        // 2. DressupStoreBottomSheet
        await tester.pumpWidget(
          const MediaQuery(
            data: MediaQueryData(size: Size(360, 640), textScaler: TextScaler.linear(1.25)),
            child: GetMaterialApp(
              home: Scaffold(body: DressupStoreBottomSheet()),
            ),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 100));

        // 3. AdminDashboardScreen
        isAppAdmin.value = true;
        await tester.pumpWidget(
          const MediaQuery(
            data: MediaQueryData(size: Size(360, 640), textScaler: TextScaler.linear(1.25)),
            child: GetMaterialApp(home: AdminDashboardScreen()),
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
      }, createHttpClient: mock.createHttpClient);

      expect(errors, isEmpty, reason: 'Unexpected layout/Flutter errors: $errors');
    } finally {
      isAppAdmin.value = false;
      FlutterError.onError = prev;
    }
  });

  // =========================================================================
  // BUG #38: RankingItem handles both isVip and isVIP
  // =========================================================================
  test('Bug #38: RankingItem.fromJson reads both isVip and isVIP', () {
    final fromLower = RankingItem.fromJson({'_id': '1', 'name': 'A', 'isVip': true});
    final fromUpper = RankingItem.fromJson({'_id': '2', 'name': 'B', 'isVIP': true});
    final fromFalse = RankingItem.fromJson({'_id': '3', 'name': 'C', 'isVip': false});

    expect(fromLower.isVip, isTrue);
    expect(fromUpper.isVip, isTrue);
    expect(fromFalse.isVip, isFalse);
    expect(fromLower.toJson()['isVip'], isTrue);
    expect(fromLower.toJson()['isVIP'], isTrue);
  });

  // =========================================================================
  // Coordination #18 (Bug #5): SuccessPurchasService receipt/token fields
  // =========================================================================
  test('Bug #5 coordination: SuccessPurchasService.buildPurchaseBody includes non-empty gateway receipt fields', () {
    final stripeBody = SuccessPurchasService.buildPurchaseBody(
      coinPlanId: 'plan_1',
      paymentGateway: 'Stripe Pay',
      paymentIntentId: 'pi_12345',
    );
    expect(stripeBody['paymentIntentId'], 'pi_12345');
    expect(stripeBody.containsKey('paymentId'), isFalse);

    final razorBody = SuccessPurchasService.buildPurchaseBody(
      coinPlanId: 'plan_2',
      paymentGateway: 'RAZORPAY',
      paymentId: 'pay_abc',
      orderId: 'order_xyz',
      signature: 'sig_999',
    );
    expect(razorBody['paymentId'], 'pay_abc');
    expect(razorBody['orderId'], 'order_xyz');
    expect(razorBody['signature'], 'sig_999');

    final gplayBody = SuccessPurchasService.buildPurchaseBody(
      coinPlanId: 'plan_3',
      paymentGateway: 'GooglePlay',
      purchaseToken: 'tok_gp',
      productId: 'prod_gp',
    );
    expect(gplayBody['purchaseToken'], 'tok_gp');
    expect(gplayBody['productId'], 'prod_gp');
  });
}
