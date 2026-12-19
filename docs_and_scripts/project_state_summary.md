# Tindo Project State & Implementation Summary

This document serves as a persistent reference for the current state of the Tindo Flutter application and the Superadmin Node.js backend. It outlines the specific UI customizations, functionalities, and architectural patterns implemented to ensure consistency and prevent regressions in future updates.

## 1. Live Audio Room Enhancements (Host & Audience)

### Architectural Flow
- **Room Config**: `RoomConfigBottomSheet.dart` -> **Controller**: `Golive_controller.dart` -> **Host View**: `AudioLiveScreen.dart`
- **Audience Entry**: `audio_board_view.dart` -> **Audience View**: `AudioStreamingScreen.dart`

### Dynamic Layout & Seat Management
- **Seat Count Selection**: The Host can select between 1 and 20 seats using a slider before going live.
- **Dynamic 1+4+5 Layout**: 
  - The old `HeartPainterView` and `InfinityPainter` have been entirely **removed** to prevent layout overflows and graphical bugs.
  - If the room has exactly **10 seats**, a custom premium layout is rendered:
    - Top row: 1 Large Seat (Host) and 4 Regular Seats (Guests).
    - Bottom row: 5 Regular Seats.
  - For any other seat count (1-9, or 11-20), a responsive `Wrap` grid is used to adaptively fit all seats.
- **Consistent Audience View**: The `AudioStreamingScreen.dart` has been synced to mirror the exact same seat layout logic as the Host, relying on the `seats.length` derived from socket updates.

### Premium UI & Aesthetics
- **Dynamic Room Skins**: The room background dynamically updates based on the `roomSkin` parameter (e.g., Space, Birthday, Ocean). The backend passes this down to the audience via `audio_board_view.dart`.
- **Top Header**: 
  - Standardized to feature the 3-dots Menu, Share Icon, and Power/Exit Button.
- **Side Interaction Buttons**: 
  - Completely replaced the old circular UI with modern, rounded-square semi-transparent icons.
  - Buttons include: **Security**, **PK** (Purple), **GET** (Gift Box, Amber), and **Intimacy Bond** (Weekend/Badge, Purple).
- **Interactive Menus**:
  - `_showMenuBottomSheet`: Pop-up triggered by the 3-dots icon. Contains Room Skin, Theme, Announcement, Clean Chat, Room Premium, Room Backpack, Effect Settings, and Mic Count toggles.
  - `_showPlayCenterBottomSheet`: Pop-up containing Play Center features like Lucky Wheel, PK, Room PK, and Intimacy Bond.

## 2. Superadmin & Backend Architecture (Node.js)

The backend is built with Node.js and Express, heavily relying on Socket.io for real-time interactions. 
Key modules include:
- `admin`, `appAdmin`: Core admin and superadmin dashboard logic.
- `liveStreamingHistory`, `liveUser`, `liveView`: Manages the lifecycle of live rooms, audience tracking, and historical data.
- `pkBattle`, `intimacyBond`, `roomTask`: specialized modules for gamified room features.
- `gift`, `userGift`, `wallet`: Financial and virtual currency transactions.

## 3. Important Directives for Future Modifications
- **Aesthetic Consistency**: Do not revert to default Flutter UI elements (like basic circular buttons). Always use the semi-transparent, highly styled stack containers implemented for the action icons.
- **Do not hardcode seat arrays**: Seat layouts must remain dynamic and handle arrays of length 1 to 20 gracefully.
- **Parity between Host and Audience**: Any change made to `AudioLiveScreen.dart` MUST be mirrored in `AudioStreamingScreen.dart` to prevent visual desyncs.

*Last Updated: August 28, 2026*
Added RoomProfileBottomSheet for Host
