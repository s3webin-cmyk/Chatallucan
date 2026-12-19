import 'dart:io';
void main() {
  var f1 = File('lib/pages/home/livestreaming_pages/live_streaming_page.dart');
  var s1 = f1.readAsStringSync();
  s1 = s1.replaceAll('bool visibleAudienceKeyBoard = false;', 'bool visibleAudienceKeyBoard = false;\n  bool _privateLiveAlertShown = false;');
  f1.writeAsStringSync(s1);
}
