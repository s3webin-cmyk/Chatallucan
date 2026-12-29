# Chat All U Can — Gifts, Animations & App Assets Push API Documentation

Base URL: `https://api.chatallucan.com/`  
Required Auth Header (or query/body param on all endpoints below):

```http
key: chatallucan_secret_key_2026
```

Uploaded files are stored on the VPS under `storage/app-assets/...` and automatically served publicly at:
`https://api.chatallucan.com/<filePath>`

---

## 1. Gifts & Gift Animations API (`/gift`)

### 1.1 List All Gifts
- **Endpoint:** `GET /gift`
- **Query Params (optional):**
  - `category`: `all` | `gift` | `activity` | `intimacy` | `playful`
  - `includeInactive`: `true` | `false`

```bash
curl -X GET "https://api.chatallucan.com/gift?category=all&includeInactive=true" \
  -H "key: chatallucan_secret_key_2026"
```

---

### 1.2 Create a Gift + Animation (`POST /gift`)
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
  - `isActive` (`boolean string`, default `"true"`): `"true"` | `"false"`.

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

### 1.3 Update an Existing Gift (`PATCH /gift/:giftId`)
- **Endpoint:** `PATCH /gift/:giftId` (also accepts `PATCH /gift?giftId=<id>`)
- **Content-Type:** `multipart/form-data`
- Accepts any subset of the create fields, plus:
  - `clearAnimation=true` to remove the gift's animation file.

```bash
curl -X PATCH "https://api.chatallucan.com/gift/67abc1234567890abcdef123" \
  -H "key: chatallucan_secret_key_2026" \
  -F "coin=2000" \
  -F "animationStyle=golden_glow" \
  -F "animation=@/path/to/new_animation.webp"
```

---

### 1.4 Delete a Gift (`DELETE /gift/:giftId`)
```bash
curl -X DELETE "https://api.chatallucan.com/gift/67abc1234567890abcdef123" \
  -H "key: chatallucan_secret_key_2026"
```

### 1.5 Sync Built-in Default Gifts (`POST /gift/seed`)
```bash
curl -X POST "https://api.chatallucan.com/gift/seed" \
  -H "key: chatallucan_secret_key_2026"
```

---

## 2. Emojis & Animated Emoji Reactions API (`/emoji`)

- **List Emojis:** `GET /emoji?category=all`
- **Create Emoji:** `POST /emoji` (`multipart/form-data`)
  - `image` (file, max 20 MB — optional if `character` text emoji is supplied)
  - `character` (`string`, e.g. `"🔥"`), `name` (`string`), `category` (`"game"` | `"expression"` | `"vip"`), `isFree` (`true`/`false`), `coin` (`number`), `unlockLevel` (`number`), `minVipLevel` (`number`), `sortOrder` (`number`), `isActive` (`true`/`false`)
- **Update Emoji:** `PATCH /emoji/:id`
- **Delete Emoji:** `DELETE /emoji/:id`

```bash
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

Everything visual in the app store, backpack, room frames, VIP badges, skins, chat bubbles, and animated `.webp`/`.json` entrances is stored in `/appAssets` and immediately distributed to connected apps via `GET /appAssets/manifest`.

### 3.1 Valid `category` Values
- `frame` (Avatar & Room frames — animated `.webp` / `.gif` or transparent `.png`)
- `entrance` (Room entry animations — `.webp` / `.gif` / Lottie `.json` / `.mp4`)
- `dressup` (Profile dress-up outfits)
- `skin` (Audio/video room background skins)
- `chat_bubble` (In-room chat message bubble styles)
- `vip_badge` / `vip_preview` (VIP badges & banners)
- `pk_chest` / `pk_reward`
- `quick_avatar` / `icon3d` / `ui_graphic` / `lottie` / `banner` / `video`

### 3.2 List Assets & Fetch App Manifest
- `GET /appAssets?category=frame&includeInactive=false`
- `GET /appAssets/manifest` (returns `version`, `baseUrl`, `byKey`, and categorized arrays consumed by the Flutter app on startup)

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
  -F "primaryColor=#00E5FF" \
  -F "secondaryColor=#FFD700" \
  -F "file=@/path/to/winter_antlers.webp"
```

#### Example: Upload a Entry Animation (`.webp` or Lottie `.json`)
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
  -F "file=@/path/to/dragon_entrance.webp"
```

### 3.4 Update or Delete an App Asset
- `PATCH /appAssets/:id` (`multipart/form-data`, upload new `file` or update `price`, `isFree`, `name`, `isActive`, etc.)
- `DELETE /appAssets/:id`

---

## 4. Tips for Best In-App Animation Quality
1. **Frames (`category=frame`)**: Export as transparent-center animated **`.webp`** (looping, `<= 1.5 MB`, ~300x300 px) with the transparent center circle occupying roughly the inner ~65–72% so the user's DP stays clear inside and horns/sparkles sit around and in front of the avatar bezel.
2. **Gift Animations (`POST /gift` -> `animation`)**: Animated **`.webp`**, Lottie **`.json`**, or **`.mp4`** all work directly; provide a crisp static icon in `image` for the gift picker grid and the animated file in `animation`.
3. **Cache Refresh**: Once a gift or asset is created/updated via API, calling `GET /gift` or restarting/re-opening the Gift Sheet / Backpack immediately fetches the updated catalog from MongoDB (`GET /appAssets/manifest` bumps its version hash automatically).
