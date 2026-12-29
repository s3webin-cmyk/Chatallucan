# Chat All U Can — Gifts, Animations & App Assets Push API Documentation

Base URL: `https://api.chatallucan.com/`  
Required Auth Header (or query/body param on all endpoints below):

```http
key: chatallucan_secret_key_2026
```

Uploaded files are stored on the VPS under `storage/app-assets/...` and automatically served publicly at:
`https://api.chatallucan.com/<filePath>`

---

## Quick Jump: Active/Inactive & Search Summary

| Resource | List Active Only | List Inactive (Hidden) Only | Search / Find Endpoint | Toggle / Set Active Status |
| :--- | :--- | :--- | :--- | :--- |
| **Gifts & Animations** | `GET /gift?status=active` | `GET /gift?status=inactive` | `GET /gift/search?q=<term>` *(or `GET /gift?search=<term>`)* | `PATCH /gift/:giftId/status` |
| **Emojis & Reactions** | `GET /emoji?status=active` | `GET /emoji?status=inactive` | `GET /emoji/search?q=<term>` *(or `GET /emoji?search=<term>`)* | `PATCH /emoji/:id/status` |
| **Frames / Skins / Entrances / Assets** | `GET /appAssets?status=active` | `GET /appAssets?status=inactive` | `GET /appAssets/search?q=<term>` *(or `GET /appAssets?search=<term>`)* | `PATCH /appAssets/:id/status` |

Every list response also returns live counts so you can track Active vs Inactive inventory at a glance:
```json
{
  "status": true,
  "total": 18,
  "counts": {
    "total": 18,
    "active": 18,
    "inactive": 0
  },
  "gift": [ ... ]
}
```

---

## 1. Gifts & Gift Animations API (`/gift`)

### 1.1 Active vs Inactive Gifts (`status` / `isActive`)
Gifts use the boolean field `isActive` (`true` by default):
- **Active Gifts (`isActive: true`)**: Visible in the mobile app's live room Gift Picker, included by default on `GET /gift`, and sendable by users (subject to `unlockLevel` and coin/diamond balance).
- **Inactive / Hidden Gifts (`isActive: false`)**: Hidden from the mobile app Gift Picker (`GET /gift` without flags excludes them) so you can retire seasonal/event gifts or stage drafts **without deleting history or animation files**. Inactive gifts remain searchable via API (`status=inactive` or `status=all`) and inside the Superadmin Dashboard under the **Inactive** filter.

| Query Param | Values | Behavior |
| :--- | :--- | :--- |
| `status` | `active` *(default)* \| `inactive` \| `all` | Filter specifically to active, inactive, or all gifts |
| `isActive` | `true` \| `false` | Boolean alias for `status=active` / `status=inactive` |
| `includeInactive` | `true` \| `false` | Legacy flag; `includeInactive=true` returns both active and inactive when `status`/`isActive` is omitted |
| `category` | `all` \| `gift` \| `activity` \| `intimacy` \| `playful` | Filter by gift tab category |

#### Examples: Fetch Active vs Inactive Gifts
```bash
# 1) Fetch ONLY Active gifts (default app catalog)
curl -X GET "https://api.chatallucan.com/gift?status=active" \
  -H "key: chatallucan_secret_key_2026"

# 2) Fetch ONLY Inactive (hidden / paused) gifts
curl -X GET "https://api.chatallucan.com/gift?status=inactive" \
  -H "key: chatallucan_secret_key_2026"

# 3) Fetch ALL gifts (both Active + Inactive) with total/active/inactive counts
curl -X GET "https://api.chatallucan.com/gift?status=all" \
  -H "key: chatallucan_secret_key_2026"
```

---

### 1.2 Search & Filter Gifts & Animations (`GET /gift` & `GET /gift/search`)
Use `search` (or alias `q`) on either `GET /gift` or `GET /gift/search` to match **gift name, slug `key`, `badge`, `category`, `animationStyle`, `animationType`, `animation` path, or exact Diamond price**.

- **Endpoints:** `GET /gift/search` or `GET /gift`
- **Search & Filter Query Params:**
  - `search` or `q` (`string`): Case-insensitive keyword or numeric price (e.g. `phoenix`, `lotus`, `500`, `fireworks`, `MYTHIC`, `emerald_chest`).
  - `status`: `active` | `inactive` | `all` *(default: `active`; pass `status=all` to search across both active & inactive gifts!)*.
  - `category`: `all` | `gift` | `activity` | `intimacy` | `playful`.
  - `hasAnimation`: `true` | `false` (`true` returns only gifts with an uploaded animation file).
  - `animationType`: `none` | `gif` | `lottie` | `video` | `image`.
  - `animationStyle`: `pulse_aura` | `confetti_burst` | `fireworks` | `heart_shower` | `rocket_launch` | `golden_glow`.
  - `isFree`: `true` | `false`.
  - `minCoin` / `maxCoin` (`number`): Diamond price range filter (e.g. `minCoin=500&maxCoin=3000`).

#### Search `curl` Examples
```bash
# Search ALL gifts (active + inactive) matching "phoenix" or "lotus"
curl -X GET "https://api.chatallucan.com/gift/search?q=phoenix&status=all" \
  -H "key: chatallucan_secret_key_2026"

# Find all Active gifts that have an uploaded animation file
curl -X GET "https://api.chatallucan.com/gift?status=active&hasAnimation=true" \
  -H "key: chatallucan_secret_key_2026"

# Search Inactive gifts matching "new year" or "toast"
curl -X GET "https://api.chatallucan.com/gift/search?q=toast&status=inactive" \
  -H "key: chatallucan_secret_key_2026"

# Find gifts priced between 500 and 2000 Diamonds with fireworks style
curl -X GET "https://api.chatallucan.com/gift?status=all&minCoin=500&maxCoin=2000&animationStyle=fireworks" \
  -H "key: chatallucan_secret_key_2026"
```

#### Node.js Search Helper Example
```js
const BASE = "https://api.chatallucan.com";
const HEADERS = { key: "chatallucan_secret_key_2026" };

// Search active & inactive gifts
const q = new URLSearchParams({
  q: "phoenix",
  status: "all", // "active" | "inactive" | "all"
});
const res = await fetch(`${BASE}/gift/search?${q}`, { headers: HEADERS });
const data = await res.json();
console.log("Counts:", data.counts); // { total, active, inactive }
console.log("Matches:", data.gift);
```

---

### 1.3 Activate or Deactivate a Gift (`PATCH /gift/:giftId/status`)
Toggle or explicitly set a gift between **Active** (`isActive: true`) and **Inactive** (`isActive: false`) without touching its image/animation files.

- **Endpoint:** `PATCH /gift/:giftId/status` *(also accepts `PATCH /gift/status?giftId=<id>` or `PATCH /gift/:giftId`)*
- **JSON Body Options:**
  - `{ "status": "inactive" }` or `{ "isActive": false }` -> hides gift from app (`status=inactive` only).
  - `{ "status": "active" }` or `{ "isActive": true }` -> publishes gift back to app.
  - Omit body `{}` -> toggles current `isActive` state (`true <-> false`).

```bash
# Move a gift to Inactive
curl -X PATCH "https://api.chatallucan.com/gift/6b33a8acb1070e3bd637b17f/status" \
  -H "key: chatallucan_secret_key_2026" \
  -H "Content-Type: application/json" \
  -d '{"status":"inactive"}'

# Re-activate the gift
curl -X PATCH "https://api.chatallucan.com/gift/6b33a8acb1070e3bd637b17f/status" \
  -H "key: chatallucan_secret_key_2026" \
  -H "Content-Type: application/json" \
  -d '{"status":"active"}'
```

---

### 1.4 Current Gift Catalog Reference (Live Seeded Gifts)
All 18 built-in / live gifts currently in MongoDB (all `isActive: true` by default; toggle any of them with `PATCH /gift/<_id>/status` to make them inactive/active):

| # | Name | Key (`key`) | ObjectId (`_id`) | Category | Diamonds (`coin`) | Badge | Animation Style | Animation (`animationType` / path) | Status |
| :-: | :--- | :--- | :--- | :--- | :---: | :--- | :--- | :--- | :---: |
| 1 | **Emerald Box** | `emerald_chest` | `6b2a780b3115f352b4c9620e` | `gift` | `100` | `HOT` | `confetti_burst` | `none` (uses 3D icon FX) | `active` |
| 2 | **Gem Treasure** | `gem_treasure` | `6b2a780b3115f352b4c9620f` | `gift` | `500` | `VIP` | `golden_glow` | `none` (uses 3D icon FX) | `active` |
| 3 | **Lunar Fox Sleigh** | `lunar_fox_sleigh` | `6b2cd0ea3115f352b4cb311f` | `gift` | `1000` | `ANIM` | `golden_glow` | `gif` — `storage/app-assets/gifts/lunar_fox_sleigh.webp` | `active` |
| 4 | **Phoenix Sky Chariot** | `phoenix_sky_chariot` | `6b2cd0ea3115f352b4cb3120` | `gift` | `2000` | `MYTHIC` | `fireworks` | `gif` — `storage/app-assets/gifts/phoenix_sky_chariot.webp` | `active` |
| 5 | **Golden Cup** | `golden_cup` | `6b2a780b3115f352b4c96213` | `gift` | `3000` | `MAX` | `fireworks` | `none` (uses 3D icon FX) | `active` |
| 6 | **Lucky Charm** | `lucky_coin_charm` | `6b322ec7f15e24993e674461` | `activity` | `10` | `EVENT` | `pulse_aura` | `none` (uses 3D icon FX) | `active` |
| 7 | **Super Deal** | `recharge_deal` | `6b2a780b3115f352b4c96215` | `activity` | `200` | `DEAL` | `rocket_launch` | `none` (uses 3D icon FX) | `active` |
| 8 | **Cyber Superbike** | `cyber_neon_hoverbike` | `6b2cd0ea3115f352b4cb311d` | `activity` | `1200` | `CYBER` | `rocket_launch` | `gif` — `storage/app-assets/gifts/cyber_neon_hoverbike.webp` | `active` |
| 9 | **Luxury Affair** | `luxury_affair` | `6b2a780b3115f352b4c96212` | `activity` | `2500` | `EPIC` | `fireworks` | `none` (uses 3D icon FX) | `active` |
| 10 | **Warm Heart** | `intimacy_spark` | `6b322ec7f15e24993e674462` | `intimacy` | `10` | `+1 INT` | `heart_shower` | `none` (uses 3D icon FX) | `active` |
| 11 | **Gala Romance** | `gala_romance` | `6b2a780b3115f352b4c96214` | `intimacy` | `500` | `LOVE` | `heart_shower` | `none` (uses 3D icon FX) | `active` |
| 12 | **Gilded Bond** | `gilded_luxury` | `6b2a780b3115f352b4c96211` | `intimacy` | `1000` | `RARE` | `heart_shower` | `none` (uses 3D icon FX) | `active` |
| 13 | **Imperial Lotus** | `imperial_lotus_palace` | `6b2cd0ea3115f352b4cb311e` | `intimacy` | `3000` | `ROYAL` | `confetti_burst` | `gif` — `storage/app-assets/gifts/imperial_lotus_palace.webp` | `active` |
| 14 | **Rotten Tomato** | `rotten_tomato` | `6b2a780b3115f352b4c96210` | `playful` | `10` | `FUN` | `pulse_aura` | `none` (uses 3D icon FX) | `active` |
| 15 | **Surprise Box** | `cheeky_surprise` | `6b322ec7f15e24993e67445e` | `playful` | `50` | `LOL` | `confetti_burst` | `none` (uses 3D icon FX) | `active` |
| 16 | **Party Blast** | `party_blast` | `6b322ec7f15e24993e67445f` | `playful` | `300` | `PARTY` | `confetti_burst` | `none` (uses 3D icon FX) | `active` |
| 17 | **Mega Rocket** | `mega_prank_rocket` | `6b322ec7f15e24993e674460` | `playful` | `1500` | `BOOM` | `rocket_launch` | `none` (uses 3D icon FX) | `active` |
| 18 | **New Year 2027 Toast** | `new_year_2027_toast_my8otjjv` | `6b33a8acb1070e3bd637b17f` | `activity` | `500` | `NEW` | `fireworks` | `image` — `storage/app-assets/gifts/1798547628083_new_year_2027_anim.webp` | `active` |

> **Note:** When you mark any gift above with `isActive: false` (via `PATCH /gift/:giftId/status` or the Superadmin **Gifts** toggle), it automatically moves out of `GET /gift?status=active` and appears under `GET /gift?status=inactive` (or `GET /gift/search?status=inactive`).

---

### 1.5 Create a Gift + Animation (`POST /gift`)
- **Endpoint:** `POST /gift`
- **Content-Type:** `multipart/form-data` (50 MB max per file)
- **Multipart File Fields:**
  - `image` (**required**, max 10 files): Thumbnail icon shown in the Gift sheet (`.png`, `.jpg`, `.jpeg`, `.webp`, or `.gif`).
  - `animation` (optional, max 1 file): Full-screen / overlay gift animation (`.webp`, `.gif`, `.json` Lottie, `.mp4`, or `.webm`).
- **Form Fields:**
  - `name` (`string`): Display name (e.g. `"Royal Crown Chariot"`).
  - `coin` (`number`): Gift price in Diamonds (**automatically clamped to `10`..`3000`** unless `isFree=true`).
  - `category` (`string`, default `"gift"`): `"gift"` | `"activity"` | `"intimacy"` | `"playful"`.
  - `animationStyle` (`string`, default `"pulse_aura"`): `"pulse_aura"` | `"confetti_burst"` | `"fireworks"` | `"heart_shower"` | `"rocket_launch"` | `"golden_glow"`.
  - `badge` (`string`, optional): Corner pill badge, auto-uppercased (e.g. `"VIP"`, `"MYTHIC"`, `"HOT"`, `"ANIM"`).
  - `isFree` (`boolean string`, default `"false"`): `"true"` sets `coin: 0` and places it in Backpack/Free gifts.
  - `unlockLevel` (`number`, default `1`): Minimum user level required to send the gift.
  - `platFormType` (`number`, default `2`): `0` = Android, `1` = iOS, `2` = Both.
  - `sortOrder` (`number`, default `0`): Lower sorts first.
  - `isActive` (`boolean string`, default `"true"`): `"true"` | `"false"` (`"false"` saves it as an Inactive draft).

> **Animation Type Auto-Detection:**
> The backend automatically sets `animationType` from the uploaded `animation` file extension/mimetype:
> - `.json` -> `"lottie"`
> - `.mp4` / `.webm` / `.mov` -> `"video"`
> - `.gif` -> `"gif"`
> - `.webp` / `.png` / `.jpg` -> `"image"` (note: animated `.webp` plays smoothly as image/webp animation on Android & Flutter).

#### `curl` Example (Icon + Animated `.webp` / `.gif` / `.json`)
```bash
curl -X POST "https://api.chatallucan.com/gift" \
  -H "key: chatallucan_secret_key_2026" \
  -F "name=Phoenix Crown" \
  -F "coin=1500" \
  -F "category=gift" \
  -F "badge=MYTHIC" \
  -F "animationStyle=fireworks" \
  -F "unlockLevel=1" \
  -F "isFree=false" \
  -F "isActive=true" \
  -F "sortOrder=5" \
  -F "image=@/path/to/phoenix_icon.png" \
  -F "animation=@/path/to/phoenix_anim.webp"
```

#### Node.js (`fetch` + `FormData`) Example
```js
import fs from "fs";

const form = new FormData();
form.append("name", "Phoenix Crown");
form.append("coin", "1500");
form.append("category", "gift");
form.append("badge", "MYTHIC");
form.append("animationStyle", "fireworks");
form.append("unlockLevel", "1");
form.append("isActive", "true");
form.append("image", new Blob([fs.readFileSync("./phoenix_icon.png")]), "phoenix_icon.png");
form.append("animation", new Blob([fs.readFileSync("./phoenix_anim.webp")]), "phoenix_anim.webp");

const res = await fetch("https://api.chatallucan.com/gift", {
  method: "POST",
  headers: { key: "chatallucan_secret_key_2026" },
  body: form,
});
console.log(await res.json());
```

---

### 1.6 Update or Delete a Gift (`PATCH /gift/:giftId` & `DELETE /gift/:giftId`)
- **Update Endpoint:** `PATCH /gift/:giftId` (also accepts `PATCH /gift?giftId=<id>`)
- Accepts any subset of the create fields, plus `clearAnimation=true` and `status=active|inactive`.

```bash
curl -X PATCH "https://api.chatallucan.com/gift/6b33a8acb1070e3bd637b17f" \
  -H "key: chatallucan_secret_key_2026" \
  -F "coin=2000" \
  -F "animationStyle=golden_glow" \
  -F "isActive=true" \
  -F "animation=@/path/to/new_animation.webp"
```

- **Delete Endpoint:** `DELETE /gift/:giftId`
```bash
curl -X DELETE "https://api.chatallucan.com/gift/6b33a8acb1070e3bd637b17f" \
  -H "key: chatallucan_secret_key_2026"
```

- **Sync Built-in Default Gifts:** `POST /gift/seed`
```bash
curl -X POST "https://api.chatallucan.com/gift/seed" \
  -H "key: chatallucan_secret_key_2026"
```

---

## 2. Emojis & Animated Emoji Reactions API (`/emoji`)

- **List / Search Emojis (Active & Inactive):**
  - `GET /emoji?status=active` | `status=inactive` | `status=all`
  - `GET /emoji/search?q=<keyword>&status=all&category=all`
  - Matches `name`, `key`, `character`, `category`, and `animationType`, and returns `counts: { total, active, inactive }`.
- **Create Emoji:** `POST /emoji` (`multipart/form-data`)
  - `image` (file, max 20 MB — optional if `character` text emoji is supplied)
  - `character` (`string`, e.g. `"🔥"`), `name` (`string`), `category` (`"game"` | `"expression"` | `"vip"` | `"party"`), `isFree` (`true`/`false`), `coin` (`number`), `unlockLevel` (`number`), `minVipLevel` (`number`), `sortOrder` (`number`), `isActive` (`true`/`false`)
- **Toggle Active / Inactive Status:** `PATCH /emoji/:id/status` (`{ "status": "active" | "inactive" }` or `{ "isActive": true | false }`)
- **Update / Delete Emoji:** `PATCH /emoji/:id` & `DELETE /emoji/:id`

```bash
# Search emojis across both active and inactive records
curl -X GET "https://api.chatallucan.com/emoji/search?q=crown&status=all" \
  -H "key: chatallucan_secret_key_2026"

# Create animated emoji
curl -X POST "https://api.chatallucan.com/emoji" \
  -H "key: chatallucan_secret_key_2026" \
  -F "name=Diamond Spark" \
  -F "character=💎" \
  -F "category=vip" \
  -F "isFree=false" \
  -F "coin=10" \
  -F "unlockLevel=1" \
  -F "image=@/path/to/diamond_emoji.webp"
```

---

## 3. Avatar Frames, Entry Animations, Skins, Dressups & Chat Bubbles (`/appAssets`)

Everything visual in the app store, backpack, room frames, VIP badges, skins, chat bubbles, and animated `.webp`/`.json` entrances is stored in `/appAssets` and distributed to connected apps via `GET /appAssets/manifest`.

### 3.1 Valid `category` Values
- `frame` (Avatar & Room frames — animated `.webp` / `.gif` or transparent `.png`)
- `entrance` (Room entry animations — `.webp` / `.gif` / Lottie `.json` / `.mp4`)
- `dressup` (Profile dress-up outfits)
- `skin` (Audio/video room background skins)
- `chat_bubble` (In-room chat message bubble styles)
- `vip_badge` / `vip_preview` (VIP badges & banners)
- `pk_chest` / `pk_reward`
- `quick_avatar` / `icon3d` / `ui_graphic` / `lottie` / `banner` / `video`

### 3.2 List, Filter Active/Inactive, Search & Fetch App Manifest
- **Active vs Inactive Assets:**
  - `GET /appAssets?category=frame&status=active` (active only)
  - `GET /appAssets?category=frame&status=inactive` (inactive/hidden only)
  - `GET /appAssets?status=all` (all active + inactive with `counts: { total, active, inactive }`)
- **Search Animations & Assets:**
  - `GET /appAssets/search?q=<keyword>&status=all&category=all&animatedOnly=true`
  - Searches `name`, `key`, `description`, `category`, `filePath`, `meta.subCategory`, `meta.unlockType`, and numeric `meta.price`.
  - Pass `animatedOnly=true` (or `hasAnimation=true`) to filter to `.webp`/`.gif`/`.json`/`.mp4`/`.webm`, `entrance`, `lottie`, and `video` items.
- **App Startup Manifest (active assets only):** `GET /appAssets/manifest` (returns `version`, `baseUrl`, `byKey`, and categorized arrays).

```bash
# Search all animated frames & entrance effects (active + inactive)
curl -X GET "https://api.chatallucan.com/appAssets/search?q=aurora&status=all&animatedOnly=true" \
  -H "key: chatallucan_secret_key_2026"

# Toggle an asset between active and inactive
curl -X PATCH "https://api.chatallucan.com/appAssets/<ASSET_ID>/status" \
  -H "key: chatallucan_secret_key_2026" \
  -H "Content-Type: application/json" \
  -d '{"status":"inactive"}'
```

### 3.3 Push a New Frame / Entrance Animation / Skin (`POST /appAssets`)
- **Endpoint:** `POST /appAssets`
- **Content-Type:** `multipart/form-data` (50 MB max)
- **File Field:** `file` (e.g. animated `.webp`, `.gif`, `.json`, `.png`, `.mp4`) — stored in `/storage/app-assets/<categoryDir>/`
  *(or pass `url` instead of `file` if hosting on another CDN)*
- **Form Fields:**
  - `category` (**required**): one of the valid categories above (e.g. `frame`, `entrance`, `skin`, `dressup`, `chat_bubble`)
  - `name` (**required**): Display title
  - `key` (`string`, optional): Unique key slug (e.g. `frame_aurora_antlers`). Auto-generated if omitted.
  - `description` (`string`, optional)
  - `price` (`number`, default `0`)
  - `currency` (`"coin"` | `"diamond"`, default `"coin"`)
  - `isFree` (`"true"` | `"false"`)
  - `unlockType` (`"free"` | `"coin"` | `"diamond"` | `"vip"` | `"level"` | `"event"`)
  - `minLevel` (`number`, default `1`)
  - `vipRequirement` (`number`, default `0`)
  - `inBackpack` (`"true"` | `"false"`)
  - `primaryColor` / `secondaryColor` (hex strings, e.g. `"#00E5FF"`)
  - `unlockHint` (`string`)
  - `sortOrder` (`number`)
  - `isActive` (`"true"` | `"false"`)
  - `legacyPaths` (optional comma-separated or JSON array, e.g. `"Images/frame_aurora.png"`)

#### Example: Upload an Animated `.webp` Avatar Frame
```bash
curl -X POST "https://api.chatallucan.com/appAssets" \
  -H "key: chatallucan_secret_key_2026" \
  -F "category=frame" \
  -F "key=frame_winter_antlers" \
  -F "name=Winter Antlers Animated" \
  -F "description=Animated glowing deer antlers with floating snow sparkles" \
  -F "price=1500" \
  -F "currency=coin" \
  -F "isFree=false" \
  -F "unlockType=coin" \
  -F "minLevel=1" \
  -F "inBackpack=true" \
  -F "isActive=true" \
  -F "primaryColor=#00E5FF" \
  -F "secondaryColor=#FFD700" \
  -F "file=@/path/to/winter_antlers.webp"
```

#### Example: Upload an Entry Animation (`.webp` or Lottie `.json`)
```bash
curl -X POST "https://api.chatallucan.com/appAssets" \
  -H "key: chatallucan_secret_key_2026" \
  -F "category=entrance" \
  -F "key=entrance_golden_dragon" \
  -F "name=Golden Dragon Arrival" \
  -F "price=500" \
  -F "currency=diamond" \
  -F "vipRequirement=3" \
  -F "inBackpack=true" \
  -F "isActive=true" \
  -F "file=@/path/to/dragon_entrance.webp"
```

### 3.4 Update or Delete an App Asset
- `PATCH /appAssets/:id` (`multipart/form-data`, upload new `file` or update `price`, `isFree`, `name`, `isActive`, `status`, etc.)
- `PATCH /appAssets/:id/status` (quick JSON `{ "status": "active" | "inactive" }`)
- `DELETE /appAssets/:id`

---

## 4. Superadmin Search & Active/Inactive Filter UI
Inside the Superadmin web dashboard (`https://api.chatallucan.com/`):
- **Gifts & Animations**, **App Assets & Graphics**, and **Emojis** each include:
  - A live **Search bar** (searches name, key slug, badge, style, character, and price in real time)
  - A **Status Filter** (`All Status (N)`, `Active (N)`, `Inactive (N)`)
  - On **Gifts & Animations**, an **Animated Only** toggle to instantly filter to gifts with animation files
  - A one-click **Active / Hidden** button on every row (`PATCH .../:id/status`)

---

## 5. Tips for Best In-App Animation Quality
1. **Frames (`category=frame`)**: Export as transparent-center animated **`.webp`** (looping, `<= 1.5 MB`, ~300x300 px) with the transparent center circle occupying roughly the inner ~65–72% so the user's DP stays clear inside and horns/sparkles sit around and in front of the avatar bezel.
2. **Gift Animations (`POST /gift` -> `animation`)**: Animated **`.webp`**, Lottie **`.json`**, or **`.mp4`** all work directly; provide a crisp static icon in `image` for the gift picker grid and the animated file in `animation`.
3. **Cache Refresh**: Once a gift or asset is activated/deactivated or updated via API, calling `GET /gift` or re-opening the Gift Sheet / Backpack immediately fetches the updated catalog from MongoDB (`GET /appAssets/manifest` bumps its version hash automatically).
