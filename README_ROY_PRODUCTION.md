# Roy Production — Complete System & Codebase Archive

This directory contains the entire **Roy Production** (`royproduction.in` / `in.royproduction.live`) ecosystem downloaded directly from the VPS (`alivedream-vps`).

---

## Directory Overview

| Directory | Size | Description |
|---|---|---|
| [`mobile_apps/`](./mobile_apps/) | ~897 MB | Flutter mobile apps (rebranded **Roy Production** app `tindo` & companion `challenge_app`, plus `app.tar.gz`) |
| [`backend/`](./backend/) | ~4.1 GB | Node.js backend API with PayU integration, Socket.io, Agora, storage uploads, and PHP livestream admin panel |
| [`frontend/`](./frontend/) | ~2.27 GB | React Admin Panel source, deployed admin panel build, marketing landing pages (`landing`, `landing-live`, and live website) |
| [`signing_and_builds/`](./signing_and_builds/) | ~1.22 GB | Production release AABs (`v1.0.26+26`, `v1.0.25+25`), APKs (`RoyProduction.apk`, test APK), upload keystore, and `firebase-admin.json` |
| [`brand_assets/`](./brand_assets/) | ~5.9 MB | Official Roy Production branding: 1024x1024 logo, Play Store 512x512 icon, 1024x500 feature graphic, and favicons |
| [`databases/`](./databases/) | ~1.56 MB | MongoDB dumps (`tindo`, `alive_dream`, `alivedream_db`, `kklive`, `livestreamdb`) and DB configuration templates |
| [`server_configs_and_ssl/`](./server_configs_and_ssl/) | ~80 KB | Nginx, Apache, PHP 8.5-FPM pools, and Let's Encrypt SSL certificates for all 4 `royproduction.in` domains |
| [`docs_and_scripts/`](./docs_and_scripts/) | ~1.76 GB | Full rebranding migration history, handoff notes, Python patching scripts, build scripts, logs, and pre-rebrand archives |

---

## 1. Mobile Apps (`mobile_apps/`)

- **`tindo/`**: The primary Flutter application rebranded to **Roy Production**.
  - **Application ID / Package**: `in.royproduction.live`
  - **App Label**: `Roy Production`
  - **API Endpoints**: `api.royproduction.in`, `royproduction.in`
  - **Payments**: Integrated with PayU (`lib/app/PaymentMethod/payu_pay.dart`, Coin controller)
  - **Assets**: Rebranded launcher icons, splash screen, and logos under `assets/brand/royproduction_logo.png`
- **`challenge_app/`**: Companion Flutter livestream application (`belkash`).
- **`app.tar.gz`**: Packaged archive of the application template.

---

## 2. Backend API (`backend/`)

- **`backend/`**: Node.js Express server (`PORT=3000`, `SOCKET_PORT=3000`).
  - **Environment (`backend/.env`)**: Contains PayU credentials (`PAYU_KEY`, `PAYU_SALT`, `PAYU_BASE`), Agora keys, MongoDB URI (`mongodb://127.0.0.1:27017/tindo`), and domain endpoints.
  - **PayU Routes**: Located at `server/payu/` (`/payu/initiate`, `/payu/status`, `/payu/callback`, `/payu/webhook`, `/payu/result`).
  - **Storage & Uploads**: User uploads, media, and APK storage.
- **`admin_panel/`**: PHP livestream management backend with Back4App Parse Server integration.

---

## 3. Signing Keys & Release Builds (`signing_and_builds/`)

- **`royproduction-upload.jks`**: Android Google Play Upload Keystore.
- **`key.properties`**:
  - `keyAlias`: `royproduction`
  - `storePassword`: `nC5A3LKJBpyfg2zi4QmR`
  - `keyPassword`: `nC5A3LKJBpyfg2zi4QmR`
- **Fingerprints**:
  - **SHA-1**: `3D:E6:58:AD:B7:5B:E2:65:C5:0A:27:58:AB:45:6D:8C:B4:E2:0B:7C`
  - **SHA-256**: `30:40:23:25:E5:E3:61:59:05:5F:76:B9:7F:6D:D6:F7:DB:49:E5:7F:F8:A8:A7:CB:3D:51:9E:9B:0F:D1:5A:03`
- **Builds**:
  - `RoyProduction-v1.0.26+26-release.aab` (Google Play App Bundle, Target SDK 35/36)
  - `RoyProduction-v1.0.25+25-release.aab`
  - `RoyProduction.apk` (Release APK ready for direct install)
  - `RoyProduction-test.apk`
- **`firebase-admin.json`**: Firebase Admin SDK service account credentials.

---

## 4. Frontend & Websites (`frontend/`)

- **`frontend/`**: React source code for the Web Admin Management Panel.
- **`admin_panel_build/`**: Built production bundle hosted on `admin.royproduction.in`.
- **`landing/` & `landing-live/`**: Source files for marketing landing pages.
- **`royproduction_in_website/`**: Live website directory hosted on `royproduction.in`.

---

## 5. Server Configurations & SSL (`server_configs_and_ssl/`)

- **`domains_ssl/`**: Complete Let's Encrypt SSL certificates (`.crt`, `.key`, `.pem`, `.ca`) for:
  - `royproduction.in` / `www.royproduction.in`
  - `api.royproduction.in`
  - `admin.royproduction.in`
  - `livestreaming.royproduction.in`
- **`nginx_configs/`**: Nginx domain virtual hosts and reverse proxy configs.
- **`apache_configs/`**: Apache 2 domain configurations.
- **`php_fpm_pools/`**: PHP 8.5-FPM pool configs.

---

## 6. Databases (`databases/`)

- **`mongo_dumps/`**: Complete database dumps:
  - `tindo` (Main app database)
  - `alive_dream` / `alivedream_db`
  - `kklive` / `kk_live`
  - `livestreamdb`
  - `admin` / `Achat`
- **`DB/`**: Database configuration JSON files (`flags.json`, `settings.json`).

---

## 7. Documentation & Scripts (`docs_and_scripts/`)

- **`ROYPRODUCTION_HANDOFF.md`**: Master handoff document detailing rebrand steps, PayU verification, Flutter SDK requirements (Flutter 3.35.7 / Kotlin 2.1.0), and pending deployment tasks.
- **Migration & Patch Scripts**: `final_fix.py`, `patch_coins_controller.py`, `rename_script.py`, `rebuild_payu_logo.sh`, `make_keystore.sh`, etc.
- **Build Logs**: Complete log files of Android / Flutter release builds and rebrand logs.
