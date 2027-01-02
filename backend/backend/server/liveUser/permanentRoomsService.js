const { RtcRole, RtcTokenBuilder } = require("agora-access-token");
const User = require("../user/user.model");
const LiveUser = require("./liveUser.model");
const LiveStreamingHistory = require("../liveStreamingHistory/liveStreamingHistory.model");
const AppAsset = require("../appAsset/appAsset.model");
const { resizeSeatsArray } = require("./roomLevelRules");

const PERMANENT_SKIN_SPECS = [
  { key: "skin_nature", name: "Nature", file: "skin_nature.jpg" },
  { key: "skin_party", name: "Neon Party", file: "skin_party.jpg" },
  { key: "skin_beach", name: "Beach", file: "skin_beach.jpg" },
  { key: "skin_jungle", name: "Jungle", file: "skin_jungle.jpg" },
  { key: "skin_dj", name: "DJ Club", file: "skin_dj.jpg" },
  { key: "skin_space", name: "Galaxy Space", file: "skin_space.jpg" },
  { key: "skin_velvet", name: "Midnight Velvet", file: "skin_velvet.jpg" },
  { key: "skin_cyber", name: "Neon Cyber", file: "skin_cyber.jpg" },
  { key: "skin_palace", name: "Imperial Palace", file: "skin_palace.jpg" },
  { key: "skin_coffee", name: "Lofi Coffee", file: "skin_coffee.jpg" },
  { key: "skin_aurora", name: "Aurora Sky", file: "skin_aurora.jpg" },
  { key: "skin_rooftop", name: "Sunset Rooftop", file: "skin_rooftop.jpg" },
  { key: "skin_tokyo", name: "Neon Tokyo", file: "skin_tokyo.jpg" },
  { key: "skin_phoenix", name: "Phoenix Ember", file: "skin_phoenix.jpg" },
  { key: "skin_emerald", name: "Emerald Garden", file: "skin_emerald.jpg" },
  { key: "skin_acoustic", name: "Acoustic Gold", file: "skin_acoustic.jpg" },
  { key: "skin_sapphire", name: "Sapphire Vault", file: "skin_sapphire.jpg" },
  { key: "skin_coral", name: "Deep Coral", file: "skin_coral.jpg" },
  { key: "skin_desert", name: "Starlight Camp", file: "skin_desert.jpg" },
  { key: "skin_crimson", name: "Crimson Arena", file: "skin_crimson.jpg" },
];

const PERMANENT_ROOM_TEMPLATES = [
  {
    index: 1,
    roomNumber: 880001,
    roomName: "Midnight Velvet Lounge",
    dp: "storage/app-assets/avatars/female/1.jpg",
    skin: "Midnight Velvet",
    skinUrl: "storage/app-assets/skins/skin_velvet.jpg",
    topic: "Chill",
    announcement: "Welcome Admins to Midnight Velvet! Tune music, customize lights, or kick off interactive voice polls anytime.",
    presentation: "24/7 Executive Admin Chill Lounge • Full edit controls unlocked.",
  },
  {
    index: 2,
    roomNumber: 880002,
    roomName: "Neon Cyberpunk HQ",
    dp: "storage/app-assets/avatars/male/1.jpg",
    skin: "Neon Cyber",
    skinUrl: "storage/app-assets/skins/skin_cyber.jpg",
    topic: "Tech & Vibe",
    announcement: "System Online! Test cyber frames, switch room modes, or host high-energy PK rounds in real time.",
    presentation: "24/7 Neon Admin Lab • Test PK, music & mic seats freely.",
  },
  {
    index: 3,
    roomNumber: 880003,
    roomName: "Royal Durbar Palace",
    dp: "storage/app-assets/avatars/female/2.jpg",
    skin: "Imperial Palace",
    skinUrl: "storage/app-assets/skins/skin_palace.jpg",
    topic: "Royal",
    announcement: "Step into the Imperial Durbar! Admins enjoy unlimited seat management, custom skins, and golden stage perks.",
    presentation: "Official Royal Admin Suite • Continuous 24/7 broadcast.",
  },
  {
    index: 4,
    roomNumber: 880004,
    roomName: "Lofi Rainy Cafe",
    dp: "storage/app-assets/avatars/male/2.jpg",
    skin: "Lofi Coffee",
    skinUrl: "storage/app-assets/skins/skin_coffee.jpg",
    topic: "Music",
    announcement: "Grab a virtual coffee and drop smooth lofi tracks in Music Mode — edit tracks, mic count, or room theme anytime!",
    presentation: "24/7 Rainy Cafe Audio Retreat • Music Mode Ready.",
  },
  {
    index: 5,
    roomNumber: 880005,
    roomName: "Aurora Borealis Stage",
    dp: "storage/app-assets/avatars/female/3.jpg",
    skin: "Aurora Sky",
    skinUrl: "storage/app-assets/skins/skin_aurora.jpg",
    topic: "Hangout",
    announcement: "Under the northern lights! Admins have full authority to configure Truth & Dare, seating, and announcements.",
    presentation: "Continuous Northern Lights Stage • Admin Sandbox.",
  },
  {
    index: 6,
    roomNumber: 880006,
    roomName: "Sunset Rooftop Party",
    dp: "storage/app-assets/avatars/male/3.jpg",
    skin: "Sunset Rooftop",
    skinUrl: "storage/app-assets/skins/skin_rooftop.jpg",
    topic: "Party",
    announcement: "Golden hour never ends here! Hop on stage, run interactive games, and adjust room permissions with one tap.",
    presentation: "24/7 Rooftop Sunset Hangout • Full Admin Privileges.",
  },
  {
    index: 7,
    roomNumber: 880007,
    roomName: "Neon Tokyo Afterhours",
    dp: "storage/app-assets/avatars/female/4.jpg",
    skin: "Neon Tokyo",
    skinUrl: "storage/app-assets/skins/skin_tokyo.jpg",
    topic: "Nightlife",
    announcement: "Rainy Tokyo lantern vibes running nonstop! Try swapping frames, room covers, or launching watch parties.",
    presentation: "Continuous Afterhours Club • Admin Managed Live Room.",
  },
  {
    index: 8,
    roomNumber: 880008,
    roomName: "Phoenix Ember Arena",
    dp: "storage/app-assets/avatars/male/4.jpg",
    skin: "Phoenix Ember",
    skinUrl: "storage/app-assets/skins/skin_phoenix.jpg",
    topic: "PK Battle",
    announcement: "Rise like a Phoenix! Admins can trigger PK Battles, unlock treasures, and calibrate mic permissions effortlessly.",
    presentation: "24/7 Phoenix Admin Arena • Live Event Control.",
  },
  {
    index: 9,
    roomNumber: 880009,
    roomName: "Emerald Lotus Sanctuary",
    dp: "storage/app-assets/avatars/female/5.jpg",
    skin: "Emerald Garden",
    skinUrl: "storage/app-assets/skins/skin_emerald.jpg",
    topic: "Stories",
    announcement: "Moonlit lotus pond for calm storytelling and late-night admin briefings. All room customization is unlocked!",
    presentation: "Continuous Zen Lotus Room • Full Admin Edit Access.",
  },
  {
    index: 10,
    roomNumber: 880010,
    roomName: "Golden Acoustic Club",
    dp: "storage/app-assets/avatars/male/5.jpg",
    skin: "Acoustic Gold",
    skinUrl: "storage/app-assets/skins/skin_acoustic.jpg",
    topic: "Singing",
    announcement: "Open mic studio running 24/7! Test voice effects, queue MP3 tracks, and spotlight admin singers.",
    presentation: "24/7 Unplugged Vocal Studio • Admin Managed.",
  },
  {
    index: 11,
    roomNumber: 880011,
    roomName: "Sapphire Diamond Vault",
    dp: "storage/app-assets/avatars/female/6.jpg",
    skin: "Sapphire Vault",
    skinUrl: "storage/app-assets/skins/skin_sapphire.jpg",
    topic: "VIP Club",
    announcement: "Inside the Diamond Vault! Configure VIP gates, lock rules, and high-tier gift celebrations with zero restrictions.",
    presentation: "24/7 High-Tier Executive Vault • Admin Managed.",
  },
  {
    index: 12,
    roomNumber: 880012,
    roomName: "Deep Ocean Coral Bar",
    dp: "storage/app-assets/avatars/male/6.jpg",
    skin: "Deep Coral",
    skinUrl: "storage/app-assets/skins/skin_coral.jpg",
    topic: "Relax",
    announcement: "Dive beneath glowing coral waves! Experiment with up to 30 seats, custom tags, and live room boards.",
    presentation: "Continuous Underwater Lounge • Admin Control Room.",
  },
  {
    index: 13,
    roomNumber: 880013,
    roomName: "Starlight Desert Camp",
    dp: "storage/app-assets/avatars/female/7.jpg",
    skin: "Starlight Camp",
    skinUrl: "storage/app-assets/skins/skin_desert.jpg",
    topic: "Mehfil",
    announcement: "Lanterns lit under Milky Way skies! Share poetry, spin Truth & Dare, and tailor every detail of the stage.",
    presentation: "24/7 Desert Lantern Mehfil • All Permissions Unlocked.",
  },
  {
    index: 14,
    roomNumber: 880014,
    roomName: "Crimson Esports Hub",
    dp: "storage/app-assets/avatars/male/7.jpg",
    skin: "Crimson Arena",
    skinUrl: "storage/app-assets/skins/skin_crimson.jpg",
    topic: "Gaming",
    announcement: "Squad comms live 24/7! Admins can lock/unlock individual mics, mute noise, and run tournament briefings.",
    presentation: "Continuous Gaming Command Hub • Admin Managed.",
  },
  {
    index: 15,
    roomNumber: 880015,
    roomName: "Whispering Pines Radio",
    dp: "storage/app-assets/avatars/female/8.jpg",
    skin: "Nature",
    skinUrl: "storage/app-assets/skins/skin_nature.jpg",
    topic: "Nature",
    announcement: "Fresh mountain breeze on air continuously! Admins enjoy full DP, title, skin, and broadcast permissions.",
    presentation: "24/7 Woodland Radio • Full Admin Controls.",
  },
  {
    index: 16,
    roomNumber: 880016,
    roomName: "Neon Carnival Stage",
    dp: "storage/app-assets/avatars/male/8.jpg",
    skin: "Neon Party",
    skinUrl: "storage/app-assets/skins/skin_party.jpg",
    topic: "Carnival",
    announcement: "Nonstop party lights and celebration! Launch emoji showers, lucky treasures, and interactive countdowns.",
    presentation: "Continuous Party Carnival • Admin Sandbox.",
  },
  {
    index: 17,
    roomNumber: 880017,
    roomName: "Coral Cove Sunset",
    dp: "storage/app-assets/avatars/female/9.jpg",
    skin: "Beach",
    skinUrl: "storage/app-assets/skins/skin_beach.jpg",
    topic: "Beach",
    announcement: "Endless coastal waves and laid-back admin chats! Update announcements or switch room modes in one tap.",
    presentation: "24/7 Beachfront Audio Club • Admin Managed.",
  },
  {
    index: 18,
    roomNumber: 880018,
    roomName: "Mystic Rainforest Jam",
    dp: "storage/app-assets/avatars/male/9.jpg",
    skin: "Jungle",
    skinUrl: "storage/app-assets/skins/skin_jungle.jpg",
    topic: "Adventure",
    announcement: "Explore the emerald canopy live! Customize seats, lock codes, and co-admin roles anytime.",
    presentation: "Continuous Jungle Oasis • Full Edit Permissions.",
  },
  {
    index: 19,
    roomNumber: 880019,
    roomName: "Midnight Turntable Deck",
    dp: "storage/app-assets/avatars/female/10.jpg",
    skin: "DJ Club",
    skinUrl: "storage/app-assets/skins/skin_dj.jpg",
    topic: "DJ Mix",
    announcement: "DJ booth spinning 24/7! Cue room music, toggle PK battles, and test spatial speaker settings live.",
    presentation: "24/7 Live DJ Booth • Admin Full Access.",
  },
  {
    index: 20,
    roomNumber: 880020,
    roomName: "Cosmic Nebula Observatory",
    dp: "storage/app-assets/avatars/male/10.jpg",
    skin: "Galaxy Space",
    skinUrl: "storage/app-assets/skins/skin_space.jpg",
    topic: "Galaxy",
    announcement: "Zero-gravity admin command lounge! Edit room names, avatars, themes, and moderation settings without limits.",
    presentation: "24/7 Interstellar Admin Station • Continuous Live.",
  },
];

let _monitorInterval = null;
let _isEnsuring = false;
const _tokenRefreshedAt = new Map();

async function syncPermanentSkinAssets() {
  try {
    for (let i = 0; i < PERMANENT_SKIN_SPECS.length; i++) {
      const s = PERMANENT_SKIN_SPECS[i];
      await AppAsset.findOneAndUpdate(
        { key: s.key },
        {
          $setOnInsert: {
            key: s.key,
            category: "skin",
            name: s.name,
            description: `Room Skin: ${s.name}`,
            filePath: `storage/app-assets/skins/${s.file}`,
            url: `https://api.chatallucan.com/storage/app-assets/skins/${s.file}`,
            previewUrl: `https://api.chatallucan.com/storage/app-assets/skins/${s.file}`,
            sortOrder: i + 1,
            isActive: true,
          },
        },
        { upsert: true, new: true }
      );
    }
  } catch (err) {
    console.warn("[PermanentRooms] syncPermanentSkinAssets warn:", err.message);
  }
}

async function resolveRoomHostsAndAdminList() {
  const admins = await User.find({
    $or: [{ isAppAdmin: true }, { isAdmin: true }],
    isDeleted: { $ne: true },
  })
    .sort({ createdAt: 1 })
    .select("_id name profileImage email isAppAdmin isAdmin")
    .lean();

  const adminIdList = admins.map((a) => a._id.toString());
  return { adminIdList };
}

/**
 * Ensures each of the 20 continuous audio rooms owns a distinct virtual host userId
 * so socket room keys (`liveUserRoom`), Follow/Gift IDs, and client room matching never collide across rooms.
 */
async function resolveSystemRoomHost(tpl, baseAssetUrl) {
  const hostEmail = `system_room_host_${tpl.index}@chatallucan.com`;
  let host = await User.findOne({ email: hostEmail });
  if (!host) {
    host = await User.create({
      name: tpl.roomName,
      email: hostEmail,
      isAppAdmin: false,
      isAdmin: false,
      isFake: false,
      isApproved: true,
      loginType: 0,
      profileImage: baseAssetUrl + tpl.dp,
      uniqueId: tpl.roomNumber,
      roomName: tpl.roomName,
      roomImage: baseAssetUrl + tpl.dp,
      roomNumber: tpl.roomNumber,
    });
  } else {
    let dirty = false;
    if (host.isFake === true) {
      host.isFake = false;
      dirty = true;
    }
    if (!host.isApproved) {
      host.isApproved = true;
      dirty = true;
    }
    if (!host.uniqueId) {
      host.uniqueId = tpl.roomNumber;
      dirty = true;
    }
    if (!host.roomName) {
      host.roomName = host.name || tpl.roomName;
      dirty = true;
    }
    if (!host.roomImage && host.profileImage) {
      host.roomImage = host.profileImage;
      dirty = true;
    }
    if (dirty) await host.save();
  }
  return host;
}

function buildAgoraRoomToken(channelName) {
  const appKey = (global.settingJSON && global.settingJSON.agoraKey) || process.env.AGORA_KEY || "1157aaab348246c98c316680d6e8ebac";
  const appCert = (global.settingJSON && global.settingJSON.agoraCertificate) || process.env.AGORA_CERT || "20cd864973c248a5b81a23d7da51cd88";
  try {
    const expirationTimeInSeconds = 24 * 3600;
    const currentTimestamp = Math.floor(Date.now() / 1000);
    const privilegeExpiredTs = currentTimestamp + expirationTimeInSeconds;
    return RtcTokenBuilder.buildTokenWithUid(appKey, appCert, channelName, 0, RtcRole.PUBLISHER, privilegeExpiredTs);
  } catch (err) {
    console.warn("[PermanentRooms] token build error:", err.message);
    return "";
  }
}

async function ensurePermanentAdminRooms() {
  if (_isEnsuring) return;
  _isEnsuring = true;
  try {
    await syncPermanentSkinAssets();
    const { adminIdList } = await resolveRoomHostsAndAdminList();
    const baseAssetUrl = "https://api.chatallucan.com/";
    const usedChannels = new Set();

    for (const tpl of PERMANENT_ROOM_TEMPLATES) {
      const roomHost = await resolveSystemRoomHost(tpl, baseAssetUrl);
      let existing = await LiveUser.findOne({
        isPermanentAdminRoom: true,
        permanentRoomIndex: tpl.index,
      });

      if (!existing) {
        const initRoomName = (roomHost.roomName || "").toString().trim() || tpl.roomName;
        const initRoomDp = (roomHost.roomImage || roomHost.profileImage || "").toString().trim() || (baseAssetUrl + tpl.dp);
        const initRoomSkin = (roomHost.roomSkin || "").toString().trim() || tpl.skin;
        const initTopic = (roomHost.roomTopic || "").toString().trim() || tpl.topic;
        const initAnnouncement = (roomHost.roomAnnouncement || "").toString().trim() || tpl.announcement;
        const initPresentation = (roomHost.roomPresentation || "").toString().trim() || tpl.presentation;
        const initMicCount = Math.max(1, Number(roomHost.roomMicCount) || 10);

        const history = await LiveStreamingHistory.create({
          userId: roomHost._id,
          coverImage: initRoomDp,
          profileImage: initRoomDp,
          startTime: new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" }),
          isPrivateLive: false,
        });

        const channelId = history._id.toString();
        usedChannels.add(channelId);
        const token = buildAgoraRoomToken(channelId);
        _tokenRefreshedAt.set(tpl.index, Date.now());
        const seats = resizeSeatsArray([], initMicCount);

        existing = await LiveUser.create({
          name: initRoomName,
          country: "Global",
          profileImage: initRoomDp,
          coverImage: initRoomDp,
          token,
          channel: channelId,
          coin: 0,
          diamond: 0,
          agoraUID: 0,
          view: [],
          userId: roomHost._id,
          liveStreamingId: history._id,
          seats,
          isMultiLive: false,
          isAudioLive: true,
          isVideoRoom: false,
          isPrivateLive: false,
          isPermanentAdminRoom: true,
          permanentRoomIndex: tpl.index,
          isHostOffline: true,
          type: 2,
          micCount: initMicCount,
          micPermission: (roomHost.micPermission || roomHost.roomMicPermission || "Everyone").toString(),
          roomEnterPermission: (roomHost.roomEnterPermission || "Everyone").toString(),
          mode: "chat",
          roomName: initRoomName,
          roomTitle: initRoomName,
          roomImage: initRoomDp,
          roomSkin: initRoomSkin,
          theme: initRoomSkin,
          roomTopic: initTopic,
          announcement: initAnnouncement,
          roomPresentation: initPresentation,
          roomNumber: tpl.roomNumber,
          roomLevel: 10,
          roomExp: 1000,
          roomTargetExp: 5250,
          adminId: roomHost._id,
          adminName: "Admin Managed",
          adminImage: initRoomDp,
          admins: adminIdList,
        });
      } else {
        let dirty = false;
        // Assign isolated per-room virtual host userId so rooms never collide
        if (!existing.userId || existing.userId.toString() !== roomHost._id.toString()) {
          existing.userId = roomHost._id;
          existing.adminId = roomHost._id;
          dirty = true;
        }
        // Guarantee globally unique channel per room & refresh Agora token reliably every 10h
        let ch = (existing.channel || existing.liveStreamingId || existing._id).toString();
        if (!ch || usedChannels.has(ch)) {
          ch = (existing.liveStreamingId && !usedChannels.has(existing.liveStreamingId.toString()))
            ? existing.liveStreamingId.toString()
            : existing._id.toString();
          existing.channel = ch;
          dirty = true;
        }
        usedChannels.add(ch);
        const lastRefreshMs = _tokenRefreshedAt.get(tpl.index) || 0;
        if (!existing.token || Date.now() - lastRefreshMs > 10 * 3600 * 1000) {
          existing.channel = ch;
          existing.token = buildAgoraRoomToken(ch);
          _tokenRefreshedAt.set(tpl.index, Date.now());
          dirty = true;
        }
        // Preserve admin edits; only populate defaults if fields are completely empty
        if (!existing.roomEnterPermission || existing.roomEnterPermission === "Admin Only") {
          existing.roomEnterPermission = "Everyone";
          dirty = true;
        }
        if (!existing.roomPresentation) {
          existing.roomPresentation = tpl.presentation;
          dirty = true;
        }
        // Keep admin roster in sync so any newly added App Admin automatically has full permissions
        const currentAdmins = Array.isArray(existing.admins) ? existing.admins.map((a) => a.toString()) : [];
        const mergedAdmins = Array.from(new Set([...currentAdmins, ...adminIdList]));
        if (mergedAdmins.length !== currentAdmins.length) {
          existing.admins = mergedAdmins;
          dirty = true;
        }
        if (!existing.isAudioLive) {
          existing.isAudioLive = true;
          existing.type = 2;
          dirty = true;
        }
        if (dirty) {
          await existing.save();
        }
      }
    }
    console.log("[PermanentRooms] Verified all 20 continuous open audio live rooms with isolated channels.");
  } catch (err) {
    console.error("[PermanentRooms] ensurePermanentAdminRooms error:", err);
  } finally {
    _isEnsuring = false;
  }
}

async function cleanupOrphanedSeatsOnBoot() {
  try {
    const rooms = await LiveUser.find({});
    let cleanedSeats = 0;
    for (const r of rooms) {
      if (!Array.isArray(r.seats)) continue;
      const hostIdStr = r.userId ? r.userId.toString() : "";
      const activeViewerIds = new Set(
        (r.view || [])
          .filter((v) => v && v.isAdd !== false && v.userId)
          .map((v) => v.userId.toString())
      );
      let dirty = false;
      for (let i = 0; i < r.seats.length; i++) {
        const s = r.seats[i];
        if (!s || !s.userId) continue;
        const sid = s.userId.toString();
        const isPersistentHostSeat = i === 0 && sid === hostIdStr && !r.isPermanentAdminRoom && !r.isFamilyRoom;
        if (!isPersistentHostSeat && !activeViewerIds.has(sid)) {
          r.seats[i] = {
            userId: null,
            uniqueId: null,
            agoraUID: null,
            name: null,
            profileImage: null,
            isMuted: false,
            isVideoMuted: false,
            isLocked: Boolean(s.isLocked === true),
            seatIndex: i,
          };
          dirty = true;
          cleanedSeats++;
        }
      }
      if (dirty) {
        r.markModified("seats");
        await r.save();
      }
    }
    if (cleanedSeats > 0) {
      console.log(`[PermanentRooms] Pruned ${cleanedSeats} orphaned seats on startup.`);
    }
  } catch (err) {
    console.warn("[PermanentRooms] cleanupOrphanedSeatsOnBoot warn:", err.message);
  }
}

function startPermanentRoomsMonitor() {
  cleanupOrphanedSeatsOnBoot().catch(() => {});
  if (_monitorInterval) return;
  _monitorInterval = setInterval(() => {
    ensurePermanentAdminRooms().catch((e) => console.error("[PermanentRooms] interval error:", e));
  }, 60 * 1000);
}

module.exports = {
  PERMANENT_SKIN_SPECS,
  PERMANENT_ROOM_TEMPLATES,
  ensurePermanentAdminRooms,
  startPermanentRoomsMonitor,
  buildAgoraRoomToken,
};
