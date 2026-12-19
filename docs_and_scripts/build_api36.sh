#!/bin/bash
set -e
L=/home/webintez-api-kklive/backups/build_api36.log
: > $L

echo "Starting build API 36 at $(date)" >> $L
export BOT=true
export PATH=/home/webintez-api-kklive/flutter-3.38.5-sdk/flutter/bin:$PATH
T=/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo
cd $T

# Clean flutter build cache to ensure manifest & version bump are recompiled fresh
flutter clean >> $L 2>&1
flutter pub get >> $L 2>&1

echo "Building AAB (target API 36, version code 26)..." >> $L
flutter build appbundle --release --no-pub >> $L 2>&1
echo "AAB_DONE:$?" >> $L

echo "Building APK (target API 36, version code 26)..." >> $L
flutter build apk --release --no-pub --target-platform android-arm64 >> $L 2>&1
echo "APK_DONE:$?" >> $L

# Destination directories
DIR1=/home/webintez-api-kklive/royproduction-signing
DIR2=/home/dipak/royproduction-builds
DIR3=/home/dipak/web/alivedream.in/public_html/downloads

mkdir -p $DIR1 $DIR2 $DIR3

AAB_SRC=$T/build/app/outputs/bundle/release/app-release.aab
APK_SRC=$T/build/app/outputs/flutter-apk/app-release.apk

cp $AAB_SRC $DIR1/RoyProduction-v1.0.26+26-release.aab
cp $AAB_SRC $DIR1/RoyProduction-v1.0.25+25-release.aab
cp $APK_SRC $DIR1/RoyProduction-test.apk

cp $AAB_SRC $DIR2/RoyProduction-v1.0.26+26-release.aab
cp $AAB_SRC $DIR2/RoyProduction-v1.0.25+25-release.aab
cp $APK_SRC $DIR2/RoyProduction-test.apk
chown -R dipak:dipak $DIR2

cp $AAB_SRC $DIR3/RoyProduction-v1.0.26+26-release.aab
cp $AAB_SRC $DIR3/RoyProduction-v1.0.25+25-release.aab
cp $APK_SRC $DIR3/RoyProduction-test.apk
chown -R dipak:dipak $DIR3
chmod -R 755 $DIR3

echo "ALL_FINISHED:0" >> $L
