import 'dart:io';
import 'package:image/image.dart';

void main() {
  final imagePath = 'd:/challenge_app/Gemini_Generated_Image_kn3g4zkn3g4zkn3g.png';
  final imageFile = File(imagePath);
  if (!imageFile.existsSync()) {
    print('Image not found!');
    return;
  }
  
  final image = decodeImage(imageFile.readAsBytesSync());
  if (image == null) {
    print('Failed to decode image');
    return;
  }
  
  final resized = copyResize(image, width: 1024, height: 1024);
  
  final outPath = 'd:/challenge_app/assets/images/new_logo_resized.png';
  File(outPath).writeAsBytesSync(encodePng(resized));
  print('Resized image saved to ' + outPath);
}
