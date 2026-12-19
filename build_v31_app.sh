#!/bin/bash
set -e
LOG=/home/webintez-api-kklive/backups/build_v31_app.log
: > $LOG

echo "Starting build v31 (GMA SDK 24.1.0 + deep-link share fix + seat user IDs, in.royproduction.app) at $(date)" >> $LOG

export BOT=true
export ANDROID_HOME=/home/webintez-api-kklive/android-sdk
export ANDROID_SDK_ROOT=/home/webintez-api-kklive/android-sdk
export PATH=/home/webintez-api-kklive/flutter-3.38.5-sdk/flutter/bin:$PATH
T=/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo

cd $T

echo "Stopping Gradle daemons..." >> $LOG
cd android && timeout 60 ./gradlew --stop >> $LOG 2>&1 || true
cd $T

echo "Cleaning old Flutter build..." >> $LOG
flutter clean >> $LOG 2>&1
df -h / >> $LOG 2>&1

echo "Running flutter pub get..." >> $LOG
flutter pub get >> $LOG 2>&1

# Ensure targetSdkVersion 36 for Play Store AAB
sed -i 's/targetSdkVersion 34/targetSdkVersion 36/g' $T/android/app/build.gradle

echo "Building Play Store Release AAB (v1.0.31+31, Target SDK 36)..." >> $LOG
flutter build appbundle --release --no-pub >> $LOG 2>&1
echo "AAB_BUILD_EXIT:$?" >> $LOG

# Build universal sideload Release APK with Target SDK 34 (compatible with Android 14/15 phones)
sed -i 's/targetSdkVersion 36/targetSdkVersion 34/g' $T/android/app/build.gradle
echo "Building Universal Sideload Release APK (v1.0.31+31, Target SDK 34)..." >> $LOG
flutter build apk --release --no-pub >> $LOG 2>&1
echo "APK_BUILD_EXIT:$?" >> $LOG
# Restore targetSdkVersion 36 in build.gradle for Play Store
sed -i 's/targetSdkVersion 34/targetSdkVersion 36/g' $T/android/app/build.gradle

AAB_SRC=$T/build/app/outputs/bundle/release/app-release.aab
APK_SRC=$T/build/app/outputs/flutter-apk/app-release.apk

DIR1=/home/webintez-api-kklive/royproduction-signing
DIR2=/home/dipak/royproduction-builds
DIR3=/home/dipak/web/royproduction.in/public_html/downloads

AAB_NAME=RoyProduction-in.royproduction.app-v1.0.31+31-release.aab
APK_NAME=RoyProduction-in.royproduction.app-v1.0.31+31.apk

cp $AAB_SRC $DIR1/$AAB_NAME
cp $APK_SRC $DIR1/$APK_NAME

cp $AAB_SRC $DIR2/$AAB_NAME
cp $APK_SRC $DIR2/$APK_NAME
chown -R dipak:dipak $DIR2

cp $AAB_SRC $DIR3/$AAB_NAME
cp $APK_SRC $DIR3/$APK_NAME
rm -f $DIR3/RoyProduction.apk
cp $APK_SRC $DIR3/RoyProduction.apk
chown -R dipak:dipak $DIR3
chmod -R 755 $DIR3

echo "Stopping Gradle daemons & cleaning cache..." >> $LOG
cd $T/android && timeout 60 ./gradlew --stop >> $LOG 2>&1 || true
sleep 2
rm -rf /root/.gradle/caches/* 2>/dev/null || true
df -h / >> $LOG 2>&1
echo "ALL_DONE_V31:0" >> $LOG
