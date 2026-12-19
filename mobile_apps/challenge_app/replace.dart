import 'dart:io';

void main() {
  var dir = Directory('lib');
  if (dir.existsSync()) {
    for (var file in dir.listSync(recursive: true)) {
      if (file is File && file.path.endsWith('.dart')) {
        var content = file.readAsStringSync();
        if (content.contains('package:challenge')) {
          file.writeAsStringSync(content.replaceAll('package:challenge', 'package:belkash'));
          print('Updated ${file.path}');
        }
      }
    }
  }
}
