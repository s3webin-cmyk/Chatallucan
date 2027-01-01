import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'package:chat_all_u_can/app/API_Models/family_model.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'package:chat_all_u_can/app/API_Services/login_services.dart';
import 'package:chat_all_u_can/app/Branch_IO/delete_account_controller.dart';
import 'package:chat_all_u_can/app/PaymentMethod/stripe_pay.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/Coins/controllers/coins_controller.dart';
import 'package:chat_all_u_can/app/modules/Coins/views/DiamondExchangeTab.dart';
import 'package:chat_all_u_can/app/modules/Coins/views/MyWalletView.dart';
import 'package:chat_all_u_can/app/modules/Coins/views/WithdrawalRequestView.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/BlockedUserController.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/WithdrawalController.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/family_controller.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/AdminDashboardScreen.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/AgencyDashboardScreen.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/Backpack_View.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/CloseFriendsScreen.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/FamilyView.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/home_controller.dart';

typedef _RecordedReq = ({Uri uri, String method, Map<String, String> headers, String body});
typedef _Responder = FutureOr<({int statusCode, String body})> Function(_RecordedReq req);

class _MockHttpOverrides extends HttpOverrides {
  final _Responder responder;
  final List<_RecordedReq> requests = [];

  _MockHttpOverrides(this.responder);

  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockHttpClient(this);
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
  Future<HttpClientRequest> deleteUrl(Uri url) => openUrl('DELETE', url);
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
  final _MockHttpOverrides overrides;
  final List<int> _bodyBytes = [];

  _MockHttpClientRequest(this.uri, this.method, this.overrides);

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
  void add(List<int> data) => _bodyBytes.addAll(data);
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
    final rec = (
      uri: uri,
      method: method,
      headers: headers.toFlatMap(),
      body: utf8.decode(_bodyBytes),
    );
    overrides.requests.add(rec);
    final res = await overrides.responder(rec);
    return _MockHttpClientResponse(res.statusCode, utf8.encode(res.body));
  }

  @override
  Future<HttpClientResponse> get done => close();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpHeaders implements HttpHeaders {
  final Map<String, List<String>> _map = {};

  Map<String, String> toFlatMap() => _map.map((k, v) => MapEntry(k, v.join(',')));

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
  void forEach(void Function(String name, List<String> values) action) => _map.forEach(action);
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
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;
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

class _FakeWalletPlan {
  final String? currencySymbol;
  _FakeWalletPlan(this.currencySymbol);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (MethodCall call) async => '/tmp/chatallucan_ape_test');
    const prefsChannel = MethodChannel('plugins.flutter.io/shared_preferences');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(prefsChannel, (MethodCall call) async {
      if (call.method == 'getAll') return <String, Object>{};
      return true;
    });
    const razorpayChannel = MethodChannel('razorpay_flutter');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(razorpayChannel, (MethodCall call) async => null);
    const toastChannel = MethodChannel('PonnamKarthik/fluttertoast');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(toastChannel, (MethodCall call) async => true);

    await GetStorage.init();
  });

  setUp(() {
    Get.reset();
    Get.testMode = true;
    AuthHeaders.clearToken();
    userID = 'u_owner_1';
    userName = 'Owner';
    userCoins.value = 100;
    userDiamond.value = 50;
    userVipLevel.value = 0;
    isAppAdmin.value = false;
    isAppAgent.value = false;
  });

  // Critical #2 & #3
  test('Critical #2/#3: client ships no Agora certificate or direct Stripe secret key call', () {
    expect(appCertificate, isEmpty);
    final stripeSrc = File('lib/app/PaymentMethod/stripe_pay.dart').readAsStringSync();
    expect(stripeSrc, isNot(contains('api.stripe.com')));
    expect(stripeSrc, isNot(contains('stripSecrateKey')));
    expect(stripeSrc, contains('coinPlan/createStripeIntent'));

    final splashSrc = File('lib/app/modules/Splash_Screen/controllers/splash_screen_controller.dart').readAsStringSync();
    expect(splashSrc, isNot(contains('stripSecrateKey =')));
    expect(splashSrc, isNot(contains('setting.agoraCertificate')));

    final payloadInr = StripeService.buildIntentPayload(
      coinPlanId: 'plan_inr_1',
      userId: 'user_1',
      currency: 'inr',
    );
    expect(payloadInr, {'coinPlanId': 'plan_inr_1', 'userId': 'user_1', 'currency': 'INR'});
    expect(StripeService.merchantCountryCodeForCurrency('INR'), 'IN');
    expect(StripeService.merchantCountryCodeForCurrency('USD'), 'US');
  });

  // High #1 & Low #9
  test('High #1 & Low #9: AuthHeaders and LoginServices persist JWT and safe-parse balances', () {
    expect(AuthHeaders.headers().containsKey('Authorization'), isFalse);

    LoginServices.persistSessionFromResponse({
      'status': true,
      'token': 'jwt.abc.123',
      'user': {
        '_id': 'u_99',
        'name': 'Alice',
        'coin': '250.9',
        'diamond': null,
        'vipLevel': '3',
        'vipCoinBalance': 42.5,
        'starBalance': '7',
        'isVip': true,
      },
    });

    expect(AuthHeaders.token, 'jwt.abc.123');
    expect(AuthHeaders.headers()['Authorization'], 'Bearer jwt.abc.123');
    expect(AuthHeaders.headers(json: true)['Content-Type'], contains('application/json'));
    expect(userID, 'u_99');
    expect(userCoins.value, 250);
    expect(userDiamond.value, 0);
    expect(userVipLevel.value, 3);
    expect(userVipCoins.value, 42);
    expect(userVipStars.value, 7);

    expect(LoginServices.parseSafeInt('invalid'), 0);
    expect(LoginServices.parseSafeInt(19.9), 19);
    expect(LoginServices.parseSafeInt(null, fallback: 5), 5);

    AuthHeaders.clearToken();
    expect(AuthHeaders.token, isEmpty);
    expect(AuthHeaders.headers().containsKey('Authorization'), isFalse);
  });

  // High #20: Fail closed on network error in Admin & Agency dashboards
  testWidgets('High #20: AdminDashboardScreen and AgencyDashboardScreen fail closed on network error', (tester) async {
    isAppAdmin.value = true;
    isAppAgent.value = true;
    getstorage.write('UserEmail', 'droy1998dipak@gmail.com');

    final failMock = _MockHttpOverrides((req) {
      throw const SocketException('Network unreachable');
    });

    await HttpOverrides.runZoned(() async {
      await tester.pumpWidget(const GetMaterialApp(home: AdminDashboardScreen()));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(isAppAdmin.value, isFalse, reason: 'AdminDashboard must fail closed on network error');

      await tester.pumpWidget(const GetMaterialApp(home: AgencyDashboardScreen()));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(isAppAgent.value, isFalse, reason: 'AgencyDashboard must fail closed on network error');
    }, createHttpClient: failMock.createHttpClient);
  });

  // High #22: CloseFriendsScreen uses backend keys
  testWidgets('High #22: CloseFriendsScreen renders occupiedFriends with profileImage and relationType', (tester) async {
    AuthHeaders.saveToken('cf_jwt');
    final mock = _MockHttpOverrides((req) {
      if (req.uri.path.endsWith('/user/closeFriendsDashboard')) {
        return (
          statusCode: 200,
          body: jsonEncode({
            'status': true,
            'unlockedSeats': 4,
            'honorLevel': 2,
            'honorMonthValue': 98000,
            'occupiedFriends': [
              {
                'slotIndex': 0,
                'userId': 'f_1',
                'name': 'MayaSoulmate',
                'profileImage': '',
                'intimacyPoints': 1750,
                'relationType': 'Soulmate',
              },
            ],
          }),
        );
      }
      return (statusCode: 200, body: jsonEncode({'status': false}));
    });

    await HttpOverrides.runZoned(() async {
      await tester.pumpWidget(const GetMaterialApp(home: CloseFriendsScreen()));
      await tester.pumpAndSettle(const Duration(milliseconds: 200));
      expect(find.text('MayaSoulmate'), findsOneWidget);
      expect(find.text('Soulmate'), findsOneWidget);
      expect(find.text('1750'), findsOneWidget);
    }, createHttpClient: mock.createHttpClient);

    expect(mock.requests.first.headers['authorization'], 'Bearer cf_jwt');
  });

  // Medium #11: Currency resolution, VIP-0 conversion card hidden, controller dispose
  testWidgets('Medium #11: CoinsController currency resolution, MyWalletView hides VIP card at VIP 0, views dispose cleanly',
      (tester) async {
    expect(CoinsController.resolvePlanCurrency(_FakeWalletPlan('₹')), 'INR');
    expect(CoinsController.resolvePlanCurrency(_FakeWalletPlan('€')), 'EUR');
    expect(CoinsController.resolvePlanCurrency(_FakeWalletPlan('£')), 'GBP');
    expect(CoinsController.resolvePlanCurrency(_FakeWalletPlan('\$')), 'USD');
    expect(CoinsController.resolvePlanCurrency(_FakeWalletPlan(null)), 'USD');

    final mock = _MockHttpOverrides((req) => (statusCode: 200, body: jsonEncode({'status': true, 'data': {}})));
    await HttpOverrides.runZoned(() async {
      userVipLevel.value = 0;
      await tester.pumpWidget(const GetMaterialApp(home: MyWalletView()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('VIP Star & VIP Coin Exchange'), findsNothing);

      userVipLevel.value = 2;
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('VIP Star & VIP Coin Exchange'), findsOneWidget);

      await tester.pumpWidget(const GetMaterialApp(home: WithdrawalRequestView()));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: DiamondExchangeTab())));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    }, createHttpClient: mock.createHttpClient);
  });

  // Medium #18: Family Kick hits POST /family/kick with AuthHeaders
  testWidgets('Medium #18: FamilyView Kick button calls POST /family/kick with bearer token', (tester) async {
    AuthHeaders.saveToken('fam_jwt');
    final mock = _MockHttpOverrides((req) {
      if (req.uri.path.endsWith('/family/kick')) {
        return (statusCode: 200, body: jsonEncode({'status': true, 'message': 'Removed'}));
      }
      if (req.uri.path.endsWith('/family/my')) {
        return (
          statusCode: 200,
          body: jsonEncode({
            'status': true,
            'family': {
              '_id': 'fam_42',
              'name': 'Champions',
              'ownerId': userID,
              'level': 3,
              'members': [
                {'userId': userID, 'name': 'Owner', 'role': 'owner', 'profileImage': ''},
                {'userId': 'm_99', 'name': 'Rookie', 'role': 'member', 'profileImage': ''},
              ],
            },
          }),
        );
      }
      return (statusCode: 200, body: jsonEncode({'status': true, 'families': []}));
    });

    await HttpOverrides.runZoned(() async {
      final famCtrl = Get.put(FamilyController());
      famCtrl.isLoading.value = false;
      famCtrl.myFamily.value = Family(
        id: 'fam_42',
        name: 'Champions',
        ownerId: userID,
        level: 3,
        members: [
          Member(userId: userID, name: 'Owner', role: 'owner', profileImage: ''),
          Member(userId: 'm_99', name: 'Rookie', role: 'member', profileImage: ''),
        ],
      );

      await tester.pumpWidget(const GetMaterialApp(home: FamilyView()));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byIcon(Icons.remove_circle_outline));
      await tester.pumpAndSettle(const Duration(milliseconds: 200));
      await tester.tap(find.text('Kick'));
      await tester.pumpAndSettle(const Duration(milliseconds: 200));
    }, createHttpClient: mock.createHttpClient);

    final kickReqs = mock.requests.where((r) => r.uri.path.endsWith('/family/kick')).toList();
    expect(kickReqs, hasLength(1));
    expect(kickReqs.first.headers['authorization'], 'Bearer fam_jwt');
    expect(jsonDecode(kickReqs.first.body), {
      'familyId': 'fam_42',
      'memberId': 'm_99',
      'userId': userID,
    });
  });

  // Medium #20, #21, #22 & Low #9 static/unit checks
  test('Medium #20/#21/#22 & Low #9: source & helper contracts', () {
    // DeleteAccountController status check
    expect(DeleteAccountController.isDeleteSuccess(200, jsonEncode({'status': true})), isTrue);
    expect(DeleteAccountController.isDeleteSuccess(200, jsonEncode({'status': false})), isFalse);
    expect(DeleteAccountController.isDeleteSuccess(500, jsonEncode({'status': true})), isFalse);

    // BackpackView no hardcoded frame_silver
    final backpackSrc = File('lib/app/modules/User_Profile/views/Backpack_View.dart').readAsStringSync();
    expect(backpackSrc, isNot(contains("'frame_silver'")));

    // FramesStoreView strict VIP 5 gate
    final framesSrc = File('lib/app/modules/User_Profile/views/FramesStoreView.dart').readAsStringSync();
    expect(framesSrc, isNot(contains('profile["isVip"] == true && vipLvl >= 1')));
    expect(framesSrc, contains('return vipLvl >= 5;'));

    // AvatarFramePickerSheet persists & refreshes profile
    final pickerSrc = File('lib/app/modules/User_Profile/views/AvatarFramePickerSheet.dart').readAsStringSync();
    expect(pickerSrc, contains('getstorage.write("equippedEntryAnimation", animId)'));
    expect(pickerSrc, contains('profileget()'));

    // SecondUserProfile disposes _tabController, sends real direct gift, sets selected report reason
    final secondSrc = File('lib/app/modules/User_Profile/views/second_user_profile.dart').readAsStringSync();
    expect(secondSrc, contains('_tabController.dispose()'));
    expect(secondSrc, contains('user/sendDirectGift'));
    expect(secondSrc, contains('userProfileController.report.value = reason'));

    // My_Account writes 0 not "" and clears authToken
    final myAccSrc = File('lib/app/modules/User_Profile/views/My_Account.dart').readAsStringSync();
    expect(myAccSrc, isNot(contains('getstorage.write("UserCoins", "")')));
    expect(myAccSrc, isNot(contains('getstorage.write("userDiamond", "")')));
    expect(myAccSrc, contains('AuthHeaders.clearToken()'));

    // Request_Verification disposes nameController and checks status == true
    final reqVerSrc = File('lib/app/modules/User_Profile/views/Request_Verification.dart').readAsStringSync();
    expect(reqVerSrc, contains('nameController.dispose()'));
    expect(reqVerSrc, contains('parsed["status"] == true'));

    // AdminDashboardScreen disposes dialog controllers
    final adminSrc = File('lib/app/modules/User_Profile/views/AdminDashboardScreen.dart').readAsStringSync();
    expect(adminSrc, contains('nameCtrl.dispose()'));
    expect(adminSrc, contains('titleController.dispose()'));
    expect(adminSrc, contains('reasonCtrl.dispose()'));
  });

  // Medium #21: BackpackView starts with 0 owned frames when server returns []
  testWidgets('Medium #21: BackpackView does not auto-grant unowned frame_silver', (tester) async {
    userVipLevel.value = 0;
    isAppAdmin.value = false;
    final mock = _MockHttpOverrides((req) {
      if (req.uri.path.endsWith('/user/profile')) {
        return (
          statusCode: 200,
          body: jsonEncode({
            'status': true,
            'userProfile': {
              'purchasedFrames': [],
              'purchasedChatBubbles': [],
              'currentFrame': '',
            },
          }),
        );
      }
      return (statusCode: 200, body: jsonEncode({'status': true, 'bubbles': []}));
    });

    await HttpOverrides.runZoned(() async {
      await tester.pumpWidget(const GetMaterialApp(home: BackpackView()));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Owned: 0'), findsOneWidget);
    }, createHttpClient: mock.createHttpClient);
  });

  // Low #6 & Low #8
  test('Low #6 & Low #8: WithdrawalController, BlockedUserController, and HomeController safety', () async {
    final wCtrl = WithdrawalController();
    expect(wCtrl.getHintText(), 'Select an option from the dropdown');
    wCtrl.onClose();

    final mock = _MockHttpOverrides((req) => (statusCode: 500, body: 'Server error'));
    await HttpOverrides.runZoned(() async {
      final bCtrl = BlockedUserController();
      await bCtrl.blockuserData();
      expect(bCtrl.isLoading.value, isFalse);

      final hCtrl = HomeController();
      await hCtrl.thumbList();
      expect(hCtrl.isLoading.value, isFalse);
      expect(hCtrl.userThumbListModel.value?.user ?? [], isEmpty,
          reason: 'HomeController must not inject hardcoded Pexels dummy users');
    }, createHttpClient: mock.createHttpClient);
  });
}
