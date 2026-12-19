#!/bin/bash
# Rebrand static landing pages: Alive Dream -> Roy Production, domains -> royproduction.in
B=/home/webintez-api-kklive
T=$B/htdocs/api.kklive.webintez.com
LOGO=$T/royproduction-brand/logo-1024.png
DIRS="/home/dipak/web/alivedream.in/public_html $T/landing $T/landing-live"
tar czf $B/backups/landing-pre-rebrand-$(date +%s).tgz $DIRS 2>/dev/null
for D in $DIRS; do
  [ -d "$D" ] || continue
  convert "$LOGO" -resize 512x512 -quality 92 "$D/assets/logo.jpeg" 2>/dev/null || convert "$LOGO" -resize 512x512 -quality 92 "$D/logo.jpeg"
  convert "$LOGO" -resize 64x64 "$D/favicon.png" 2>/dev/null
  for f in "$D"/*.html; do
    sed -i \
      -e 's#https://api\.alivedream\.in#https://api.royproduction.in#g' \
      -e 's#https://admin\.alivedream\.in#https://admin.royproduction.in#g' \
      -e 's#https://alivedream\.in#https://royproduction.in#g' \
      -e 's#https://livestreaming\.alivedream\.in#https://livestreaming.royproduction.in#g' \
      -e 's#support@kklive\.webintez\.com#support@royproduction.in#g' \
      -e 's#@alivedream\.in#@royproduction.in#g' \
      -e 's#Alive Dreams#Roy Production#g' \
      -e 's#Alive Dream#Roy Production#g' \
      -e 's#KKLive#Roy Production#g' \
      -e 's#alivedream\.in#royproduction.in#g' \
      "$f"
    grep -q 'rel="icon"' "$f" || sed -i 's#</head>#    <link rel="icon" type="image/png" href="favicon.png">\n</head>#' "$f"
  done
  echo "done $D"
done
echo REBRAND_SITE_DONE
