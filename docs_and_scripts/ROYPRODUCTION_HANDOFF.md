# Roy Production rebrand: handoff notes (paused 2026-11-02 ~11:23 UTC)

No secrets in this file. Passwords are in the files listed under "Secrets live here".

## Goal
Move the Alive Dream app and website to **royproduction.in**, rename the brand and company to **Roy Production**, use the new logo, add **PayU** payments, and produce a signed **.aab** for Google Play.

## Where things are
| Thing | Path |
|---|---|
| Flutter app (package `alive_dream`) | `/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo` |
| Node backend (pm2 `kklive-api`, port 3000) | `.../api.kklive.webintez.com/backend` |
| Static landing sources | `.../landing`, `.../landing-live` |
| Live website | `/home/dipak/web/alivedream.in/public_html` |
| Brand assets (logo 1024, 512 Play icon, favicon) | `.../api.kklive.webintez.com/royproduction-brand/` |
| Backups, build logs, scripts | `/home/webintez-api-kklive/backups/` |
| Flutter SDKs | `/home/webintez-api-kklive/flutter` (3.47.5, too new), `flutter-3.24.5-sdk` (too old), `flutter-3.35.7-sdk` (**use this**) |
| Android SDK | `/home/webintez-api-kklive/android-sdk` |

`/home/s3web` is a separate Laravel project and was not touched.

## DONE
1. **DNS (GoDaddy)**: A records for `@`, `www`, `api`, `admin`, `livestreaming` -> `187.126.125.196`. All resolve.
2. **Hestia (user `dipak`)**: the royproduction.in hosts are aliases of the existing alivedream.in web domains. Let's Encrypt SSL is issued, and all 5 hosts return 200 over valid HTTPS. The old alivedream.in hosts still work.
   - royproduction.in, www -> alivedream.in site
   - api -> api.alivedream.in (proxy to node :3000)
   - admin -> admin.alivedream.in
   - livestreaming -> livestreaming.alivedream.in
3. **App rebrand**: applicationId and namespace `in.royproduction.live`, label "Roy Production", MainActivity moved to `in/royproduction/live`. Dart URLs now use `api.royproduction.in` and `royproduction.in`. Display strings "Alive Dream" and "KKLive" now say "Roy Production". Launcher icons replaced at all sizes. Logo copy is at `tindo/assets/brand/royproduction_logo.png`.
   - Left on purpose: `Constant.SECRET_KEY` in `app_url.dart` (must match the backend), a test username "webintez", and iOS files.
4. **Landing pages**: rebranded and logo replaced in the 3 places above. Emails now point to `support@royproduction.in` (**no mailbox exists yet**). The APK download link now points at `api.royproduction.in/storage/apk/alivedream_v57.apk`, which is still the OLD Alive Dream APK.
5. **PayU backend (live)**: `backend/server/payu/{payu.model,payu.controller,payu.route}.js`, registered in `backend/index.js` at `/payu`.
   - Routes: `/payu/initiate`, `/payu/status`, `/payu/callback`, `/payu/webhook`, `/payu/result`.
   - Server-side hash, PayU reverse-hash check, confirmation through PayU `verify_payment`, atomic single credit by reusing `coinPlan.createHistory`.
   - Env vars in `backend/.env`: `PAYU_KEY`, `PAYU_SALT`, `PAYU_BASE`, `PAYU_INFO_URL`, `PUBLIC_API_URL`.
   - Tested: the API restarted fine and PayU accepted the key/salt signature. **No real payment has been tested yet.**
   - Backups of the originals: `backups/backend-index.js.bak`, `backups/backend.env.bak`.
6. **PayU Flutter**: `tindo/lib/app/PaymentMethod/payu_pay.dart` (PayuService plus a WebView checkout page). A PayU tile was added first in the payment sheet in `modules/Coins/controllers/coins_controller.dart`. `modules/User_Profile/views/Refill_coin.dart` has NOT been given PayU yet.
7. **Signing key**: new upload keystore created. `tindo/android/key.properties` now points to it. The old one is saved as `key.properties.alivedream.bak`.
   - **SHA-1: `3D:E6:58:AD:B7:5B:E2:65:C5:0A:27:58:AB:45:6D:8C:B4:E2:0B:7C`**
   - **SHA-256: `30:40:23:25:E5:E3:61:59:05:5F:76:B9:7F:6D:D6:F7:DB:49:E5:7F:F8:A8:A7:CB:3D:51:9E:9B:0F:D1:5A:03`**
8. **Firebase placeholder**: `android/app/google-services.json` got a copied client for `in.royproduction.live` (original saved as `.alivedream.bak`). It is a placeholder only.

## Secrets live here (back these up!)
- Keystore and passwords: `/home/webintez-api-kklive/royproduction-signing/` (`royproduction-upload.jks`, `key.properties`). **Losing it means you can't update the app on Play.**
- PayU key and salt: `backend/.env`.

## IN PROGRESS: building the AAB
The project's Android config was written for an older toolchain, so I've been fixing mismatches. Use **Flutter 3.35.7**.

Changes made so far:
- `android/build.gradle`: AGP 8.6.1, google-services 4.4.2, crashlytics-gradle 3.0.2, Kotlin 2.1.0, and an `afterEvaluate` block that injects `namespace` into plugins that lack one.
- `android/settings.gradle`: AGP 8.6.1, Kotlin plugin 2.1.0.
- `android/app/build.gradle`: added `namespace "in.royproduction.live"`.

Build history: build 7 failed on `image_picker_android` (Kotlin DSL error). Build 8 was started after the Kotlin 2.1.0 bump. It was stopped at pause, so its result is unknown.

Run the build (detached, so it can't hang the terminal):
```
cd /home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo
export BOT=true ANDROID_HOME=/home/webintez-api-kklive/android-sdk ANDROID_SDK_ROOT=/home/webintez-api-kklive/android-sdk
export PATH=/home/webintez-api-kklive/flutter-3.35.7-sdk/flutter/bin:$PATH
nohup bash -c "flutter build appbundle --release --no-pub; echo BUILD_EXIT:\$?" > /home/webintez-api-kklive/backups/build_aabN.log 2>&1 < /dev/null &
```
Output ends up at `build/app/outputs/bundle/release/app-release.aab`.

Tips learned:
- Don't run `flutter --version`. It hangs on `git fetch` to GitHub. `BOT=true` avoids that.
- Run long commands detached with a log file, then read the log with a file viewer.
- Don't use grep over the whole backend or `/home`. It times out.

## TODO after the build succeeds
1. **Firebase**: add an Android app `in.royproduction.live` in the Firebase project `tengo-clone`, add the SHA-1/SHA-256 above, download the real `google-services.json`, replace `android/app/google-services.json`, rebuild. Until then **Google sign-in and push notifications won't work**.
2. **Branch.io**: update the app package/links for the new domain.
3. **Rotate PayU salt and client secret** (they were shared in a screenshot). Update `PAYU_SALT` in `backend/.env`, then `pm2 restart kklive-api --update-env`.
4. **Test a real small PayU payment** (e.g. Rs 1 plan), confirm coins are credited once.
5. Add PayU to `Refill_coin.dart` if that screen is used.
6. **Security**: `/coinPlan/createHistory` credits coins with no payment verification (used by Razorpay). Lock it down.
7. Create the `support@royproduction.in` mailbox (or change the address) and replace the old APK on the site with the new build.
8. Update the Admin React app branding (`frontend/src`, `frontend/build`) and `admin.royproduction.in` pages. **Not done yet.**
9. Play Console: upload the AAB, use `play-store-icon-512.png`, update privacy policy and delete-account URLs to `royproduction.in`.

## Stale items
The "running" terminal entries in the IDE (hestia, ssl, icons, payu-test) finished long ago and can be ignored or killed.
