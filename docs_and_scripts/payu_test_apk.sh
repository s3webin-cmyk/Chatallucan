#!/bin/bash
B=/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/backend
BK=/home/webintez-api-kklive/backups
L=$BK/payu_test.log
: > $L
E=$B/.env
cp $E $BK/backend.env.live-payu.bak
grep -E '^PAYU_(BASE|INFO_URL)=' $E | sed 's/^/orig: /' >> $L
sed -i -E 's|^PAYU_KEY=.*|PAYU_KEY=B5RA8j|; s|^PAYU_SALT=.*|PAYU_SALT=yD16F7Gnwp848FGiQIzBy4um4ZFBsevY|; s|^PAYU_BASE=.*|PAYU_BASE=https://test.payu.in/_payment|; s|^PAYU_INFO_URL=.*|PAYU_INFO_URL=https://test.payu.in/merchant/postservice.php?form=2|' $E
grep -E '^PAYU_(KEY|BASE|INFO_URL)=' $E >> $L
timeout 40 pm2 restart kklive-api --update-env > /dev/null 2>&1; echo "pm2 $?" >> $L
sleep 8
echo "api: $(curl -s -o /dev/null -w '%{http_code}' --max-time 10 https://api.royproduction.in/payu/result?status=success)" >> $L
echo "build start" >> $L
export BOT=true
export PATH=/home/webintez-api-kklive/flutter-3.38.5-sdk/flutter/bin:$PATH
cd /home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo
flutter build apk --release --no-pub --target-platform android-arm64 >> $L 2>&1
echo "APK_EXIT:$?" >> $L
mkdir -p /home/webintez-api-kklive/royproduction-signing
cp build/app/outputs/flutter-apk/app-release.apk /home/webintez-api-kklive/royproduction-signing/RoyProduction-test.apk 2>>$L && echo copied >> $L
ls -la /home/webintez-api-kklive/royproduction-signing >> $L
echo done >> $L
