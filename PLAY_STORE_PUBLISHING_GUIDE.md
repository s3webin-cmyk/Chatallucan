# Roy Production — Complete Google Play Store Publishing & Operations Guide

Everything you need to publish **Roy Production** (`in.royproduction.live`) on the Google Play Store and keep the entire production stack running smoothly.

---

## 1. Ready-to-Upload Files & Exact Specs

| Play Console Field | File / Value | Status |
|---|---|---|
| **App Bundle (`.aab`)** | `signing_and_builds/RoyProduction-in.royproduction.app-v1.0.32+32-release.aab` (339.2 MB) | Ready — **Target API 36 (Android 16)**, **16 KB page size compliant**, GMA SDK `24.1.0`, deep-link room join + seat IDs, official Firebase `google-services.json`, signed with upload key |
| **Package Name / App ID** | `in.royproduction.app` | Verified |
| **App Name** | `Roy Production` | Verified |
| **App Icon (512 × 512 PNG)** | `brand_assets/royproduction-brand/play-store-icon-512.png` | Verified (`512x512`) |
| **Feature Graphic (1024 × 500 PNG)** | `brand_assets/royproduction-brand/feature-graphic-1024x500.png` | Verified (`1024x500`) |
| **Phone Screenshots (2–8 required)** | Capture from your Vivo/Android phone (9:16 portrait, e.g., `1080x2400`) | **You need to capture these** |
| **Upload Keystore (KEEP SAFE!)** | `signing_and_builds/royproduction-upload.jks` + `key.properties` | Verified (Valid until Mar 2054) |
| **Upload Key SHA-1** | `3D:E6:58:AD:B7:5B:E2:65:C5:0A:27:58:AB:45:6D:8C:B4:E2:0B:7C` | Verified |
| **Upload Key SHA-256** | `30:40:23:25:E5:E3:61:59:05:5F:76:B9:7F:6D:D6:F7:DB:49:E5:7F:F8:A8:A7:CB:3D:51:9E:9B:0F:D1:5A:03` | Verified |

> **IMPORTANT — Which `.aab` to upload:**
> - **For Google Play Store:** Upload **`RoyProduction-v1.0.26+26-release.aab`** because Google Play requires **Android 16 (API 36)** for all new apps and updates (effective August 31, 2026).
> - **Do NOT upload `v1.0.27+27-release.aab` to Play Store** — that build targeted API 34 specifically so the standalone direct-download `.apk` could sideload onto Android 14 devices. Play Console will reject API 34.
> - If you ever need a newer Play Store version code (e.g., `v1.0.28+28`), set `compileSdkVersion 36` and `targetSdkVersion 36` in `android/app/build.gradle` before running `flutter build appbundle --release`.

---

## 2. Live URLs Required by Play Console (All Verified 200 OK)

| Play Console Field | Live URL |
|---|---|
| **Website** | `https://royproduction.in` |
| **Privacy Policy URL** | `https://royproduction.in/privacy.html` |
| **Delete Account URL** (Data Safety) | `https://royproduction.in/delete-account.html` |
| **Terms of Service** | `https://royproduction.in/terms.html` |
| **Support / Contact Page** | `https://royproduction.in/contact.html` |
| **Support Email** | `support@royproduction.in` *(make sure this mailbox or forwarder is active!)* |
| **Child Safety Standards URL** *(Mandatory for Social/Live apps)* | `https://royproduction.in/child-safety.html` |

---

## 3. Critical Pre-Publish Checklist (Fix Before Submitting for Review)

These are real issues found in the current app/server audit that can cause Google Play review rejection if left unresolved:

1. **Child Safety Standards Page (Mandatory for Social / Live Streaming Apps)**
   - Google Play requires every Social/Live Streaming app to declare compliance with Child Safety Standards (CSAE) and link to a public web page explaining:
     - Zero-tolerance policy against CSAE/CSAM
     - In-app reporting & blocking tools
     - Contact email for child safety reports (e.g., `policy@royproduction.in` or `support@royproduction.in`)
   - Create and publish `https://royproduction.in/child-safety.html` before submitting.

2. **Add Play App Signing SHA-1 & SHA-256 to Firebase (`roy-production`)**
   - After you create the app in Play Console and upload your first `.aab`, Google Play enables **Play App Signing** and generates a *new* **App signing key certificate**.
   - Go to **Play Console → Setup → App signing → Copy SHA-1 & SHA-256**.
   - Go to **Firebase Console → Project `roy-production` → Project Settings → Android app (`in.royproduction.live`) → Add fingerprint** and paste both fingerprints.
   - Without this, **Google Sign-In and Firebase Auth will fail** for users who download from the Play Store.

3. **Google Play Payments Policy (Coins / VIP Digital Purchases)**
   - Google Play requires virtual goods consumed inside an app (like Coins & VIP plans) to use **Google Play Billing** (or, in India, **Alternative Billing / User Choice Billing** after enrolling your Play Console account in Google's India Alternative Billing program).
   - Currently the app uses **PayU / Razorpay / Stripe** (`google_mobile_ads`, `razorpay_flutter`, `flutter_stripe`, `payu_pay.dart`) and does **not** yet bundle `in_app_purchase`.
   - Either enroll in Google Play's India Alternative Billing program (if distributing in India only) OR integrate Google Play Billing before public rollout, otherwise reviewers may reject the build under the Payments Policy.

4. **AdMob Test App ID in `AndroidManifest.xml`**
   - `mobile_apps/tindo/android/app/src/main/AndroidManifest.xml` currently contains Google's sample AdMob ID: `ca-app-pub-3940256099942544~3347511713`.
   - Replace it with your real AdMob App ID (if showing ads) or remove `google_mobile_ads` before your production release.
   - In Play Console → **App content → Ads**, select **"Yes, my app contains ads"** as long as the AdMob SDK / `AD_ID` permission is included in the bundle.

5. **Update In-App Privacy Policy Link in MongoDB**
   - In the live `tindo` database (`settings` collection), `privacyPolicyLink` and `termAndCondition` still point to an old `privacypolicygenerator.info` URL. Update them in the Admin Panel (or MongoDB) to `https://royproduction.in/privacy.html` and `https://royproduction.in/terms.html`.
   - Also add **PayU** to the list of payment processors mentioned in `privacy.html`.

6. **Activate `support@royproduction.in` Mailbox**
   - Ensure `support@royproduction.in` can actually receive emails (set up a mailbox in HestiaCP or email forwarding on GoDaddy/DNS) so you receive Google Play user/reviewer deletion requests and notices.

7. **Keep VPS Disk Space Below 85%**
   - The VPS (`/dev/sda1`) is currently at **93% full (7.6 GB free)** after recent Android builds. Clean `/root/.gradle/caches/*` periodically so disk usage never hits 100% (which crashes MongoDB and causes 502 errors during Google Play review).

---

## 4. Step-by-Step Google Play Console Publishing Walkthrough

### Step 1: Create Your Developer Account
1. Go to [Google Play Console](https://play.google.com/console) and register (\$25 one-time fee).
2. Complete identity verification.
   - **Personal Account:** Requires **Closed Testing with 12+ opted-in testers for 14 continuous days** before Production access is unlocked.
   - **Organization Account (with D-U-N-S number):** Can publish straight to Production after review.

### Step 2: Create the App
1. Click **Create app**.
   - **App name:** `Roy Production`
   - **Default language:** `English (United States)` or `English (India)`
   - **App or game:** `App`
   - **Free or paid:** `Free`
2. Accept Developer Program Policies & US export laws → **Create app**.

### Step 3: Complete "Set up your app" (App Content)
Fill out every required declaration under **Policy and programs → App content**:

1. **Privacy Policy:** `https://royproduction.in/privacy.html`
2. **App Access (Reviewer Login Credentials):**
   - Select **"All or some functionality in my app is restricted"**.
   - Add login instructions for the Google Play reviewer:
     - **Name:** `Reviewer Test Login`
     - **Username / Email:** `test_user_2026@royproduction.in`
     - **Password:** `Not required (Email login)`
     - **Instructions:** `Open the app -> Tap "Login" -> Enter email "test_user_2026@royproduction.in" -> Tap Continue to sign in immediately.`
3. **Ads:** Select **"Yes, my app contains ads"** (because `google_mobile_ads` and `com.google.android.gms.permission.AD_ID` are in the merged manifest).
4. **Content Rating (IARC Questionnaire):**
   - Category: **Social Networking / Live Streaming**
   - User-generated content & chat: **Yes**
   - In-app digital purchases: **Yes**
   - Shares user location: **Yes (optional / approximate)**
   - Expected rating: **Teen / 12+ or 16+** (set Target Audience to **18 and over** so it is NOT classified as a children's app!).
5. **Target Audience:** Select **18 and over** (avoids Families Policy restrictions for live-streaming apps).
6. **News App:** **No**.
7. **COVID-19 / Health Apps:** **No**.
8. **Financial Features:** Select **My app doesn't provide any financial features** (virtual gifts/coins are digital entertainment goods, not banking/lending).
9. **Data Safety Form:**
   - Does your app collect or share user data? **Yes**
   - Is all user data encrypted in transit? **Yes** (HTTPS / TLS on `api.royproduction.in`)
   - Account deletion URL: `https://royproduction.in/delete-account.html`
   - Data types collected:
     - **Personal info:** Name, Email address, User IDs, Gender/Bio
     - **Location:** Approximate & Precise location (optional, for Nearby feature)
     - **Photos & Videos:** Profile photos, posts, live video streams
     - **Audio:** Voice/audio during live rooms & voice messages
     - **Messages:** In-app chat messages & live stream comments
     - **Financial info:** Purchase history (coin/VIP transactions)
     - **App info & performance:** Crash logs & diagnostics (Firebase Crashlytics)
     - **Device or other IDs:** Device ID, FCM push token, Advertising ID
10. **Advertising ID:** Select **Yes** (App functionality / Analytics / Advertising).
11. **Government Apps:** **No**.
12. **Child Safety Standards:** Submit `https://royproduction.in/child-safety.html` once created.

### Step 4: Store Listing Copy (Ready to Copy-Paste)

- **App Name (max 30 chars):**
  `Roy Production`
- **Short Description (max 80 chars):**
  `Live video & audio streaming, multi-guest rooms, chat, and virtual gifting.`
- **Full Description (max 4000 chars):**
  > Welcome to Roy Production — your interactive live streaming and social entertainment community!
  >
  > Go live anytime, connect with creators and friends across the globe, join multi-guest audio & video party rooms, and share unforgettable moments in real time.
  >
  > **Key Features:**
  > - **HD Live Video & Audio Streaming:** Broadcast in ultra-low latency with smooth audio and crisp video quality.
  > - **Multi-Guest Audio & Video Rooms:** Host talk shows and interactive rooms with multiple guest seats.
  > - **Real-Time Chat & Reactions:** Send live comments, animated emojis, and virtual gifts to support your favorite hosts.
  > - **Posts & Moments:** Share photos and short videos with your followers and discover trending creators nearby.
  > - **VIP & Creator Ecosystem:** Join families/agencies, climb the live rankings, and unlock exclusive VIP perks.
  > - **Safe Community Controls:** Built-in user reporting, blocking, and 24/7 moderation support.
  >
  > Need help? Contact us anytime at support@royproduction.in or visit https://royproduction.in.
- **Category:** `Social` (or `Entertainment`)
- **Tags:** `Live streaming`, `Social`, `Video chat`, `Voice chat`
- **Graphics to Upload:**
  - App icon: `brand_assets/royproduction-brand/play-store-icon-512.png`
  - Feature graphic: `brand_assets/royproduction-brand/feature-graphic-1024x500.png`
  - Phone screenshots: Upload 4–6 clean screenshots (Login/Home, Live Stream Room, Audio Room, Profile, Coins/Wallet).

### Step 5: Upload `.aab` & Release
1. Go to **Testing → Closed testing** (if Personal account) OR **Release → Production** (if Organization account).
2. Click **Create new release**.
3. Under **App signing**, let Google manage your app signing key (**Play App Signing**).
4. Upload `signing_and_builds/RoyProduction-v1.0.26+26-release.aab`.
5. Release name: `1.0.26 (Initial Release)`
6. Release notes: `Initial release of Roy Production live streaming and social community app.`
7. Select target countries/regions (e.g., **India** or **All countries**).
8. Click **Next → Save → Go to Publishing Overview → Send changes for review**.

---

## 5. Everything Needed to Run & Maintain the Live System

Your mobile app depends on the following live infrastructure on `alivedream-vps` (`187.126.125.196`). Everything below is currently **running and verified healthy**:

### Architecture & Live Services
| Service | Purpose | Tech / Port | Status |
|---|---|---|---|
| **Node.js Main API (`kklive-api`)** | All mobile app APIs, login, Socket.io chat/live, PayU payments, Agora tokens, FCM push | PM2 (`id 0`), Port `3000` → `https://api.royproduction.in` | Online |
| **Parse Server (`parse-server`)** | Companion livestream app backend | PM2 (`id 1`), Port `1337` | Online |
| **MongoDB (`mongod`)** | Primary database (`tindo` DB: users, coins, live rooms, settings, gifts) | `systemd`, Port `27017` (localhost only) | Active |
| **Nginx + Let's Encrypt SSL** | HTTPS reverse proxy & static hosting for all 4 domains | `systemd`, Ports `80` & `443` | Active |
| **MariaDB (`mariadb`)** | HestiaCP / PHP web services database | `systemd`, Port `3306` | Active |
| **Admin Dashboard** | Manage users, hosts, coin plans, gifts, settings, withdrawals | `https://admin.royproduction.in/loginAdmin` | Live (200 OK) |
| **Agency Portal** | Agent onboarding & management | `https://admin.royproduction.in/agentRegistration` | Live (200 OK) |

### Third-Party Services Needed to Keep Running
1. **VPS Hosting (Hostinger `srv2059501.hstgr.cloud` / `187.126.125.196`)** — Must remain active with free disk space.
2. **Domain & DNS (GoDaddy — `royproduction.in`)** — A records for `@`, `www`, `api`, `admin`, `livestreaming` → `187.126.125.196`.
3. **Agora.io Account** — Powers all live video/audio streaming (`agoraKey` & `agoraCertificate` configured in MongoDB `settings`). Keep Agora billing/minutes funded.
4. **Firebase Project (`roy-production`)** — Powers Push Notifications (FCM), Google Sign-In, and Crashlytics (`firebase-admin.json` on backend + `google-services.json` in app).
5. **PayU India Merchant Account** — Powers in-app coin top-ups (`/payu/initiate`, `/payu/callback`, `/payu/webhook`).
   - *Security Reminder:* Rotate `PAYU_SALT` in `backend/.env` if it was previously shared in screenshots, then run `pm2 restart kklive-api --update-env`.
6. **Branch.io** — Powers deep links (`m2qlz.app.link`). Update package name to `in.royproduction.live` in the Branch dashboard if using invite links.
7. **SMTP Email (`smtp.gmail.com`)** — Sends welcome emails on signup (configured in `backend/.env`).

### Essential Server Commands (Cheatsheet)
Connect via SSH: `ssh alivedream-vps`

```bash
# 1. Check health of all services
pm2 status
systemctl status mongod nginx mariadb --no-pager
df -h /

# 2. View live API logs (useful while testing the app)
pm2 logs kklive-api --lines 50

# 3. Restart the backend API (e.g. after editing backend/.env)
pm2 restart kklive-api --update-env

# 4. Free disk space if Gradle caches grow again
rm -rf /root/.gradle/caches/* && apt-get clean && df -h /

# 5. Back up the live MongoDB database
mongodump --db tindo --out /root/mongo_backup_$(date +%F)
```
