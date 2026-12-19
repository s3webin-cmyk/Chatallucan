# KKLive System Architecture & Documentation
**Last Updated: August 2026**

## STRICT SYSTEM DIRECTIVES (CRITICAL)
- **NO UNAUTHORIZED CHANGES**: Never modify code on your own while compiling or solving errors. Only apply fixes explicitly authorized by the user. 
- **NO AUTO-ROLLBACKS**: Never revert to previous UIs or previous branches unless explicitly ordered. The Audio Room UI is highly customized and took significant effort to build.
- **WAIT FOR PERMISSION**: Do not run `flutter build apk`, `gradlew`, or execute build scripts without explicit permission.

---

## 1. High-Level Architecture
The KKLive system consists of three main pillars:
1. **Tindo (Flutter App)**: The client application (located in `/tindo`).
2. **Node.js Backend API**: The main database and REST/Socket.io server (located in `/backend/server`).
3. **React Superadmin Panel**: The web dashboard for admins (located in `/frontend`).

Database: **MongoDB**.
State Management (Flutter): **GetX**.
Real-time Communication: **Socket.io** (Ported in Node backend via `socket.js`, connected in Flutter via `liveStreamingController.dart` / `AudioLiveScreen.dart`).

---

## 2. Flutter Application (`/tindo`)
### Key UI Implementations

#### Audio Live Screen (`lib/app/modules/home/views/Live Streaming/AudioLiveScreen.dart`)
This is the most heavily modified file in the app. It handles live audio rooms and contains highly dynamic UI structures injected over multiple phases.

**Major Features & Widgets in Audio Room**:
1. **Dynamic Room Skin**: The room's background image fetches a URL (`roomSkinUrl`) from the backend.
2. **Top Bar (Host Info & Options)**:
   - Left side: Host Avatar, Name, ID, Gold Trophy (Level/Score).
   - Right side: Viewers Count, Gold Ribbon Badge (Task Progress), Gold Ticket (Room Tasks), Share, More, Exit.
3. **Dynamic Mics (Wrap Layout)**: 
   - Dynamically supports up to 20 seats (controlled by `maxSeats` state).
   - Shows translucent circular seats.
4. **Right Floating Column**:
   - Contains a vertical stack of floating widgets: Dragon/Treasure Level Indicator, Promo Banner, Chat Bubble Badge, PK Rewards Chest, Gift Box, Armchair.
5. **Bottom Navigation**:
   - Speaker toggle, Mic toggle, Smiley/Emoji, Chat Input bubble.
   - Right side: Gold Chest, Recharge Bonus, Grid Menu (Play Center).

#### Dynamic Bottom Sheets (Injected in Phase 2 & 3)
1. **Task Progress Sheet (`_showTaskProgressSheet`)**: 
   - Opened by the "Ribbon Badge". 
   - Shows "Today's Task Progress" and Intimacy points.
2. **Room Task Sheet (`_showRoomTaskSheet`)**:
   - Opened by the "Ticket Badge".
   - Shows advanced tasks (New Tag users) with "Go" buttons.
3. **More Menu (`_showMoreMenu`)**:
   - Opened by the 3-dots icon.
   - Standard popup menu (Room skin, Theme, Announcement, Lock, Room Premium, etc.).
4. **Room Mode / Grid Menu (`_showRoomModeSheet`)**:
   - Opened by the Grid icon.
   - Shows a "Room Mode" grid (Truth & Dare, Undercover, Ludo, etc.).
   - Shows a "Play Center" grid (Music, PK, Room PK, Intimacy Bond).
5. **Intimacy Bond Popup (`_showIntimacyBondSheet`)**:
   - Opened via the "Intimacy Bond" grid item.
   - Chest graphic with selectable duration (5 or 10 mins). Confirms via `IntimacyBond` API.
6. **PK Rewards Sheet (`_showPKRewardsSheet`)**:
   - Opened via the Gold Chest in the right floating column.
   - Features 4 selectable chests (Copper, Silver, Gold, Platinum).
   - Dynamic 0-100% "Power bar" and dynamic grid of rewards (diamonds, frames, rings) fetched per chest.
7. **In-Room PK Battle (`_buildInRoomPKWidget`)**:
   - Triggered via "Room PK" in the Play center. Shows a modal to select a user in the room.
   - Fires `pkBattleRequest` socket event. 
   - Displays a bottom-anchored tug-of-war progress bar widget comparing host vs opponent scores.

---

## 3. Node.js Backend (`/backend/server`)

### Real-Time Sockets (`/backend/socket.js`)
Manages all WebRTC (Agora) signaling and live interactions.
- **Room PK Events**: `pkBattleRequest`, `pkBattleAccept`, `pkBattleStart`, `sendPKChallenge`, `acceptPKChallenge`, `declinePKChallenge`.
- **PK Rewards Event**: `ClaimPKReward` (Issues diamond rewards to users based on chest unlocks).
- **Seat Management**: `requestSeat`, `acceptSeat`, `declineSeat`, `seatUpdate`, `inviteSeat`, `joinSeat`.

### Custom REST APIs Injected
1. **Room Tasks (`/roomTask`)**:
   - Tracks daily tasks for the "Today's Task Progress" UI.
   - Tracks `micTimeMins`, `sharedRoomCount`, `sentDiamondGift`, `newTagUsersFollowing`, etc.
   - Routes: `GET /daily`, `POST /update`, `GET /admin/all`.
2. **Intimacy Bond (`/intimacyBond`)**:
   - Tracks active intimacy sessions between users in a room.
   - Schema: `liveStreamingId`, `giftName`, `durationMinutes`, `endTime`, `isActive`.
   - Routes: `POST /create`, `GET /active`.

---

## 4. Superadmin Panel (`/frontend`)
The superadmin panel is built on **React 18** and **Redux**, utilizing **Bootstrap 5**, **MUI (Material UI)**, and **ApexCharts**. 
- Handles the overall administration of the app (Users, Hosts, Live Streams, Gifts, Coins, Tasks, Reports, Admins).

---

## Emergency Context Restoration Guide
If memory is wiped or the agent is reset:
1. **DO NOT OVERWRITE** `AudioLiveScreen.dart` with a fresh generated file. It contains 2,500+ lines of meticulous, hand-crafted UI.
2. The user has expressly forbidden autonomous code deletion or auto-fixes for compilation errors.
3. If asked about the UI design, refer to the screenshots uploaded during August 24-28, 2026. The UI is built around highly visual, dynamic BottomSheets and translucent widgets over a live Agora stream.
