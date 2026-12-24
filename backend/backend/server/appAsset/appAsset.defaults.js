// Canonical seed entries for all offloaded Flutter app assets.
// Keeps full parity with previously bundled Images/, lottie/, and assets/ files.

const VIP_FRAME_DEFS = [
  { key: "vip_badge_1", name: "Azure Wings VIP 1 Frame", file: "frames/vip_frame_1.png", legacy: ["Images/vip_frame_1.png"], c1: "0xFF00E5FF", c2: "0xFF00B0FF", hint: "Unlocked at VIP 1 (9,000 Points)", desc: "Luminous cyan winged shield VIP avatar frame", level: 1 },
  { key: "vip_badge_2", name: "Solar Crown VIP 2 Frame", file: "frames/vip_frame_2.png", legacy: ["Images/vip_frame_2.png"], c1: "0xFFFFD700", c2: "0xFFFF8F00", hint: "Unlocked at VIP 2 (18,000 Points)", desc: "Gilded solar frame with floating crown jewels", level: 2 },
  { key: "vip_badge_3", name: "Amethyst Crest VIP 3 Frame", file: "frames/vip_frame_3.png", legacy: ["Images/vip_frame_3.png"], c1: "0xFF9C27B0", c2: "0xFFE040FB", hint: "Unlocked at VIP 3 (27,000 Points)", desc: "Purple gem-studded royal crest avatar frame", level: 3 },
  { key: "vip_badge_4", name: "Emerald Dragon VIP 4 Frame", file: "frames/vip_frame_4.png", legacy: ["Images/vip_frame_4.png"], c1: "0xFF00E676", c2: "0xFF1DE9B6", hint: "Unlocked at VIP 4 (36,000 Points)", desc: "Emerald dragon scale warrior avatar frame with horns", level: 4 },
  { key: "vip_badge_5", name: "Imperial Diamond VIP 5 Frame", file: "frames/vip_frame_diamond_5.png", legacy: ["Images/vip_frame_diamond_5.png"], c1: "0xFFE0F7FA", c2: "0xFF80DEEA", hint: "Unlocked at VIP 5 (45,000 Points)", desc: "Imperial diamond crown avatar frame with platinum wings", level: 5 },
  { key: "vip_badge_6", name: "Cyber Valkyrie VIP 6 Frame", file: "frames/vip_frame_6.png", legacy: ["Images/vip_frame_6.png"], c1: "0xFF00E5FF", c2: "0xFFD500F9", hint: "Unlocked at VIP 6 (54,000 Points)", desc: "High-tech electric cyan and magenta cyber laser frame", level: 6 },
  { key: "vip_badge_7", name: "Solar Flare VIP 7 Frame", file: "frames/vip_frame_solar_7.png", legacy: ["Images/vip_frame_solar_7.png"], c1: "0xFFFF3D00", c2: "0xFFFFAB00", hint: "Unlocked at VIP 7 (63,000 Points)", desc: "Burning solar flare golden phoenix avatar frame", level: 7 },
  { key: "vip_badge_8", name: "Poseidon Leviathan VIP 8 Frame", file: "frames/vip_frame_ocean_8.png", legacy: ["Images/vip_frame_ocean_8.png"], c1: "0xFF0288D1", c2: "0xFF00E5FF", hint: "Unlocked at VIP 8 (72,000 Points)", desc: "Aquamarine trident and sapphire ocean vortex frame", level: 8 },
  { key: "vip_badge_9", name: "Ice Dragon VIP 9 Frame", file: "frames/vip_frame_ice_9.png", legacy: ["Images/vip_frame_ice_9.png"], c1: "0xFF80D8FF", c2: "0xFFE0F7FA", hint: "Unlocked at VIP 9 (81,000 Points)", desc: "Glacial ice crystal spikes and frost dragon wings frame", level: 9 },
  { key: "vip_badge_10", name: "Astral Galaxy VIP 10 Frame", file: "frames/vip_frame_galaxy_10.png", legacy: ["Images/vip_frame_galaxy_10.png"], c1: "0xFF7C4DFF", c2: "0xFFE040FB", hint: "Unlocked at VIP 10 (90,000 Points)", desc: "Deep violet cosmic stardust & orbiting planets frame", level: 10 },
  { key: "vip_badge_11", name: "Seraph Archangel VIP 11 Frame", file: "frames/vip_frame_seraph_11.png", legacy: ["Images/vip_frame_seraph_11.png"], c1: "0xFFFFD54F", c2: "0xFFFFAB00", hint: "Unlocked at VIP 11 (99,000 Points)", desc: "Six glowing golden archangel wings & holy halo frame", level: 11 },
  { key: "vip_badge_12", name: "Sovereign Emperor VIP 12 Frame", file: "frames/vip_frame_emperor_12.png", legacy: ["Images/vip_frame_emperor_12.png"], c1: "0xFF512DA8", c2: "0xFFFFD700", hint: "Unlocked at VIP 12 (108,000 Points)", desc: "Royal midnight blue velvet & imperial gold crown frame", level: 12 },
  { key: "vip_badge_13", name: "Titan Thunder VIP 13 Frame", file: "frames/vip_frame_titan_13.png", legacy: ["Images/vip_frame_titan_13.png"], c1: "0xFFFFEA00", c2: "0xFFFF9100", hint: "Unlocked at VIP 13 (117,000 Points)", desc: "Olympian Zeus lightning bolts and gold laurel frame", level: 13 },
  { key: "vip_badge_14", name: "Obsidian Dragon VIP 14 Frame", file: "frames/vip_frame_obsidian_14.png", legacy: ["Images/vip_frame_obsidian_14.png"], c1: "0xFF212121", c2: "0xFFFF1744", hint: "Unlocked at VIP 14 (126,000 Points)", desc: "Black diamond dragon scales and glowing ruby eye frame", level: 14 },
  { key: "vip_badge_15", name: "Celestial Universe VIP 15 Frame", file: "frames/vip_frame_celestial_15.png", legacy: ["Images/vip_frame_celestial_15.png"], c1: "0xFF651FFF", c2: "0xFF00E5FF", hint: "Unlocked at VIP 15 (135,000 Points)", desc: "Prismatic rainbow holographic angel wings & multiverse frame", level: 15 },
  { key: "vip_badge_16", name: "Supreme Sovereign VIP 16 Frame", file: "frames/vip_frame_god_16.png", legacy: ["Images/vip_frame_god_16.png"], c1: "0xFFFFD700", c2: "0xFFFFFFFF", hint: "Unlocked at VIP 16 (144,000 Points)", desc: "The pinnacle Supreme Sovereign diamond avatar frame", level: 16 },
];

const STORE_FRAME_DEFS = [
  { key: "frame_royal_gold", name: "Royal Golden Wings", subCat: "Royal", file: "frames/frame_royal_gold.png", legacy: ["Images/frame_royal_gold.png"], c1: "0xFFFFD700", c2: "0xFFFF8F00", price: 5000, hint: "5,000 Coins or VIP 3", desc: "Glorious golden wings, filigree laurels and royal crest" },
  { key: "frame_cyber_neon", name: "Cyber Neon VIP", subCat: "Futuristic", file: "frames/vip_frame_6.png", legacy: [], c1: "0xFF00E5FF", c2: "0xFFD500F9", price: 3000, hint: "3,000 Coins or PK Challenge", desc: "Pulsing dual-tone cyan & magenta neon tech halo" },
  { key: "frame_dragon_fire", name: "Dragon Blaze", subCat: "Mythic", file: "frames/vip_frame_solar_7.png", legacy: [], c1: "0xFFFF3D00", c2: "0xFFFFAB00", price: 4500, hint: "4,500 Coins or 10 PK Wins", desc: "Fierce roaring dragon fire aura and embers" },
  { key: "frame_galaxy_nebula", name: "Galactic Astral", subCat: "Cosmic", file: "frames/vip_frame_galaxy_10.png", legacy: [], c1: "0xFF7C4DFF", c2: "0xFF00E5FF", price: 3500, hint: "3,500 Coins or VIP 2", desc: "Cosmic astral shimmer with starlight sparkles" },
  { key: "frame_rose_gold", name: "Romantic Rose", subCat: "Romantic", file: "", legacy: [], c1: "0xFFFF4081", c2: "0xFFFFD180", price: 2500, hint: "2,500 Coins or Store", desc: "Enchanted rose gold crystal laurel wreath" },
  { key: "frame_diamond_monarch", name: "Diamond Monarch", subCat: "Royal", file: "frames/vip_frame_diamond_5.png", legacy: [], c1: "0xFFE0F7FA", c2: "0xFF80DEEA", price: 8000, hint: "8,000 Coins or VIP 5", desc: "Radiant crystal diamond crown halo" },
  { key: "frame_emerald_glory", name: "Emerald Grandee", subCat: "Noble", file: "frames/vip_frame_4.png", legacy: [], c1: "0xFF00E676", c2: "0xFF1DE9B6", price: 4000, hint: "4,000 Coins or Noble Rank", desc: "Luminous emerald gemstone frame" },
  { key: "frame_ruby_warlord", name: "Ruby Champion", subCat: "Battle", file: "frames/vip_frame_obsidian_14.png", legacy: [], c1: "0xFFFF1744", c2: "0xFFFF5252", price: 4200, hint: "4,200 Coins or PK Legend", desc: "Fiery battle-hardened ruby warlord crest" },
  { key: "frame_silver", name: "Silver Glow", subCat: "Classic", file: "", legacy: [], c1: "0xFFCFD8DC", c2: "0xFF90A4AE", price: 500, hint: "500 Coins or Level 1", desc: "Sleek silver metal rim" },
  { key: "frame_gold", name: "Golden Crown", subCat: "Classic", file: "frames/vip_frame_2.png", legacy: [], c1: "0xFFFFD700", c2: "0xFFFFA000", price: 2000, hint: "2,000 Coins or VIP 1", desc: "Classic gold rim with crown" },
  { key: "frame_diamond", name: "Diamond Halo", subCat: "Classic", file: "frames/vip_frame_diamond_5.png", legacy: [], c1: "0xFFE0F7FA", c2: "0xFF80DEEA", price: 10000, hint: "10,000 Coins or VIP 5", desc: "Radiant high-tier diamond halo" },
  { key: "frame_elite", name: "Elite SVIP", subCat: "VIP", file: "frames/vip_frame_god_16.png", legacy: [], c1: "0xFFFFD700", c2: "0xFFFFFFFF", price: 50000, hint: "50,000 Coins or VIP 16", desc: "The ultimate SVIP status crest" },
  { key: "frame_frost_stag", name: "Frost Crystal Stag", subCat: "Mythic", file: "frames/frame_frost_stag.webp", legacy: [], c1: "0xFF00E5FF", c2: "0xFFBEEFFF", price: 6000, hint: "6,000 Coins • Animated Winter Stag", desc: "Luminous icy crystal antler frame with pine tree, crystal stag & hanging stars" },
  { key: "frame_phoenix_ruby", name: "Phoenix Ruby Wings", subCat: "Mythic", file: "frames/frame_phoenix_ruby.webp", legacy: [], c1: "0xFFFFC83C", c2: "0xFFFF325A", price: 7500, hint: "7,500 Coins • Animated Wings", desc: "Molten-gold & ruby filigree halo crowned with blazing golden phoenix wings" },
  { key: "frame_amethyst_lotus", name: "Amethyst Lotus Lantern", subCat: "Royal", file: "frames/frame_amethyst_lotus.webp", legacy: [], c1: "0xFFD76EFF", c2: "0xFFFFCD5F", price: 8800, hint: "8,800 Coins • Animated Lotus", desc: "Royal amethyst mandala filigree blooming with lotus petals and warm sky lanterns" },
  { key: "frame_jade_dragon", name: "Astral Jade Dragon", subCat: "Mythic", file: "frames/frame_jade_dragon.webp", legacy: [], c1: "0xFF1EF09B", c2: "0xFFFFD75A", price: 12000, hint: "12,000 Coins • Animated Dragon", desc: "Luminous emerald-jade celestial dragon coiled around a shimmering golden ring" },
  { key: "frame_ocean_mermaid", name: "Ocean Mermaid Crown", subCat: "Royal", file: "frames/frame_ocean_mermaid.webp", legacy: [], c1: "0xFF00F2EB", c2: "0xFFFFE69B", price: 9500, hint: "9,500 Coins • Animated Bubbles", desc: "Iridescent aquamarine crystal waves, golden trident crown, swaying pearls & rising ocean bubbles" },
  { key: "frame_cyber_mecha", name: "Cyber Mecha Halo", subCat: "Futuristic", file: "frames/frame_cyber_mecha.webp", legacy: [], c1: "0xFF00EBFF", c2: "0xFFFF41DC", price: 11000, hint: "11,000 Coins • Animated Cyber HUD", desc: "Gunmetal holographic HUD halo with counter-rotating neon arcs & streaking cyber superbike" },
];

const DRESSUP_DEFS = [
  { key: "casual_tank", name: "Sporty Tank & Shorts", file: "dressups/casual_tank.jpg", femaleFile: "dressups/avatar_3d_female.jpg", legacy: ["Images/avatar_3d_casual.jpg", "Images/avatar_3d_female.jpg"], price: 0, vipRequirement: 0, desc: "Classic sporty athletic avatar look", glow: ["0xFF7C4DFF", "0xFF536DFE"] },
  { key: "cyber_neon", name: "Cyber Neon Streetwear", file: "dressups/cyber_neon.jpg", legacy: ["Images/avatar_3d_cyber.jpg"], price: 2000, vipRequirement: 1, desc: "Futuristic glowing cyberpunk attire", glow: ["0xFF00E5FF", "0xFFD500F9"] },
  { key: "royal_tuxedo", name: "Royal Golden Tuxedo", file: "dressups/royal_tuxedo.jpg", legacy: ["Images/avatar_3d_tuxedo.jpg"], price: 5000, vipRequirement: 2, desc: "Ultra luxury gold-embroidered velvet tuxedo", glow: ["0xFFFFD700", "0xFFFF8F00"] },
  { key: "summer_beach", name: "Summer Sunset Breeze", file: "dressups/summer_beach.jpg", femaleFile: "dressups/avatar_3d_female.jpg", legacy: [], price: 1500, vipRequirement: 0, desc: "Trendy tropical summer resort outfit", glow: ["0xFFFF7043", "0xFFFFCA28"] },
  { key: "warrior_gold", name: "Golden Gladiator Armor", file: "dressups/warrior_gold.jpg", legacy: [], price: 8000, vipRequirement: 3, desc: "Divine armor with radiant golden trim", glow: ["0xFFFFD700", "0xFFFF8F00"] },
  { key: "angel_white", name: "Celestial Angel Wings", file: "dressups/angel_white.jpg", femaleFile: "dressups/avatar_3d_female.jpg", legacy: [], price: 10000, vipRequirement: 4, desc: "Ethereal white angel wings and celestial attire", glow: ["0xFF80D8FF", "0xFFE0F7FA"] },
];

const SKIN_DEFS = [
  { key: "skin_nature", name: "Nature", file: "skins/skin_nature.jpg", legacy: ["Images/skin_nature.jpg"] },
  { key: "skin_party", name: "Neon Party", file: "skins/skin_party.jpg", legacy: ["Images/skin_party.jpg"] },
  { key: "skin_beach", name: "Beach", file: "skins/skin_beach.jpg", legacy: ["Images/skin_beach.jpg"] },
  { key: "skin_jungle", name: "Jungle", file: "skins/skin_jungle.jpg", legacy: ["Images/skin_jungle.jpg"] },
  { key: "skin_dj", name: "DJ Club", file: "skins/skin_dj.jpg", legacy: ["Images/skin_dj.jpg"] },
  { key: "skin_space", name: "Galaxy Space", file: "skins/skin_space.jpg", legacy: ["Images/skin_space.jpg"] },
];

const VIP_PREVIEW_IMAGES = [
  "vip_frame_amethyst_3.jpg",
  "vip_frame_emerald_4.jpg",
  "vip_frame_diamond_5.jpg",
  "vip_frame_cyber_6.jpg",
  "vip_frame_solar_7.jpg",
  "vip_frame_ocean_8.jpg",
  "vip_frame_ice_9.jpg",
  "vip_frame_galaxy_10.jpg",
  "vip_frame_seraph_11.jpg",
  "vip_frame_emperor_12.jpg",
  "vip_frame_titan_13.jpg",
  "vip_frame_obsidian_14.jpg",
  "vip_frame_celestial_15.jpg",
  "vip_frame_god_16.jpg",
  "vip_bubble_crimson.jpg",
  "vip_bubble_cyber.jpg",
  "vip_bubble_diamond.jpg",
  "vip_bubble_purple.jpg",
  "vip_dress_banner.jpg",
  "vip_dress_bubble.jpg",
  "vip_dress_frame.jpg",
  "vip_entrance_cyber.jpg",
];

const PK_ASSET_DEFS = [
  { key: "pk_chest_wooden", cat: "pk_chest", name: "Copper Chest", file: "pk/pk_chest_wooden_3d.jpg", legacy: ["Images/pk_chest_wooden_3d.jpg", "assets/copper_chest_1787651389571.jpg"] },
  { key: "pk_chest_silver", cat: "pk_chest", name: "Silver Crystal Chest", file: "pk/pk_chest_silver_3d.jpg", legacy: ["Images/pk_chest_silver_3d.jpg", "assets/silver_chest_1787651413111.jpg"] },
  { key: "pk_chest_purple", cat: "pk_chest", name: "Mystic Purple Chest", file: "pk/pk_chest_purple_3d.jpg", legacy: ["Images/pk_chest_purple_3d.jpg", "assets/gold_chest_1787651424778.jpg"] },
  { key: "pk_chest_crown", cat: "pk_chest", name: "Supreme Crown Chest", file: "pk/pk_chest_crown_3d.jpg", legacy: ["Images/pk_chest_crown_3d.jpg", "assets/diamond_chest_1787651437253.jpg"] },
  { key: "pk_key_gold", cat: "pk_reward", name: "Golden Key", file: "pk/pk_key_gold_3d.jpg", legacy: ["Images/pk_key_gold_3d.jpg"] },
  { key: "pk_reward_banner", cat: "pk_reward", name: "Sunset Horizon Banner", file: "pk/pk_reward_banner_3d.jpg", legacy: ["Images/pk_reward_banner_3d.jpg", "assets/pk_border_reward_1787742117737.jpg"] },
  { key: "pk_reward_couple", cat: "pk_reward", name: "Romantic Couple Aura", file: "pk/pk_reward_couple_3d.jpg", legacy: ["Images/pk_reward_couple_3d.jpg", "assets/pk_ring_reward_1787742093802.jpg"] },
  { key: "pk_reward_diamonds", cat: "pk_reward", name: "Diamond Pack", file: "pk/pk_reward_diamonds_3d.jpg", legacy: ["Images/pk_reward_diamonds_3d.jpg"] },
  { key: "pk_reward_wand", cat: "pk_reward", name: "Starlight Chandelier", file: "pk/pk_reward_wand_3d.jpg", legacy: ["Images/pk_reward_wand_3d.jpg"] },
];

const ICON_3D_FILES = [
  "icon_bond_3d.jpg",
  "icon_chest_3d.jpg",
  "icon_family_3d.jpg",
  "icon_game_3d.jpg",
  "icon_gift_emerald_box.jpg",
  "icon_gift_golden_cup.jpg",
  "icon_gift_romance.jpg",
  "icon_gift_tomato.jpg",
  "icon_members_3d.jpg",
  "icon_pk_3d.jpg",
  "icon_profile_frame_gold.jpg",
  "icon_ranking_3d.jpg",
  "icon_recharge_3d.jpg",
  "icon_reward_diamonds.jpg",
  "icon_tasks_star_3d.jpg",
];

const ENTRANCE_DEFS = [
  { key: "anim_golden_phoenix", name: "Golden Phoenix Flight", subCat: "Mythic", file: "vip/vip_dress_banner.jpg", desc: "Blazing golden phoenix soaring through the room", price: 0, isFree: true, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "free", hint: "Free for all users" },
  { key: "anim_cyber_supercar", name: "Cyber Neon Supercar", subCat: "Luxury", file: "vip/vip_entrance_cyber.jpg", desc: "High-speed neon supercar driving into chat", price: 5000, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "coin", hint: "5,000 Coins" },
  { key: "anim_dragon_storm", name: "Thunder Dragon", subCat: "Elemental", file: "vip/vip_frame_titan_13.jpg", desc: "Lightning storm and thunderous dragon entrance", price: 15000, isFree: false, currency: "coin", minLevel: 3, vipRequirement: 0, unlockType: "coin_level", hint: "15,000 Coins • Lv. 3+" },
  { key: "anim_royal_carriage", name: "Diamond Royal Carriage", subCat: "Royal", file: "vip/vip_frame_diamond_5.jpg", desc: "Enchanted diamond royal horse carriage", price: 10000, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 1, unlockType: "vip", hint: "10,000 Coins or VIP 1" },
  { key: "anim_galaxy_spaceship", name: "Galactic Cruiser", subCat: "Cosmic", file: "vip/vip_frame_galaxy_10.jpg", desc: "Cosmic mothership warp-drive entry effect", price: 25000, isFree: false, currency: "coin", minLevel: 5, vipRequirement: 2, unlockType: "coin_level", hint: "25,000 Coins • Lv. 5+" },
  { key: "anim_lunar_fox_sleigh", name: "Lunar Fox Sleigh", subCat: "Mythic", file: "entrances/lunar_fox_sleigh.webp", desc: "Crystal silver-gold moon sleigh pulled by twin Arctic foxes across an aurora night sky", price: 5000, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "coin", hint: "5,000 Coins • Animated Scene" },
  { key: "anim_phoenix_sky_chariot", name: "Phoenix Sky Chariot", subCat: "Mythic", file: "entrances/phoenix_sky_chariot.webp", desc: "Imperial golden chariot pulled by twin blazing phoenixes across a starlit sky", price: 12000, isFree: false, currency: "coin", minLevel: 2, vipRequirement: 0, unlockType: "coin_level", hint: "12,000 Coins • Lv. 2+" },
  { key: "anim_cyber_neon_hoverbike", name: "Cyber Neon Superbike", subCat: "Futuristic", file: "entrances/cyber_neon_hoverbike.webp", desc: "Neon-magenta & electric-cyan cyberpunk hoverbike streaking through night sky spires", price: 8000, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 0, unlockType: "coin", hint: "8,000 Coins • Animated Scene" },
  { key: "anim_imperial_lotus_palace", name: "Imperial Lotus Palace", subCat: "Royal", file: "entrances/imperial_lotus_palace.webp", desc: "Floating golden-pink crystal lotus sky ship gliding past glowing sky lanterns", price: 20000, isFree: false, currency: "coin", minLevel: 1, vipRequirement: 1, unlockType: "vip", hint: "20,000 Coins or VIP 1" },
];

const UI_GRAPHIC_DEFS = [
  { key: "ui_nodata", name: "No Data Animation", file: "ui/NoDataImage3.gif", legacy: ["Images/IconsImage/NoDataImage3.gif"] },
  { key: "ui_diamond", name: "Diamond Icon", file: "ui/diamond.png", legacy: ["Images/diamond.png"] },
  { key: "ui_profile_placeholder", name: "Profile Placeholder", file: "ui/profile_placeholder.png", legacy: ["Images/profile_placeholder.png"] },
  { key: "ui_message_bg", name: "Chat Background", file: "ui/message_BG.png", legacy: ["Images/Message/message_BG.png"] },
  { key: "ui_home_banner", name: "Home Default Banner", file: "ui/banner.jpg", legacy: ["Images/Home/banner.jpg"] },
  { key: "ui_coin_bg", name: "My Coin BG", file: "ui/MyCoinBG.png", legacy: ["Images/MyCoinBG.png"] },
  { key: "ui_coin_bg2", name: "My Coin BG 2", file: "ui/MyCoinBG2.png", legacy: ["Images/MyCoinBG2.png"] },
  { key: "ui_withdraw_bg", name: "Withdraw Background", file: "ui/withdraw_backgroud.png", legacy: ["Images/withdraw_backgroud.png"] },
  { key: "ui_gender_boy_bw", name: "Boy Unselected", file: "ui/Boy_bw.png", legacy: ["Images/Gender/B&W/Boy.png"] },
  { key: "ui_gender_girl_bw", name: "Girl Unselected", file: "ui/Girl_bw.png", legacy: ["Images/Gender/B&W/Girl.png"] },
  { key: "ui_gender_boy_color", name: "Boy Selected", file: "ui/Boy_color.png", legacy: ["Images/Gender/Color/Boy.png"] },
  { key: "ui_gender_girl_color", name: "Girl Selected", file: "ui/Girl_color.png", legacy: ["Images/Gender/Color/Girl.png"] },
  { key: "ui_vip_star", name: "VIP Star", file: "ui/vip_star.png", legacy: ["Images/vip_star.png", "assets/images/vip_star.png", "assets/images/stars.png"] },
  { key: "ui_gift_emerald_legacy", name: "Emerald Box Legacy", file: "icons3d/icon_gift_emerald_box.jpg", legacy: ["Images/gift_emerald_box.jpg", "Images/gift/gift1.png", "Images/gift/gift2.png", "Images/gift/gift3.png", "Images/gift/gift4.png", "Images/IconsImage/gift.png", "Images/icon_gift_crown.png", "Images/intimacy_chest.png"] },
];

const LOTTIE_DEFS = [
  { key: "lottie_match_earth", name: "Match Earth Animation", file: "lottie/match_earth_anim.json", legacy: ["lottie/match_earth_anim.json"] },
  { key: "lottie_wave", name: "Live Wave Animation", file: "lottie/wave.json", legacy: ["lottie/wave.json"] },
  { key: "lottie_callwave", name: "Call Wave Animation", file: "lottie/callwave.json", legacy: ["lottie/callwave.json"] },
  { key: "lottie_dustbin", name: "Dustbin Animation", file: "lottie/dustbin_pink.json", legacy: ["lottie/dustbin_pink.json"] },
];

function buildDefaultSeedDocs() {
  const docs = [];

  VIP_FRAME_DEFS.forEach((f, idx) => {
    docs.push({
      key: f.key,
      legacyPaths: f.legacy,
      category: "frame",
      name: f.name,
      description: f.desc,
      filePath: `storage/app-assets/${f.file}`,
      meta: {
        subCategory: "VIP",
        primaryColor: f.c1,
        secondaryColor: f.c2,
        price: 0,
        isFree: false,
        currency: "coin",
        minLevel: 1,
        vipRequirement: f.level,
        unlockType: "vip",
        inBackpack: true,
        unlockHint: f.hint,
        vipLevel: f.level,
      },
      sortOrder: idx + 1,
      isActive: true,
    });
  });

  STORE_FRAME_DEFS.forEach((f, idx) => {
    const isStarterFree = f.key === "frame_silver";
    docs.push({
      key: f.key,
      legacyPaths: f.legacy,
      category: "frame",
      name: f.name,
      description: f.desc,
      filePath: f.file ? `storage/app-assets/${f.file}` : "",
      meta: {
        subCategory: f.subCat,
        primaryColor: f.c1,
        secondaryColor: f.c2,
        price: isStarterFree ? 0 : f.price,
        isFree: isStarterFree,
        currency: "coin",
        minLevel: 1,
        vipRequirement: 0,
        unlockType: isStarterFree ? "free" : "coin",
        inBackpack: true,
        unlockHint: isStarterFree ? "Free Starter Frame" : f.hint,
      },
      sortOrder: 100 + idx + 1,
      isActive: true,
    });
  });

  for (let lvl = 1; lvl <= 16; lvl++) {
    docs.push({
      key: `vip_badge_level_${lvl}`,
      legacyPaths: [`Images/vip_badge_${lvl}_3d.jpg`],
      category: "vip_badge",
      name: `VIP ${lvl}`,
      description: `VIP ${lvl} Badge`,
      filePath: `storage/app-assets/badges/vip_badge_${lvl}_3d.jpg`,
      meta: { level: lvl, thresholdPoints: lvl * 9000 },
      sortOrder: lvl,
      isActive: true,
    });
  }

  DRESSUP_DEFS.forEach((d, idx) => {
    docs.push({
      key: d.key,
      legacyPaths: d.legacy,
      category: "dressup",
      name: d.name,
      description: d.desc,
      filePath: `storage/app-assets/${d.file}`,
      meta: {
        price: d.price,
        currency: "coin",
        vipRequirement: d.vipRequirement,
        femaleFilePath: d.femaleFile ? `storage/app-assets/${d.femaleFile}` : "",
        glowColors: d.glow,
      },
      sortOrder: idx + 1,
      isActive: true,
    });
  });

  SKIN_DEFS.forEach((s, idx) => {
    docs.push({
      key: s.key,
      legacyPaths: s.legacy,
      category: "skin",
      name: s.name,
      description: `${s.name} room theme background`,
      filePath: `storage/app-assets/${s.file}`,
      meta: {},
      sortOrder: idx + 1,
      isActive: true,
    });
  });

  VIP_PREVIEW_IMAGES.forEach((fn, idx) => {
    docs.push({
      key: `vip_preview_${fn.replace(/\.[^.]+$/, "")}`,
      legacyPaths: [`Images/${fn}`],
      category: "vip_preview",
      name: fn.replace(/\.[^.]+$/, "").replace(/_/g, " "),
      description: "VIP perk & preview visual",
      filePath: `storage/app-assets/vip/${fn}`,
      meta: {},
      sortOrder: idx + 1,
      isActive: true,
    });
  });

  PK_ASSET_DEFS.forEach((p, idx) => {
    docs.push({
      key: p.key,
      legacyPaths: p.legacy,
      category: p.cat,
      name: p.name,
      description: p.name,
      filePath: `storage/app-assets/${p.file}`,
      meta: {},
      sortOrder: idx + 1,
      isActive: true,
    });
  });

  ICON_3D_FILES.forEach((fn, idx) => {
    docs.push({
      key: fn.replace(/\.[^.]+$/, ""),
      legacyPaths: [`Images/${fn}`],
      category: "icon3d",
      name: fn.replace(/\.[^.]+$/, "").replace(/_/g, " "),
      description: "3D UI icon",
      filePath: `storage/app-assets/icons3d/${fn}`,
      meta: {},
      sortOrder: idx + 1,
      isActive: true,
    });
  });

  ENTRANCE_DEFS.forEach((e, idx) => {
    docs.push({
      key: e.key,
      legacyPaths: [],
      category: "entrance",
      name: e.name,
      description: e.desc,
      filePath: `storage/app-assets/${e.file}`,
      meta: {
        subCategory: e.subCat,
        price: e.price || 0,
        isFree: e.isFree === true,
        currency: e.currency || "coin",
        minLevel: e.minLevel || 1,
        vipRequirement: e.vipRequirement || 0,
        unlockType: e.unlockType || "coin",
        inBackpack: true,
        unlockHint: e.hint || "",
      },
      sortOrder: idx + 1,
      isActive: true,
    });
  });

  for (const gender of ["female", "male"]) {
    for (let i = 1; i <= 10; i++) {
      docs.push({
        key: `quick_avatar_${gender}_${i}`,
        legacyPaths: [`Images/quick_login_image/${gender}/${i}.jpg`],
        category: "quick_avatar",
        name: `${gender.charAt(0).toUpperCase() + gender.slice(1)} Avatar ${i}`,
        description: `Quick login preset avatar (${gender})`,
        filePath: `storage/app-assets/avatars/${gender}/${i}.jpg`,
        meta: { gender, index: i },
        sortOrder: (gender === "female" ? 0 : 100) + i,
        isActive: true,
      });
    }
  }

  UI_GRAPHIC_DEFS.forEach((u, idx) => {
    docs.push({
      key: u.key,
      legacyPaths: u.legacy,
      category: "ui_graphic",
      name: u.name,
      description: u.name,
      filePath: `storage/app-assets/${u.file}`,
      meta: {},
      sortOrder: idx + 1,
      isActive: true,
    });
  });

  LOTTIE_DEFS.forEach((l, idx) => {
    docs.push({
      key: l.key,
      legacyPaths: l.legacy,
      category: "lottie",
      name: l.name,
      description: l.name,
      filePath: `storage/app-assets/${l.file}`,
      meta: {},
      sortOrder: idx + 1,
      isActive: true,
    });
  });

  const CHAT_BUBBLE_DEFS = [
    { key: "bubble_cyber", name: "Cyber Neon Bubble", price: 0, isFree: true, vipReq: 0, c1: "0xFF00E5FF", c2: "0xFF2979FF", border: "0xFF00E5FF", text: "0xFFFFFFFF", desc: "Free electric cyan & cobalt glowing chat bubble" },
    { key: "bubble_emerald", name: "Emerald Velvet Bubble", price: 1200, isFree: false, vipReq: 0, c1: "0xFF00897B", c2: "0xFF004D40", border: "0xFF1DE9B6", text: "0xFFFFFFFF", desc: "Rich emerald silk bubble with luminous mint border" },
    { key: "bubble_royal_gold", name: "Royal Gold Bubble", price: 2500, isFree: false, vipReq: 0, c1: "0xFF5D4037", c2: "0xFF2D1E12", border: "0xFFFFD54F", text: "0xFFFFF8E1", desc: "Ornate gold-rimmed royal palace chat bubble" },
    { key: "bubble_amethyst", name: "Amethyst Mist Bubble", price: 3200, isFree: false, vipReq: 0, c1: "0xFF6A1B9A", c2: "0xFF311B92", border: "0xFFE040FB", text: "0xFFFFFFFF", desc: "Mystic twilight violet chat bubble with violet glow" },
    { key: "bubble_crimson", name: "Crimson Velvet Bubble", price: 4000, isFree: false, vipReq: 0, c1: "0xFFB71C1C", c2: "0xFF4A0E1C", border: "0xFFFF5252", text: "0xFFFFFFFF", desc: "Bold ruby flame gradient bubble" },
    { key: "bubble_sunset", name: "Sunset Horizon Bubble", price: 4500, isFree: false, vipReq: 0, c1: "0xFFE65100", c2: "0xFFC2185B", border: "0xFFFFAB40", text: "0xFFFFFFFF", desc: "Warm sunset amber to magenta chat bubble" },
    { key: "bubble_diamond", name: "Crystal Diamond Bubble", price: 6000, isFree: false, vipReq: 1, c1: "0xFF006064", c2: "0xFF1A237E", border: "0xFF84FFFF", text: "0xFFFFFFFF", desc: "Prismatic crystal diamond gradient chat bubble" },
    { key: "bubble_galaxy", name: "Cosmic Nebula Bubble", price: 8500, isFree: false, vipReq: 2, c1: "0xFF311B92", c2: "0xFF0D0824", border: "0xFF7C4DFF", text: "0xFFFFFFFF", desc: "Deep-space nebula chat bubble with stardust rim" },
  ];

  CHAT_BUBBLE_DEFS.forEach((b, idx) => {
    docs.push({
      key: b.key,
      legacyPaths: [],
      category: "chat_bubble",
      name: b.name,
      description: b.desc,
      filePath: "",
      meta: {
        price: b.price,
        isFree: b.isFree,
        currency: "coin",
        minLevel: 1,
        vipRequirement: b.vipReq,
        primaryColor: b.c1,
        secondaryColor: b.c2,
        borderColor: b.border,
        textColor: b.text,
        unlockType: b.isFree ? "free" : b.vipReq > 0 ? "vip" : "coin",
        unlockHint: b.isFree ? "Free for all users" : `${b.price.toLocaleString()} Coins`,
      },
      sortOrder: idx + 1,
      isActive: true,
    });
  });

  return docs;
}

module.exports = {
  buildDefaultSeedDocs,
};
