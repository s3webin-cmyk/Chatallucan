const path = require("path");
const ffmpeg = require("fluent-ffmpeg");

/**
 * AI Caption Service - uses AssemblyAI for speech-to-text transcription.
 * Optionally burns in a watermark using ffmpeg.
 */

// Transcribe a video/audio file using AssemblyAI Webhook
exports.transcribeVideo = async (fileUrl) => {
    try {
        const axios = require("axios");
        const ASSEMBLY_AI_KEY = process.env.ASSEMBLY_AI_KEY || "";

        if (!ASSEMBLY_AI_KEY) {
            return { status: false, message: "AssemblyAI key not configured." };
        }

        // Submit transcription job
        const submitResp = await axios.post(
            "https://api.assemblyai.com/v2/transcript",
            { audio_url: fileUrl },
            { headers: { authorization: ASSEMBLY_AI_KEY, "content-type": "application/json" } }
        );
        const transcriptId = submitResp.data.id;

        // Poll for completion (max 30 seconds)
        let transcript = null;
        for (let i = 0; i < 15; i++) {
            await new Promise((r) => setTimeout(r, 2000));
            const pollResp = await axios.get(`https://api.assemblyai.com/v2/transcript/${transcriptId}`, {
                headers: { authorization: ASSEMBLY_AI_KEY },
            });
            if (pollResp.data.status === "completed") {
                transcript = pollResp.data.text;
                break;
            } else if (pollResp.data.status === "error") {
                return { status: false, message: "Transcription failed." };
            }
        }

        return { status: true, caption: transcript || "" };
    } catch (error) {
        console.log("AI caption error:", error.message);
        return { status: false, message: error.message };
    }
};

/**
 * Add watermark overlay to a video using ffmpeg.
 * @param {string} inputPath - path to input video
 * @param {string} watermarkPath - path to watermark image (PNG with transparency)
 * @param {string} outputPath - path for output video
 */
exports.addWatermark = (inputPath, watermarkPath, outputPath) => {
    return new Promise((resolve, reject) => {
        ffmpeg(inputPath)
            .input(watermarkPath)
            .complexFilter([
                "[1:v]scale=120:-1[wm];[0:v][wm]overlay=W-w-20:H-h-20",
            ])
            .output(outputPath)
            .on("end", () => resolve({ status: true, outputPath }))
            .on("error", (err) => {
                console.log("Watermark error:", err.message);
                reject({ status: false, message: err.message });
            })
            .run();
    });
};
