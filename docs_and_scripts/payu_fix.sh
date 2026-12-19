#!/bin/bash
E=/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/backend/.env
sed -i -E 's|^PAYU_BASE=.*|PAYU_BASE=https://test.payu.in|; s|^PAYU_INFO_URL=.*|PAYU_INFO_URL=https://test.payu.in/merchant/postservice?form=2|' $E
timeout 40 pm2 restart kklive-api --update-env > /dev/null 2>&1
sleep 6
grep -E '^PAYU_(BASE|INFO_URL)=' $E > /home/webintez-api-kklive/backups/payu_fix.log
echo "pm2 $? api: $(curl -s -o /dev/null -w '%{http_code}' --max-time 10 https://api.royproduction.in/payu/result?status=success)" >> /home/webintez-api-kklive/backups/payu_fix.log
