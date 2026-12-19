#!/bin/bash
set -e
LOG=/home/webintez-api-kklive/backups/build_v27.log
: > $LOG

echo "Starting build v27 Target SDK 34 at $(date)" >> $LOG

export BOT=true
export ANDROID_HOME=/home/webintez-api-kklive/android-sdk
export ANDROID_SDK_ROOT=/home/webintez-api-kklive/android-sdk
export PATH=/home/webintez-api-kklive/flutter-3.38.5-sdk/flutter/bin:$PATH
T=/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo

cd $T

echo "Stopping Gradle daemons..." >> $LOG
cd android && timeout 60 ./gradlew --stop >> $LOG 2>&1 || true
cd $T

echo "Building Release AAB..." >> $LOG
flutter build appbundle --release --no-pub >> $LOG 2>&1
echo "AAB_BUILD_EXIT:$?" >> $LOG

echo "Building Universal Release APK..." >> $LOG
flutter build apk --release --no-pub >> $LOG 2>&1
echo "APK_BUILD_EXIT:$?" >> $LOG

APK_SRC=$T/build/app/outputs/flutter-apk/app-release.apk
AAB_SRC=$T/build/app/outputs/bundle/release/app-release.aab

DIR1=/home/webintez-api-kklive/royproduction-signing
DIR2=/home/dipak/royproduction-builds
DIR3=/home/dipak/web/royproduction.in/public_html/downloads
DIR4=/home/dipak/web/alivedream.in/public_html/downloads

mkdir -p $DIR1 $DIR2 $DIR3 $DIR4

cp $APK_SRC $DIR1/RoyProduction.apk
cp $APK_SRC $DIR1/RoyProduction-test.apk
cp $AAB_SRC $DIR1/RoyProduction-v1.0.27+27-release.aab

cp $APK_SRC $DIR2/RoyProduction.apk
cp $APK_SRC $DIR2/RoyProduction-test.apk
cp $AAB_SRC $DIR2/RoyProduction-v1.0.27+27-release.aab
chown -R dipak:dipak $DIR2

rm -f $DIR3/RoyProduction.apk
cp $APK_SRC $DIR3/RoyProduction.apk
cp $APK_SRC $DIR3/RoyProduction-test.apk
cp $AAB_SRC $DIR3/RoyProduction-v1.0.27+27-release.aab
chown -R dipak:dipak $DIR3
chmod -R 755 $DIR3

rm -f $DIR4/RoyProduction.apk
cp $APK_SRC $DIR4/RoyProduction.apk
cp $APK_SRC $DIR4/RoyProduction-test.apk
cp $AAB_SRC $DIR4/RoyProduction-v1.0.27+27-release.aab
chown -R dipak:dipak $DIR4
chmod -R 755 $DIR4

echo "SUCCESS: All builds compiled, signed, and deployed!" >> $LOG
