#!/bin/bash
set -e
L=/home/webintez-api-kklive/backups/rebuild_payu_logo.log
: > $L

echo "Starting build at $(date)" >> $L
export BOT=true
export PATH=/home/webintez-api-kklive/flutter-3.38.5-sdk/flutter/bin:$PATH
T=/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo
cd $T

# Stop gradle daemons to ensure fresh clean build with new assets
cd android && ./gradlew --stop >> $L 2>&1 || true
cd $T

echo "Building APK..." >> $L
flutter build apk --release --no-pub --target-platform android-arm64 >> $L 2>&1
echo "APK_DONE:$?" >> $L

echo "Building AAB..." >> $L
flutter build appbundle --release --no-pub >> $L 2>&1
echo "AAB_DONE:$?" >> $L

# Destination directories
DIR1=/home/webintez-api-kklive/royproduction-signing
DIR2=/home/dipak/royproduction-builds
DIR3=/home/dipak/web/alivedream.in/public_html/downloads

mkdir -p $DIR1 $DIR2 $DIR3

APK_SRC=$T/build/app/outputs/flutter-apk/app-release.apk
AAB_SRC=$T/build/app/outputs/bundle/release/app-release.aab

cp $APK_SRC $DIR1/RoyProduction-test.apk
cp $AAB_SRC $DIR1/RoyProduction-v1.0.25+25-release.aab

cp $APK_SRC $DIR2/RoyProduction-test.apk
cp $AAB_SRC $DIR2/RoyProduction-v1.0.25+25-release.aab
chown -R dipak:dipak $DIR2

cp $APK_SRC $DIR3/RoyProduction-test.apk
cp $AAB_SRC $DIR3/RoyProduction-v1.0.25+25-release.aab
chown -R dipak:dipak $DIR3
chmod -R 755 $DIR3

echo "ALL_FINISHED:0" >> $L
