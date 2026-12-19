#!/bin/bash
# Creates the Roy Production upload keystore (once) and points key.properties at it.
set -e
A=/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/android
OUT=/home/webintez-api-kklive/royproduction-signing
mkdir -p "$OUT"; chmod 700 "$OUT"
if [ ! -f "$OUT/royproduction-upload.jks" ]; then
  PASS=$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 20)
  keytool -genkeypair -v -keystore "$OUT/royproduction-upload.jks" -alias royproduction \
    -keyalg RSA -keysize 2048 -validity 10000 -storepass "$PASS" -keypass "$PASS" \
    -dname "CN=Roy Production, OU=Mobile, O=Roy Production, L=India, ST=India, C=IN"
  printf "storePassword=%s\nkeyPassword=%s\nkeyAlias=royproduction\nstoreFile=%s\n" "$PASS" "$PASS" "$OUT/royproduction-upload.jks" > "$OUT/key.properties"
  chmod 600 "$OUT/key.properties"
fi
[ -f "$A/key.properties.alivedream.bak" ] || cp "$A/key.properties" "$A/key.properties.alivedream.bak"
cp "$OUT/key.properties" "$A/key.properties"
echo KEYSTORE_READY
STOREPASS=$(grep '^storePassword=' "$OUT/key.properties" | cut -d= -f2)
keytool -list -v -keystore "$OUT/royproduction-upload.jks" -storepass "$STOREPASS" | grep -E "SHA1|SHA256"
