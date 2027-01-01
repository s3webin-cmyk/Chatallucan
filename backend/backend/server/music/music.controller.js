const Music = require("./music.model");
const User = require("../user/user.model");
const fs = require("fs");
const path = require("path");
const mongoose = require("mongoose");
const config = require("../../config");
const { baseURL } = config;

exports.uploadMusic = async (req, res) => {
  try {
    const rawUserId = req.user ? String(req.user._id) : req.body.userId;
    if (!rawUserId || !req.body.title) {
      return res.status(400).json({ status: false, message: "Invalid Details" });
    }
    if (!mongoose.Types.ObjectId.isValid(rawUserId)) {
      return res.status(400).json({ status: false, message: "Invalid userId" });
    }
    if (req.user && req.body.userId && String(req.body.userId) !== String(req.user._id)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot upload music for another user" });
    }

    if (!req.files || !req.files.audioFile) {
      return res.status(400).json({ status: false, message: "Please upload an audio file" });
    }

    const user = await User.findById(rawUserId);
    if (!user) {
      return res.status(404).json({ status: false, message: "User does not exists !" });
    }

    const music = new Music();
    music.userId = user._id;
    music.title = String(req.body.title).trim();
    music.duration = Number(req.body.duration) || 0;
    music.audioFile = baseURL + req.files.audioFile[0].path;

    await music.save();

    return res.status(200).json({ status: true, message: "Music uploaded successfully", music });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

const defaultTracks = [
  {
    _id: "default_track_1",
    title: "Chill Vibes (Lofi Lounge)",
    artist: "Chat All U Can Originals",
    audioFile: (baseURL.endsWith("/") ? baseURL : baseURL + "/") + "storage/music/chill_vibes.mp3",
    duration: 180,
    isDefault: true
  },
  {
    _id: "default_track_2",
    title: "Upbeat Pop Energy",
    artist: "Chat All U Can Originals",
    audioFile: (baseURL.endsWith("/") ? baseURL : baseURL + "/") + "storage/music/upbeat_pop.mp3",
    duration: 195,
    isDefault: true
  },
  {
    _id: "default_track_3",
    title: "Midnight Lo-Fi Beats",
    artist: "Chat All U Can Originals",
    audioFile: (baseURL.endsWith("/") ? baseURL : baseURL + "/") + "storage/music/lofi_beats.mp3",
    duration: 170,
    isDefault: true
  },
  {
    _id: "default_track_4",
    title: "Electronic Dance Pulse",
    artist: "Chat All U Can Originals",
    audioFile: (baseURL.endsWith("/") ? baseURL : baseURL + "/") + "storage/music/electronic_dance.mp3",
    duration: 210,
    isDefault: true
  },
  {
    _id: "default_track_5",
    title: "Acoustic Sunrise Melody",
    artist: "Chat All U Can Originals",
    audioFile: (baseURL.endsWith("/") ? baseURL : baseURL + "/") + "storage/music/acoustic_melody.mp3",
    duration: 160,
    isDefault: true
  }
];

exports.getMyMusic = async (req, res) => {
    try {
        const rawUserId = req.user ? String(req.user._id) : req.query.userId;
        const hasValidUserId =
            rawUserId &&
            rawUserId.toString() !== "null" &&
            rawUserId.toString() !== "undefined";
        if (hasValidUserId && !mongoose.Types.ObjectId.isValid(rawUserId)) {
            return res.status(400).json({ status: false, message: "Invalid userId" });
        }
        const userMusicList = hasValidUserId
            ? await Music.find({ userId: rawUserId }).sort({ createdAt: -1 })
            : [];
        const dbDefaultMusic = await Music.find({ isDefault: true }).sort({ createdAt: -1 });

        const combined = [...defaultTracks];
        for (const m of dbDefaultMusic) {
            if (!combined.some(c => c.audioFile === m.audioFile)) {
                combined.push(m);
            }
        }
        for (const u of userMusicList) {
            combined.unshift(u); // User uploads on top
        }

        return res.status(200).json({ status: true, message: "Success", musicList: combined });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
    }
};

exports.deleteMusic = async (req, res) => {
    try {
        if (!req.user && !req.admin) {
            return res.status(401).json({ status: false, message: "Authentication required" });
        }
        if (!req.query.musicId || !mongoose.Types.ObjectId.isValid(req.query.musicId)) {
            return res.status(400).json({ status: false, message: "Valid musicId is required" });
        }

        const music = await Music.findById(req.query.musicId);
        if (!music) {
            return res.status(404).json({ status: false, message: "Music not found" });
        }

        const isAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)));
        const isOwner = Boolean(req.user && music.userId && String(music.userId) === String(req.user._id));
        if (!isAdmin && !isOwner) {
            return res.status(403).json({ status: false, message: "Forbidden: cannot delete another user's music" });
        }

        if (music.audioFile && typeof music.audioFile === "string") {
            const storageRoot = path.resolve(__dirname, "../../storage");
            const marker = music.audioFile.includes("storage/")
                ? "storage/"
                : (music.audioFile.includes("storage\\") ? "storage\\" : null);
            if (marker) {
                const rel = music.audioFile.split(marker).slice(1).join(marker).replace(/^[/\\]+/, "");
                const resolved = path.resolve(storageRoot, rel);
                if (resolved.startsWith(storageRoot + path.sep) && fs.existsSync(resolved)) {
                    fs.unlinkSync(resolved);
                }
            }
        }
        await music.deleteOne();
        return res.status(200).json({ status: true, message: "Music deleted successfully" });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
    }
};
