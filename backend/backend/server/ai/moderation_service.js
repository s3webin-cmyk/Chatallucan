const axios = require("axios");
const FormData = require("form-data");
const fs = require("fs");

const SIGHTENGINE_USER = process.env.SIGHTENGINE_API_USER || "";
const SIGHTENGINE_SECRET = process.env.SIGHTENGINE_API_SECRET || "";

/**
 * Check a URL-based image or video for inappropriate content via Sightengine.
 * Returns: { status: bool, isFlagged: bool, score: float, reasons: [] }
 */
exports.moderateURL = async (mediaUrl, type = "image") => {
    try {
        if (!SIGHTENGINE_USER || !SIGHTENGINE_SECRET) {
            return { status: false, message: "Sightengine credentials not configured." };
        }

        let response;
        if (type === "video") {
            response = await axios.get("https://api.sightengine.com/1.0/video/check-sync.json", {
                params: {
                    stream_url: mediaUrl,
                    models: "nudity,gore,weapons",
                    api_user: SIGHTENGINE_USER,
                    api_secret: SIGHTENGINE_SECRET,
                },
            });
        } else {
            response = await axios.get("https://api.sightengine.com/1.0/check.json", {
                params: {
                    url: mediaUrl,
                    models: "nudity,gore,weapons",
                    api_user: SIGHTENGINE_USER,
                    api_secret: SIGHTENGINE_SECRET,
                },
            });
        }

        const data = response.data;
        const nudityScore = data?.nudity?.raw ?? 0;
        const goreScore = data?.gore?.prob ?? 0;
        const weaponScore = data?.weapon?.prob ?? 0;

        const THRESHOLD = 0.6;
        const isFlagged = nudityScore > THRESHOLD || goreScore > THRESHOLD || weaponScore > THRESHOLD;

        const reasons = [];
        if (nudityScore > THRESHOLD) reasons.push(`nudity (${(nudityScore * 100).toFixed(0)}%)`);
        if (goreScore > THRESHOLD) reasons.push(`gore (${(goreScore * 100).toFixed(0)}%)`);
        if (weaponScore > THRESHOLD) reasons.push(`weapons (${(weaponScore * 100).toFixed(0)}%)`);

        return {
            status: true,
            isFlagged,
            score: Math.max(nudityScore, goreScore, weaponScore),
            reasons,
        };
    } catch (error) {
        console.log("Moderation error:", error.message);
        return { status: false, message: error.message };
    }
};
