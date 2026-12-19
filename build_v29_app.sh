#!/bin/bash
set -e
LOG=/home/webintez-api-kklive/backups/build_v29_app.log
: > $LOG

echo "Starting build v29 (official google-services.json, in.royproduction.app, Target SDK 36) at $(date)" >> $LOG

export BOT=true
export ANDROID_HOME=/home/webintez-api-kklive/android-sdk
export ANDROID_SDK_ROOT=/home/webintez-api-kklive/android-sdk
export PATH=/home/webintez-api-kklive/flutter-3.38.5-sdk/flutter/bin:$PATH
T=/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo

cd $T

echo "Stopping stale Gradle daemons..." >> $LOG
cd android && timeout 60 ./gradlew --stop >> $LOG 2>&1 || true
cd $T

echo "Cleaning Gradle cache and Flutter build directory..." >> $LOG
rm -rf /root/.gradle/caches/*
flutter clean >> $LOG 2>&1
df -h / >> $LOG 2>&1

echo "Running flutter pub get..." >> $LOG
flutter pub get >> $LOG 2>&1

echo "Building Play Store Release AAB (v1.0.29+29, API 36)..." >> $LOG
flutter build appbundle --release --no-pub >> $LOG 2>&1
echo "AAB_BUILD_EXIT:$?" >> $LOG

echo "Building Release APK (v1.0.29+29)..." >> $LOG
flutter build apk --release --no-pub >> $LOG 2>&1
echo "APK_BUILD_EXIT:$?" >> $LOG

AAB_SRC=$T/build/app/outputs/bundle/release/app-release.aab
APK_SRC=$T/build/app/outputs/flutter-apk/app-release.apk

DIR1=/home/webintez-api-kklive/royproduction-signing
DIR2=/home/dipak/royproduction-builds
DIR3=/home/dipak/web/royproduction.in/public_html/downloads

AAB_NAME=RoyProduction-in.royproduction.app-v1.0.29+29-release.aab
APK_NAME=RoyProduction-in.royproduction.app-v1.0.29+29.apk

cp $AAB_SRC $DIR1/$AAB_NAME
cp $APK_SRC $DIR1/$APK_NAME

cp $AAB_SRC $DIR2/$AAB_NAME
cp $APK_SRC $DIR2/$APK_NAME
chown -R dipak:dipak $DIR2

cp $AAB_SRC $DIR3/$AAB_NAME
cp $APK_SRC $DIR3/$APK_NAME
chown -R dipak:dipak $DIR3
chmod -R 755 $DIR3

echo "Stopping Gradle daemons & cleaning cache to preserve VPS disk space..." >> $LOG
cd $T/android && timeout 60 ./gradlew --stop >> $LOG 2>&1 || true
rm -rf /root/.gradle/caches/*
df -h / >> $LOG 2>&1
echo "ALL_DONE_V29:0" >> $LOG
