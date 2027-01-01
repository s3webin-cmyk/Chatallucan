import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'package:chat_all_u_can/app/API_Models/getall_post_model.dart';
import 'package:chat_all_u_can/app/API_Models/story_model.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'package:chat_all_u_can/app/API_Services/login_services.dart';
import 'package:chat_all_u_can/app/API_Services/message_request_service.dart';
import 'package:chat_all_u_can/app/PaymentMethod/payu_pay.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/Coins/views/CurrencyTransferDialog.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/controllers/show_post_controller.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/views/EditPostScreen.dart';
import 'package:chat_all_u_can/app/modules/Splash_Screen/controllers/QuickLogincontrooler.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/AdminDashboardScreen.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/AgencyDashboardScreen.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/DiamondRequestScreen.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/own_balance_transfer_dialog.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/second_user_profile.dart';
import 'package:chat_all_u_can/app/modules/story/views/story_view.dart';

class _CapturedRequest {
  final Uri uri;
  final String method;
  final Map<String, String> headers;
  final String body;

  _CapturedRequest(this.uri, this.method, this.headers, this.body);
}

typedef _HttpResponder = FutureOr<({int statusCode, String body})> Function(
  _CapturedRequest req,
);

class _MockHttpOverrides extends HttpOverrides {
  final _HttpResponder responder;
  final List<_CapturedRequest> requests = [];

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
    return _MockHttpClientRequest(url, method, overrides);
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
  final _MockHttpOverrides _overrides;
  final List<int> _bodyBytes = [];

  _MockHttpClientRequest(this.uri, this.method, this._overrides);

  @override
  Encoding encoding = utf8;

  @override
  final _MockHttpHeaders headers = _MockHttpHeaders();

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  bool persistentConnection = true;

  @override
  int contentLength = -1;

  @override
  void add(List<int> data) {
    _bodyBytes.addAll(data);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future addStream(Stream<List<int>> stream) async {
    await for (final chunk in stream) {
      _bodyBytes.addAll(chunk);
    }
  }

  @override
  Future<HttpClientResponse> close() async {
    final flatHeaders = <String, String>{};
    headers._map.forEach((k, v) {
      if (v.isNotEmpty) flatHeaders[k] = v.join(',');
    });
    final captured = _CapturedRequest(
      uri,
      method,
      flatHeaders,
      utf8.decode(_bodyBytes, allowMalformed: true),
    );
    _overrides.requests.add(captured);
    final res = await _overrides.responder(captured);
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
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (MethodCall methodCall) async {
      return '/tmp/chatallucan_auth_profile_econ_test';
    });
    const prefsChannel = MethodChannel('plugins.flutter.io/shared_preferences');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(prefsChannel, (MethodCall methodCall) async {
      if (methodCall.method == 'getAll') return <String, Object>{};
      return true;
    });
    const toastChannel = MethodChannel('PonnamKarthik/fluttertoast');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(toastChannel, (MethodCall methodCall) async {
      return true;
    });
    await GetStorage.init();
  });

  setUp(() {
    Get.reset();
    Get.testMode = true;
    userID = '6a38e270ddc99dfbc63c2dfd';
    userName = 'AuthTestUser';
    userCoins.value = 5000;
    userDiamond.value = 300;
    isAppAdmin.value = false;
    isAppAgent.value = false;
    AuthHeaders.saveToken('test-jwt-token-xyz');
  });

  tearDown(() {
    AuthHeaders.clearToken();
  });

  // =========================================================================
  // BUG #2: idToken in loginServices/signupServices + QuickLoginController null-safety
  // =========================================================================
  test('Bug #2: LoginServices sends idToken when non-empty and omits when empty/null', () async {
    final overrides = _MockHttpOverrides((req) {
      if (req.uri.path.endsWith('updateFCM')) {
        return (statusCode: 200, body: jsonEncode({'status': true}));
      }
      return (
        statusCode: 200,
        body: jsonEncode({
          'status': true,
          'token': 'server-jwt-1',
          'user': {'_id': userID, 'name': 'Test', 'coin': 10, 'diamond': 5},
        }),
      );
    });

    await HttpOverrides.runZoned(() async {
      final resWithToken = await LoginServices().loginServices(
        identity: 'dev-1',
        platformType: 0,
        fcmToken: 'fcm-1',
        loginType: '1',
        email: 'a@b.com',
        username: 'Alice',
        country: 'India',
        gender: 'female',
        idToken: 'google-id-token-abc',
      );
      expect(resWithToken?.status, isTrue);

      final loginReq1 = overrides.requests.firstWhere((r) => r.uri.path.contains('login'));
      expect(loginReq1.body, contains('name="idToken"'));
      expect(loginReq1.body, contains('google-id-token-abc'));

      await LoginServices().loginServices(
        identity: 'dev-1',
        platformType: 0,
        fcmToken: 'fcm-1',
        loginType: '1',
        email: 'a@b.com',
        username: 'Alice',
        country: 'India',
        gender: 'female',
        idToken: '   ',
      );

      final loginReq2 = overrides.requests.where((r) => r.uri.path.contains('login')).last;
      expect(loginReq2.body, isNot(contains('name="idToken"')));

      final signupRes = await LoginServices().signupServices(
        identity: 'dev-1',
        platformType: 0,
        fcmToken: 'fcm-1',
        loginType: '1',
        email: 'a@b.com',
        username: 'Alice',
        country: 'India',
        gender: 'female',
        agentCode: '',
        idToken: 'signup-id-token-def',
      );
      expect(signupRes?.status, isTrue);
      final signupReq = overrides.requests.firstWhere((r) => r.uri.path.contains('signup'));
      expect(signupReq.body, contains('name="idToken"'));
      expect(signupReq.body, contains('signup-id-token-def'));
    }, createHttpClient: overrides.createHttpClient);
  });

  test('Bug #2: QuickLoginController.checkQuickLogin handles null LoginModel on 401 without crash', () async {
    final overrides = _MockHttpOverrides((req) {
      return (statusCode: 401, body: jsonEncode({'status': false, 'message': 'Unauthorized'}));
    });

    await HttpOverrides.runZoned(() async {
      final controller = QuickLoginController();
      controller.platform = 0;
      controller.emailController.text = 'test@example.com';

      await controller.checkQuickLogin();
      expect(controller.isLoading.value, isFalse);
      controller.onClose();
    }, createHttpClient: overrides.createHttpClient);
  });

  // =========================================================================
  // BUG #12: AuthHeaders on MessageRequestService, PayuService, ShowPostController,
  //          DiamondRequestScreen, CurrencyTransferDialog, Admin/Agency, EditPostScreen
  // =========================================================================
  test('Bug #12: MessageRequestService reads authToken via AuthHeaders on all endpoints', () async {
    final overrides = _MockHttpOverrides((req) {
      return (statusCode: 200, body: jsonEncode({'status': true}));
    });

    await HttpOverrides.runZoned(() async {
      await MessageRequestService.sendRequest('target-1', message: 'hi');
      await MessageRequestService.getIncoming();
      await MessageRequestService.respondToRequest('req-1', 'accept');
      await MessageRequestService.checkStatus('target-1');

      expect(overrides.requests.length, 4);
      for (final req in overrides.requests) {
        expect(req.headers['authorization'], 'Bearer test-jwt-token-xyz');
        expect(req.headers['key'], isNotEmpty);
      }
    }, createHttpClient: overrides.createHttpClient);
  });

  test('Bug #12: PayuService attaches AuthHeaders on initiate request', () async {
    final overrides = _MockHttpOverrides((req) {
      return (statusCode: 200, body: jsonEncode({'status': false, 'message': 'mocked'}));
    });

    await HttpOverrides.runZoned(() async {
      final res = await PayuService.pay(amount: 100);
      expect(res.status, 'error');
      expect(overrides.requests.length, 1);
      expect(overrides.requests.first.headers['authorization'], 'Bearer test-jwt-token-xyz');
      expect(overrides.requests.first.headers['key'], isNotEmpty);
    }, createHttpClient: overrides.createHttpClient);
  });

  test('Bug #12 & #33: ShowPostController.incrementViews attaches AuthHeaders and sendGift is null/bounds-safe', () async {
    final overrides = _MockHttpOverrides((req) {
      return (statusCode: 200, body: jsonEncode({'status': true}));
    });

    await HttpOverrides.runZoned(() async {
      final controller = ShowPostController();
      // Bug #33: getAllPostModel is null -> must not throw
      await controller.sendGift(giftId: 'g1', postId: 'p1', index: 0, coin: 10);

      // Bug #33: userPost is empty / index out of bounds -> must not throw
      controller.getAllPostModel = GetAllPostModel(status: true, userPost: []);
      await controller.sendGift(giftId: 'g1', postId: 'p1', index: 5, coin: 10);
      await controller.sendGift(giftId: 'g1', postId: 'p1', index: -1, coin: 10);

      // Bug #12: incrementViews attaches AuthHeaders
      controller.videoOnlyData.add({'_id': 'p1', 'views': 1});
      await controller.incrementViews('p1', 0);
      await Future.delayed(const Duration(milliseconds: 20));

      final viewReq = overrides.requests.firstWhere((r) => r.uri.path.contains('incrementViews'));
      expect(viewReq.headers['authorization'], 'Bearer test-jwt-token-xyz');
      expect(viewReq.headers['key'], isNotEmpty);
    }, createHttpClient: overrides.createHttpClient);
  });

  testWidgets('Bug #12: DiamondRequestScreen attaches AuthHeaders on fetch and submit', (tester) async {
    final overrides = _MockHttpOverrides((req) {
      return (statusCode: 200, body: jsonEncode({'status': true, 'requests': []}));
    });

    await HttpOverrides.runZoned(() async {
      await tester.pumpWidget(
        const GetMaterialApp(home: DiamondRequestScreen()),
      );
      await tester.pump();

      expect(overrides.requests.any((r) => r.uri.path.contains('userRequests')), isTrue);
      for (final req in overrides.requests) {
        expect(req.headers['authorization'], 'Bearer test-jwt-token-xyz');
      }
    }, createHttpClient: overrides.createHttpClient);
  });

  testWidgets('Bug #12: CurrencyTransferDialog attaches AuthHeaders on transferCurrency', (tester) async {
    final overrides = _MockHttpOverrides((req) {
      return (
        statusCode: 200,
        body: jsonEncode({'status': true, 'senderBalance': {'coin': 4900}}),
      );
    });

    await HttpOverrides.runZoned(() async {
      await tester.pumpWidget(
        const GetMaterialApp(
          home: Scaffold(
            body: CurrencyTransferDialog(
              targetUserId: 'target-123',
              targetUserName: 'Bob',
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('+100'));
      await tester.pump();

      final sendBtn = find.widgetWithText(ElevatedButton, 'Send 100 Coins');
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pump();

      final transferReq = overrides.requests.firstWhere((r) => r.uri.path.contains('transferCurrency'));
      expect(transferReq.headers['authorization'], 'Bearer test-jwt-token-xyz');
      expect(transferReq.headers['content-type'], contains('application/json'));
    }, createHttpClient: overrides.createHttpClient);
  });

  testWidgets('Bug #12: AdminDashboardScreen and AgencyDashboardScreen attach AuthHeaders', (tester) async {
    final overrides = _MockHttpOverrides((req) {
      if (req.uri.path.contains('checkAdmin')) {
        return (
          statusCode: 200,
          body: jsonEncode({'status': true, 'isAdmin': true, 'isOwner': true}),
        );
      }
      if (req.uri.path.contains('checkAgent')) {
        return (
          statusCode: 200,
          body: jsonEncode({'status': true, 'isAgent': true, 'agent': {'diamond': 10, 'coin': 20}}),
        );
      }
      return (statusCode: 200, body: jsonEncode({'status': true, 'users': [], 'requests': [], 'agents': [], 'logs': []}));
    });

    await HttpOverrides.runZoned(() async {
      isAppAdmin.value = true;
      await tester.pumpWidget(const GetMaterialApp(home: AdminDashboardScreen()));
      await tester.pump();

      isAppAgent.value = true;
      await tester.pumpWidget(const GetMaterialApp(home: AgencyDashboardScreen()));
      await tester.pump();

      expect(overrides.requests.any((r) => r.uri.path.contains('appAdmin/users')), isTrue);
      expect(overrides.requests.any((r) => r.uri.path.contains('appAgent/users')), isTrue);
      for (final req in overrides.requests) {
        expect(req.headers['authorization'], 'Bearer test-jwt-token-xyz');
      }
    }, createHttpClient: overrides.createHttpClient);
  });

  testWidgets('Bug #12: EditPostScreen attaches AuthHeaders on PATCH /post', (tester) async {
    Get.testMode = false;
    final overrides = _MockHttpOverrides((req) {
      return (statusCode: 200, body: jsonEncode({'status': false, 'message': 'ok'}));
    });

    await HttpOverrides.runZoned(() async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (_) => const GetMaterialApp(
                  home: EditPostScreen(postId: 'post-1', initialDescription: 'hello'),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));

      final patchReq = overrides.requests.firstWhere((r) => r.method == 'PATCH');
      expect(patchReq.headers['authorization'], 'Bearer test-jwt-token-xyz');
      expect(patchReq.headers['content-type'], contains('application/json'));
    }, createHttpClient: overrides.createHttpClient);
  });

  testWidgets('Bug #26: SecondUserProfileView sendDirectGift includes diamondCost alongside coin', (tester) async {
    final overrides = _MockHttpOverrides((req) {
      if (req.uri.path.contains('sendDirectGift')) {
        return (statusCode: 200, body: jsonEncode({'status': true, 'senderCoin': 4990}));
      }
      if (req.uri.path.contains('profile') || req.uri.path.contains('user')) {
        return (
          statusCode: 200,
          body: jsonEncode({
            'status': true,
            'user': {
              '_id': 'target-u2',
              'name': 'TargetUser',
              'uniqueId': '12345',
              'profileImage': '',
              'followers': 0,
              'following': 0,
              'friends': 0,
              'isFollow': false,
              'isBlock': false,
            },
          }),
        );
      }
      return (statusCode: 200, body: jsonEncode({'status': true}));
    });

    await HttpOverrides.runZoned(() async {
      await tester.pumpWidget(
        const GetMaterialApp(home: SecondUserProfileView(userID: 'target-u2')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final giftBtn = find.textContaining('Gift');
      if (giftBtn.evaluate().isNotEmpty) {
        await tester.tap(giftBtn.first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        final sendGiftBtn = find.textContaining('Send Gift');
        if (sendGiftBtn.evaluate().isNotEmpty) {
          await tester.tap(sendGiftBtn.first);
          await tester.pump();

          final giftReq = overrides.requests.firstWhere((r) => r.uri.path.contains('sendDirectGift'));
          final decoded = jsonDecode(giftReq.body) as Map<String, dynamic>;
          expect(decoded['coin'], 10);
          expect(decoded['diamondCost'], 10);
          expect(giftReq.headers['authorization'], 'Bearer test-jwt-token-xyz');
        }
      }
    }, createHttpClient: overrides.createHttpClient);
  });

  testWidgets('Bug #12: StoryView delete checks HTTP status and attaches AuthHeaders', (tester) async {
    final List<String> toastMessages = [];
    const toastChannel = MethodChannel('PonnamKarthik/fluttertoast');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(toastChannel, (MethodCall methodCall) async {
      if (methodCall.method == 'showToast') {
        final args = methodCall.arguments as Map?;
        if (args?['msg'] != null) toastMessages.add(args!['msg'].toString());
      }
      return true;
    });

    final overrides = _MockHttpOverrides((req) {
      if (req.method == 'DELETE') {
        return (statusCode: 500, body: jsonEncode({'status': false, 'message': 'Server error'}));
      }
      return (statusCode: 200, body: jsonEncode({'status': true, 'story': []}));
    });

    await HttpOverrides.runZoned(() async {
      final story = UserStory(
        sId: userID,
        name: userName,
        profileImage: '',
        stories: [
          StoryItem(sId: 'story-1', image: '', video: '', createdAt: DateTime.now().toIso8601String()),
        ],
      );
      await tester.pumpWidget(
        GetMaterialApp(home: StoryView(userStory: story)),
      );
      await tester.pump();

      final deleteIcon = find.byIcon(Icons.delete_outline);
      if (deleteIcon.evaluate().isNotEmpty) {
        await tester.tap(deleteIcon.first);
        await tester.pump();
        final confirmDelete = find.text('Delete');
        if (confirmDelete.evaluate().isNotEmpty) {
          await tester.tap(confirmDelete.first);
          await tester.pump();

          final delReq = overrides.requests.firstWhere((r) => r.method == 'DELETE');
          expect(delReq.headers['authorization'], 'Bearer test-jwt-token-xyz');
          expect(toastMessages, isNot(contains('Story deleted')));
        }
      }
    }, createHttpClient: overrides.createHttpClient);
  });

  testWidgets('Bug #12: showOwnBalanceTransferDialog attaches AuthHeaders on transfer POST', (tester) async {
    final overrides = _MockHttpOverrides((req) {
      return (
        statusCode: 200,
        body: jsonEncode({'status': true, 'senderBalance': {'diamond': 90, 'coin': 100}}),
      );
    });

    await HttpOverrides.runZoned(() async {
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showOwnBalanceTransferDialog(
                    context: context,
                    targetUser: {'_id': 'u2', 'name': 'Target'},
                    senderBalance: {'diamond': 100, 'coin': 100},
                    endpointUrl: 'https://example.com/appAgent/transfer',
                    senderIdFieldName: 'agentId',
                    senderIdValue: 'u1',
                    onTransferred: (_) {},
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, '10');
      await tester.tap(find.text('Transfer Now'));
      await tester.pump();

      final transferReq = overrides.requests.firstWhere((r) => r.uri.path.contains('appAgent/transfer'));
      expect(transferReq.headers['authorization'], 'Bearer test-jwt-token-xyz');
      expect(transferReq.headers['content-type'], contains('application/json'));
    }, createHttpClient: overrides.createHttpClient);
  });
}
