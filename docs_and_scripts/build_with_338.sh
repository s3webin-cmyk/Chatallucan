#!/bin/bash
# Download Flutter 3.38.5 (Dart 3.10), then build the signed AAB.
B=/home/webintez-api-kklive
export BOT=true ANDROID_HOME=$B/android-sdk ANDROID_SDK_ROOT=$B/android-sdk
cd $B
if [ ! -x flutter-3.38.5-sdk/flutter/bin/flutter ]; then
  curl -fL -s --retry 3 -o flutter_3.38.5.tar.xz https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.38.5-stable.tar.xz || { echo DL_FAILED; exit 1; }
  mkdir -p flutter-3.38.5-sdk && tar -xJf flutter_3.38.5.tar.xz -C flutter-3.38.5-sdk || { echo UNPACK_FAILED; exit 1; }
fi
git config --global --add safe.directory $B/flutter-3.38.5-sdk/flutter
export PATH=$B/flutter-3.38.5-sdk/flutter/bin:$PATH
cd $B/htdocs/api.kklive.webintez.com/tindo
flutter pub get && flutter build appbundle --release --no-pub
echo BUILD_EXIT:$?
