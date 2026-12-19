const Music = require("./music.model");
const User = require("../user/user.model");
const fs = require("fs");
const config = require("../../config");
const { baseURL } = config;

exports.uploadMusic = async (req, res) => {
  try {
    if (!req.body.userId || !req.body.title) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }
    
    if (!req.files || !req.files.audioFile) {
        return res.status(200).json({ status: false, message: "Please upload an audio file" });
    }

    const userId = await User.findById(req.body.userId);
    if (!userId) {
      return res.status(200).json({ status: false, message: "User does not exists !" });
    }

    const music = new Music();
    music.userId = req.body.userId;
    music.title = req.body.title;
    music.duration = req.body.duration || 0;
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
        const userId = req.query.userId;
        const userMusicList = (userId && userId.toString() !== "null" && userId.toString() !== "undefined")
            ? await Music.find({ userId }).sort({ createdAt: -1 })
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
        if (!req.query.musicId) {
            return res.status(200).json({ status: false, message: "Invalid Details" });
        }
        
        const music = await Music.findById(req.query.musicId);
        if(!music) {
            return res.status(200).json({ status: false, message: "Music not found" });
        }
        
        if (music.audioFile) {
            const imagePath = music.audioFile.split("storage")[1];
            if (imagePath && fs.existsSync("storage" + imagePath)) {
                fs.unlinkSync("storage" + imagePath);
            }
        }
        await music.deleteOne();
        return res.status(200).json({ status: true, message: "Music deleted successfully" });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
    }
}
