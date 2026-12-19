import 'package:flutter/material.dart';

class VipLevel {
  final int level;
  final String title;
  final double reqExp; // 9000, 18000, ..., 144000
  final String badgeImage; // path to local asset or remote

  VipLevel(this.level, this.title, this.reqExp, this.badgeImage);
}

class VipPrivilege {
  final int id;
  final String name;
  final IconData icon;
  final int unlockLevel; // The VIP level required to unlock this privilege

  VipPrivilege(this.id, this.name, this.icon, this.unlockLevel);
}

class VipDressingItem {
  final String id;
  final String title;
  final String category; // "Entrance", "Couple Card", "Avatar Frame", "Chat Bubble"
  final String image;
  final bool hasPlay;
  final String description;

  VipDressingItem({
    required this.id,
    required this.title,
    required this.category,
    required this.image,
    this.hasPlay = true,
    required this.description,
  });
}

class VipConfig {
  static final List<VipLevel> levels = [
    VipLevel(1, "VIP 1", 9000, "Images/vip_badge_1_3d.jpg"),
    VipLevel(2, "VIP 2", 18000, "Images/vip_badge_2_3d.jpg"),
    VipLevel(3, "VIP 3", 27000, "Images/vip_badge_3_3d.jpg"),
    VipLevel(4, "VIP 4", 36000, "Images/vip_badge_4_3d.jpg"),
    VipLevel(5, "VIP 5", 45000, "Images/vip_badge_5_3d.jpg"),
    VipLevel(6, "VIP 6", 54000, "Images/vip_badge_6_3d.jpg"),
    VipLevel(7, "VIP 7", 63000, "Images/vip_badge_7_3d.jpg"),
    VipLevel(8, "VIP 8", 72000, "Images/vip_badge_8_3d.jpg"),
    VipLevel(9, "VIP 9", 81000, "Images/vip_badge_9_3d.jpg"),
    VipLevel(10, "VIP 10", 90000, "Images/vip_badge_10_3d.jpg"),
    VipLevel(11, "VIP 11", 99000, "Images/vip_badge_11_3d.jpg"),
    VipLevel(12, "VIP 12", 108000, "Images/vip_badge_12_3d.jpg"),
    VipLevel(13, "VIP 13", 117000, "Images/vip_badge_13_3d.jpg"),
    VipLevel(14, "VIP 14", 126000, "Images/vip_badge_14_3d.jpg"),
    VipLevel(15, "VIP 15", 135000, "Images/vip_badge_15_3d.jpg"),
    VipLevel(16, "VIP 16", 144000, "Images/vip_badge_16_3d.jpg"),
  ];

  static List<VipDressingItem> getDressingItemsForLevel(int level) {
    switch (level) {
      case 1:
        return [
          VipDressingItem(
            id: "vip_entrance_1",
            title: "Azure Portal",
            category: "Entrance",
            image: "Images/vip_dress_banner.jpg",
            hasPlay: true,
            description: "Glowing cyan celestial portal entrance animation.",
          ),
          VipDressingItem(
            id: "vip_couple_1",
            title: "Starlight Couple",
            category: "Couple Card",
            image: "Images/pk_reward_couple_3d.jpg",
            hasPlay: true,
            description: "Exclusive starry VIP couple showcase profile card.",
          ),
          VipDressingItem(
            id: "vip_badge_1",
            title: "Azure Wings Frame",
            category: "Avatar Frame",
            image: "Images/vip_dress_frame.jpg",
            hasPlay: true,
            description: "Luminous cyan winged shield VIP avatar frame.",
          ),
          VipDressingItem(
            id: "vip_bubble_1",
            title: "Royal Gold Bubble",
            category: "Chat Bubble",
            image: "Images/vip_dress_bubble.jpg",
            hasPlay: false,
            description: "Ornate gold-trimmed chat bubble for live rooms & DMs.",
          ),
        ];
      case 2:
        return [
          VipDressingItem(
            id: "vip_entrance_2",
            title: "Golden Phoenix Gate",
            category: "Entrance",
            image: "Images/pk_reward_banner_3d.jpg",
            hasPlay: true,
            description: "Flames of gold erupt upon entering any live room.",
          ),
          VipDressingItem(
            id: "vip_couple_2",
            title: "Golden Passion",
            category: "Couple Card",
            image: "Images/icon_gift_romance.jpg",
            hasPlay: true,
            description: "Radiant golden heart romance showcase card.",
          ),
          VipDressingItem(
            id: "vip_badge_2",
            title: "Solar Crown Frame",
            category: "Avatar Frame",
            image: "Images/icon_profile_frame_gold.jpg",
            hasPlay: true,
            description: "Gilded solar frame with floating crown jewels.",
          ),
          VipDressingItem(
            id: "vip_bubble_2",
            title: "Amber Glow Bubble",
            category: "Chat Bubble",
            image: "Images/vip_dress_bubble.jpg",
            hasPlay: false,
            description: "Warm amber gradient chat bubble with shimmer.",
          ),
        ];
      case 3:
        return [
          VipDressingItem(
            id: "vip_entrance_3",
            title: "Amethyst Warp",
            category: "Entrance",
            image: "Images/pk_reward_wand_3d.jpg",
            hasPlay: true,
            description: "Purple thunder storm warp effect for live room entry.",
          ),
          VipDressingItem(
            id: "vip_couple_3",
            title: "Destiny Lovers",
            category: "Couple Card",
            image: "Images/pk_reward_couple_3d.jpg",
            hasPlay: true,
            description: "Purple celestial couple card with animated sparkles.",
          ),
          VipDressingItem(
            id: "vip_badge_3",
            title: "Amethyst Crest Frame",
            category: "Avatar Frame",
            image: "Images/vip_frame_amethyst_3.jpg",
            hasPlay: true,
            description: "Purple gem-studded royal crest avatar frame.",
          ),
          VipDressingItem(
            id: "vip_bubble_3",
            title: "Royal Violet Bubble",
            category: "Chat Bubble",
            image: "Images/vip_bubble_purple.jpg",
            hasPlay: false,
            description: "Royal amethyst velvet & gold filigree chat bubble.",
          ),
        ];
      case 4:
        return [
          VipDressingItem(
            id: "vip_entrance_4",
            title: "Emerald Dragon Gate",
            category: "Entrance",
            image: "Images/pk_chest_crown_3d.jpg",
            hasPlay: true,
            description: "Emerald dragon spirals upon entering the live room.",
          ),
          VipDressingItem(
            id: "vip_couple_4",
            title: "Forest Romance",
            category: "Couple Card",
            image: "Images/icon_gift_emerald_box.jpg",
            hasPlay: true,
            description: "Emerald gemstone romance couple card.",
          ),
          VipDressingItem(
            id: "vip_badge_4",
            title: "Emerald Dragon Frame",
            category: "Avatar Frame",
            image: "Images/vip_frame_emerald_4.jpg",
            hasPlay: true,
            description: "Emerald dragon scale warrior avatar frame with horns.",
          ),
          VipDressingItem(
            id: "vip_bubble_4",
            title: "Jade Crystal Bubble",
            category: "Chat Bubble",
            image: "Images/vip_bubble_purple.jpg",
            hasPlay: false,
            description: "Luminous jade crystal message border.",
          ),
        ];
      case 5:
        return [
          VipDressingItem(
            id: "vip_entrance_5",
            title: "Diamond Monarch Halo",
            category: "Entrance",
            image: "Images/pk_reward_diamonds_3d.jpg",
            hasPlay: true,
            description: "Radiant diamond fireworks shower when joining stream.",
          ),
          VipDressingItem(
            id: "vip_couple_5",
            title: "Royal Diamond Lovers",
            category: "Couple Card",
            image: "Images/icon_gift_golden_cup.jpg",
            hasPlay: true,
            description: "Pure diamond engraved couple prestige card.",
          ),
          VipDressingItem(
            id: "vip_badge_5",
            title: "Imperial Diamond Frame",
            category: "Avatar Frame",
            image: "Images/vip_frame_diamond_5.jpg",
            hasPlay: true,
            description: "Imperial diamond crown avatar frame with platinum wings.",
          ),
          VipDressingItem(
            id: "vip_bubble_5",
            title: "Diamond Prism Bubble",
            category: "Chat Bubble",
            image: "Images/vip_bubble_diamond.jpg",
            hasPlay: false,
            description: "Sparkling crystalline diamond prism chat bubble.",
          ),
        ];
      case 6:
        return [
          VipDressingItem(
            id: "vip_entrance_6",
            title: "Cyber Neon Laser Gate",
            category: "Entrance",
            image: "Images/vip_entrance_cyber.jpg",
            hasPlay: true,
            description: "Pulsing neon laser wings announce your high-tech entrance.",
          ),
          VipDressingItem(
            id: "vip_couple_6",
            title: "Cyberpunk Duo Card",
            category: "Couple Card",
            image: "Images/pk_reward_couple_3d.jpg",
            hasPlay: true,
            description: "Futuristic glowing neon couple showcase card.",
          ),
          VipDressingItem(
            id: "vip_badge_6",
            title: "Cyber Valkyrie Frame",
            category: "Avatar Frame",
            image: "Images/vip_frame_cyber_6.jpg",
            hasPlay: true,
            description: "High-tech electric cyan and magenta cyber laser frame.",
          ),
          VipDressingItem(
            id: "vip_bubble_6",
            title: "Cyber Matrix Bubble",
            category: "Chat Bubble",
            image: "Images/vip_bubble_cyber.jpg",
            hasPlay: false,
            description: "Cyber holographic neon dialogue box bubble.",
          ),
        ];
      case 7:
        return [
          VipDressingItem(
            id: "vip_entrance_7",
            title: "Crimson Solar Phoenix Gate",
            category: "Entrance",
            image: "Images/vip_badge_7_3d.jpg",
            hasPlay: true,
            description: "Solar flare explosion and burning crimson phoenix.",
          ),
          VipDressingItem(
            id: "vip_couple_7",
            title: "Flame Heart Couple",
            category: "Couple Card",
            image: "Images/icon_gift_romance.jpg",
            hasPlay: true,
            description: "Crimson flame animated romance showcase card.",
          ),
          VipDressingItem(
            id: "vip_badge_7",
            title: "Solar Flare Crest Frame",
            category: "Avatar Frame",
            image: "Images/vip_frame_solar_7.jpg",
            hasPlay: true,
            description: "Burning solar flare golden phoenix avatar frame.",
          ),
          VipDressingItem(
            id: "vip_bubble_7",
            title: "Crimson Blaze Bubble",
            category: "Chat Bubble",
            image: "Images/vip_bubble_crimson.jpg",
            hasPlay: false,
            description: "Blazing crimson molten gold & ruby chat bubble.",
          ),
        ];
      case 8:
        return [
          VipDressingItem(
            id: "vip_entrance_8",
            title: "Ocean Poseidon Vortex",
            category: "Entrance",
            image: "Images/vip_badge_8_3d.jpg",
            hasPlay: true,
            description: "Deep oceanic tidal wave and glowing sapphire leviathan.",
          ),
          VipDressingItem(
            id: "vip_couple_8",
            title: "Oceanic Soulmates",
            category: "Couple Card",
            image: "Images/pk_reward_couple_3d.jpg",
            hasPlay: true,
            description: "Sapphire bioluminescent couple card.",
          ),
          VipDressingItem(
            id: "vip_badge_8",
            title: "Poseidon Leviathan Frame",
            category: "Avatar Frame",
            image: "Images/vip_frame_ocean_8.jpg",
            hasPlay: true,
            description: "Aquamarine trident and sapphire ocean vortex frame.",
          ),
          VipDressingItem(
            id: "vip_bubble_8",
            title: "Sapphire Neon Bubble",
            category: "Chat Bubble",
            image: "Images/vip_bubble_cyber.jpg",
            hasPlay: false,
            description: "Glistening ocean wave neon chat bubble.",
          ),
        ];
      case 9:
        return [
          VipDressingItem(
            id: "vip_entrance_9",
            title: "Frost Monarch Blizzard Gate",
            category: "Entrance",
            image: "Images/vip_badge_9_3d.jpg",
            hasPlay: true,
            description: "Glacial ice storm and crystalline ice dragon arrival.",
          ),
          VipDressingItem(
            id: "vip_couple_9",
            title: "Frozen Heart Lovers",
            category: "Couple Card",
            image: "Images/pk_reward_couple_3d.jpg",
            hasPlay: true,
            description: "Crystalline frozen heart winter romance card.",
          ),
          VipDressingItem(
            id: "vip_badge_9",
            title: "Ice Dragon Crest Frame",
            category: "Avatar Frame",
            image: "Images/vip_frame_ice_9.jpg",
            hasPlay: true,
            description: "Glacial ice crystal spikes and frost dragon wings frame.",
          ),
          VipDressingItem(
            id: "vip_bubble_9",
            title: "Frost Prism Bubble",
            category: "Chat Bubble",
            image: "Images/vip_bubble_diamond.jpg",
            hasPlay: false,
            description: "Frostbitten diamond ice glass message bubble.",
          ),
        ];
      case 10:
        return [
          VipDressingItem(
            id: "vip_entrance_10",
            title: "Astral Nova Galaxy Portal",
            category: "Entrance",
            image: "Images/vip_badge_10_3d.jpg",
            hasPlay: true,
            description: "Cosmic nebula super-nova portal with orbiting stars.",
          ),
          VipDressingItem(
            id: "vip_couple_10",
            title: "Stardust Constellation",
            category: "Couple Card",
            image: "Images/pk_reward_couple_3d.jpg",
            hasPlay: true,
            description: "Galaxy constellation animated couple card.",
          ),
          VipDressingItem(
            id: "vip_badge_10",
            title: "Astral Galaxy Frame",
            category: "Avatar Frame",
            image: "Images/vip_frame_galaxy_10.jpg",
            hasPlay: true,
            description: "Deep violet cosmic stardust & orbiting planets frame.",
          ),
          VipDressingItem(
            id: "vip_bubble_10",
            title: "Cosmic Nebula Bubble",
            category: "Chat Bubble",
            image: "Images/vip_bubble_purple.jpg",
            hasPlay: false,
            description: "Starlight particle animated violet cosmic chat bubble.",
          ),
        ];
      case 11:
        return [
          VipDressingItem(
            id: "vip_entrance_11",
            title: "Divine Seraph Ascension",
            category: "Entrance",
            image: "Images/vip_badge_11_3d.jpg",
            hasPlay: true,
            description: "Six golden seraph wings unfold with holy light.",
          ),
          VipDressingItem(
            id: "vip_couple_11",
            title: "Angelic Eternal Bond",
            category: "Couple Card",
            image: "Images/icon_gift_romance.jpg",
            hasPlay: true,
            description: "Golden seraph angel wings couple showcase card.",
          ),
          VipDressingItem(
            id: "vip_badge_11",
            title: "Seraph Archangel Frame",
            category: "Avatar Frame",
            image: "Images/vip_frame_seraph_11.jpg",
            hasPlay: true,
            description: "Six glowing golden archangel wings & holy halo frame.",
          ),
          VipDressingItem(
            id: "vip_bubble_11",
            title: "Holy Divine Glow Bubble",
            category: "Chat Bubble",
            image: "Images/vip_bubble_diamond.jpg",
            hasPlay: false,
            description: "Holy halo golden aura message bubble.",
          ),
        ];
      case 12:
        return [
          VipDressingItem(
            id: "vip_entrance_12",
            title: "Sovereign Galactic Gate",
            category: "Entrance",
            image: "Images/vip_badge_12_3d.jpg",
            hasPlay: true,
            description: "Galactic emperor royal crown and orbital fleet warp.",
          ),
          VipDressingItem(
            id: "vip_couple_12",
            title: "Imperial Universe Lovers",
            category: "Couple Card",
            image: "Images/pk_reward_couple_3d.jpg",
            hasPlay: true,
            description: "Galactic imperial royalty couple card.",
          ),
          VipDressingItem(
            id: "vip_badge_12",
            title: "Sovereign Emperor Frame",
            category: "Avatar Frame",
            image: "Images/vip_frame_emperor_12.jpg",
            hasPlay: true,
            description: "Royal midnight blue velvet & imperial gold crown frame.",
          ),
          VipDressingItem(
            id: "vip_bubble_12",
            title: "Royal Galaxy Bubble",
            category: "Chat Bubble",
            image: "Images/vip_bubble_purple.jpg",
            hasPlay: false,
            description: "Royal purple and gold galaxy chat bubble.",
          ),
        ];
      case 13:
        return [
          VipDressingItem(
            id: "vip_entrance_13",
            title: "Titan Olympus Thunder Gate",
            category: "Entrance",
            image: "Images/vip_badge_13_3d.jpg",
            hasPlay: true,
            description: "Zeus lightning strikes and Greek Olympus laurel crest.",
          ),
          VipDressingItem(
            id: "vip_couple_13",
            title: "Olympus Godly Bond",
            category: "Couple Card",
            image: "Images/icon_gift_golden_cup.jpg",
            hasPlay: true,
            description: "Greek mythology divine thunder couple card.",
          ),
          VipDressingItem(
            id: "vip_badge_13",
            title: "Titan Thunder Crest Frame",
            category: "Avatar Frame",
            image: "Images/vip_frame_titan_13.jpg",
            hasPlay: true,
            description: "Olympian Zeus lightning bolts and gold laurel frame.",
          ),
          VipDressingItem(
            id: "vip_bubble_13",
            title: "Plasma Spark Bubble",
            category: "Chat Bubble",
            image: "Images/vip_bubble_crimson.jpg",
            hasPlay: false,
            description: "Plasma electric spark animated chat bubble.",
          ),
        ];
      case 14:
        return [
          VipDressingItem(
            id: "vip_entrance_14",
            title: "Obsidian Supreme Dragon Gate",
            category: "Entrance",
            image: "Images/vip_badge_14_3d.jpg",
            hasPlay: true,
            description: "Black gold obsidian dragon roars with dark energy.",
          ),
          VipDressingItem(
            id: "vip_couple_14",
            title: "Obsidian Eternal Lovers",
            category: "Couple Card",
            image: "Images/pk_reward_couple_3d.jpg",
            hasPlay: true,
            description: "Black diamond and gold gothic royalty card.",
          ),
          VipDressingItem(
            id: "vip_badge_14",
            title: "Obsidian Dragon Crest Frame",
            category: "Avatar Frame",
            image: "Images/vip_frame_obsidian_14.jpg",
            hasPlay: true,
            description: "Black diamond dragon scales and glowing ruby eye frame.",
          ),
          VipDressingItem(
            id: "vip_bubble_14",
            title: "Shadow Blaze Bubble",
            category: "Chat Bubble",
            image: "Images/vip_bubble_crimson.jpg",
            hasPlay: false,
            description: "Black gold luxury fiery dragon chat bubble.",
          ),
        ];
      case 15:
        return [
          VipDressingItem(
            id: "vip_entrance_15",
            title: "Celestial Universe Sovereign Gate",
            category: "Entrance",
            image: "Images/vip_badge_15_3d.jpg",
            hasPlay: true,
            description: "Multiverse planetary alignment and holographic nebula.",
          ),
          VipDressingItem(
            id: "vip_couple_15",
            title: "Infinite Nebula Lovers",
            category: "Couple Card",
            image: "Images/pk_reward_couple_3d.jpg",
            hasPlay: true,
            description: "Interstellar multi-dimensional love card.",
          ),
          VipDressingItem(
            id: "vip_badge_15",
            title: "Celestial Universe Halo Frame",
            category: "Avatar Frame",
            image: "Images/vip_frame_celestial_15.jpg",
            hasPlay: true,
            description: "Prismatic rainbow holographic angel wings & multiverse frame.",
          ),
          VipDressingItem(
            id: "vip_bubble_15",
            title: "Multi-Verse Shimmer Bubble",
            category: "Chat Bubble",
            image: "Images/vip_bubble_diamond.jpg",
            hasPlay: false,
            description: "Holographic prismatic rainbow diamond chat bubble.",
          ),
        ];
      case 16:
      default:
        return [
          VipDressingItem(
            id: "vip_entrance_16",
            title: "Supreme Sovereign Grand Gate",
            category: "Entrance",
            image: "Images/vip_badge_16_3d.jpg",
            hasPlay: true,
            description: "The Supreme Deity entrance with solar rings and diamond rain.",
          ),
          VipDressingItem(
            id: "vip_couple_16",
            title: "Supreme Sovereign Eternal Couple",
            category: "Couple Card",
            image: "Images/pk_reward_couple_3d.jpg",
            hasPlay: true,
            description: "Supreme diamond-encrusted divine couple card.",
          ),
          VipDressingItem(
            id: "vip_badge_16",
            title: "Supreme Sovereign Frame",
            category: "Avatar Frame",
            image: "Images/vip_frame_god_16.jpg",
            hasPlay: true,
            description: "The pinnacle Supreme Sovereign diamond avatar frame.",
          ),
          VipDressingItem(
            id: "vip_bubble_16",
            title: "Supreme Diamond Radiance Bubble",
            category: "Chat Bubble",
            image: "Images/vip_bubble_diamond.jpg",
            hasPlay: false,
            description: "Pure diamond radiance chat bubble.",
          ),
        ];
    }
  }

  static final List<VipPrivilege> privileges = [
    VipPrivilege(1, "VIP Badge", Icons.diamond, 1),
    VipPrivilege(2, "VIP avatar frame", Icons.account_circle, 1),
    VipPrivilege(3, "Exclusive VIP gifts", Icons.card_giftcard, 1),
    VipPrivilege(4, "VIP Profile Show", Icons.person_pin, 1),
    VipPrivilege(5, "VIP chat frame", Icons.chat_bubble_outline, 1),
    VipPrivilege(6, "Unlimited DMs", Icons.message, 1),
    VipPrivilege(7, "All Visitors", Icons.people, 1),
    VipPrivilege(8, "Read Receipts", Icons.done_all, 1),
    VipPrivilege(9, "Customize avatar", Icons.face, 2),
    VipPrivilege(10, "Hide Level", Icons.visibility_off, 2),
    VipPrivilege(11, "Exclusive Emoji", Icons.emoji_emotions, 2),
    VipPrivilege(12, "Entry Effect", Icons.animation, 3),
    VipPrivilege(13, "Gold Name", Icons.text_format, 3),
    VipPrivilege(14, "Free Rename", Icons.edit, 3),
    VipPrivilege(15, "Room Pin", Icons.push_pin, 4),
    VipPrivilege(16, "Priority Queue", Icons.queue, 4),
    VipPrivilege(17, "Voice Changer", Icons.record_voice_over, 4),
    VipPrivilege(18, "Special Mic", Icons.mic, 5),
    VipPrivilege(19, "Extra Fans", Icons.favorite, 5),
    VipPrivilege(20, "Kick Users", Icons.remove_circle_outline, 5),
    VipPrivilege(21, "Room Broadcaster", Icons.broadcast_on_personal, 6),
    VipPrivilege(22, "Global Msg", Icons.public, 6),
    VipPrivilege(23, "Exclusive Games", Icons.games, 6),
    VipPrivilege(24, "Profile Music", Icons.music_note, 7),
    VipPrivilege(25, "Custom Banner", Icons.view_day, 7),
    VipPrivilege(26, "Stealth Mode", Icons.security, 7),
    VipPrivilege(27, "Prevent Kick", Icons.shield, 8),
    VipPrivilege(28, "No Ads", Icons.not_interested, 8),
    VipPrivilege(29, "Special Gifts", Icons.featured_play_list, 8),
    VipPrivilege(30, "Mute Users", Icons.volume_off, 9),
    VipPrivilege(31, "Double XP", Icons.keyboard_double_arrow_up, 9),
    VipPrivilege(32, "Extra Coins", Icons.monetization_on, 9),
    VipPrivilege(33, "Custom ID", Icons.badge, 10),
    VipPrivilege(34, "Animated Avatar", Icons.gif, 10),
    VipPrivilege(35, "Exclusive Status", Icons.star, 10),
    VipPrivilege(36, "Super Boost", Icons.rocket_launch, 11),
    VipPrivilege(37, "Priority Support", Icons.support_agent, 11),
    VipPrivilege(38, "Event Pass", Icons.local_activity, 11),
    VipPrivilege(39, "Golden Mic", Icons.mic_external_on, 12),
    VipPrivilege(40, "Secret Room", Icons.lock, 12),
    VipPrivilege(41, "Exclusive Filter", Icons.filter_vintage, 12),
    VipPrivilege(42, "Crown Badge", Icons.military_tech, 13),
    VipPrivilege(43, "VIP Manager", Icons.manage_accounts, 13),
    VipPrivilege(44, "Bonus Check-in", Icons.event_available, 13),
    VipPrivilege(45, "Max Following", Icons.group_add, 14),
    VipPrivilege(46, "Max Blocklist", Icons.block, 14),
    VipPrivilege(47, "Premium Theme", Icons.color_lens, 15),
    VipPrivilege(48, "SVIP Transfer", Icons.swap_horiz, 15),
    VipPrivilege(49, "God Mode", Icons.lightbulb, 16),
  ];
}
