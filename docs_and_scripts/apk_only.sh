#!/bin/bash
L=/home/webintez-api-kklive/backups/apk_only.log
: > $L
export BOT=true
export PATH=/home/webintez-api-kklive/flutter-3.38.5-sdk/flutter/bin:$PATH
cd /home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/android && timeout 60 ./gradlew --stop >> $L 2>&1
cd ..
flutter build apk --release --no-pub --target-platform android-arm64 >> $L 2>&1
echo "APK_EXIT:$?" >> $L
cp build/app/outputs/flutter-apk/app-release.apk /home/webintez-api-kklive/royproduction-signing/RoyProduction-test.apk 2>>$L && echo copied >> $L
echo done >> $L
