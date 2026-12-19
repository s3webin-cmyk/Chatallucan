const axios = require("axios");

exports.searchYouTube = async (req, res) => {
  try {
    const query = req.query.q || req.query.query || req.query.search || "music";
    const url = `https://www.youtube.com/results?search_query=${encodeURIComponent(query)}`;
    
    const { data: html } = await axios.get(url, {
      headers: {
        "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
        "Accept-Language": "en-US,en;q=0.9",
      },
      timeout: 9000,
    });

    const initialDataMatch = html.match(/ytInitialData\s*=\s*({.+?});<\/script>/);
    if (!initialDataMatch) {
      return res.status(200).json({ status: true, message: "No initial data found", results: [] });
    }

    const initialData = JSON.parse(initialDataMatch[1]);
    const contents =
      initialData?.contents?.twoColumnSearchResultsRenderer?.primaryContents
        ?.sectionListRenderer?.contents;

    if (!contents || !Array.isArray(contents)) {
      return res.status(200).json({ status: true, message: "No contents found", results: [] });
    }

    const results = [];
    for (const section of contents) {
      const itemSection = section?.itemSectionRenderer?.contents;
      if (!itemSection || !Array.isArray(itemSection)) continue;

      for (const item of itemSection) {
        const videoRenderer = item?.videoRenderer;
        if (!videoRenderer || !videoRenderer.videoId) continue;

        const videoId = videoRenderer.videoId;
        const title = videoRenderer.title?.runs?.[0]?.text || "YouTube Video";
        const channelName =
          videoRenderer.ownerText?.runs?.[0]?.text ||
          videoRenderer.shortBylineText?.runs?.[0]?.text ||
          "Channel";
        const duration = videoRenderer.lengthText?.simpleText || "0:00";
        const viewCount = videoRenderer.viewCountText?.simpleText || "";
        const thumbnail =
          videoRenderer.thumbnail?.thumbnails?.slice(-1)[0]?.url ||
          `https://i.ytimg.com/vi/${videoId}/hqdefault.jpg`;

        results.push({
          videoId,
          title,
          channelTitle: channelName,
          duration,
          views: viewCount,
          thumbnail,
          videoUrl: `https://www.youtube.com/watch?v=${videoId}`,
          embedUrl: `https://www.youtube.com/embed/${videoId}?autoplay=1&controls=1&rel=0&playsinline=1`,
        });

        if (results.length >= 30) break;
      }
      if (results.length >= 30) break;
    }

    return res.status(200).json({
      status: true,
      message: "YouTube search successful",
      results,
    });
  } catch (error) {
    console.error("YouTube search API error:", error.message);
    return res.status(500).json({
      status: false,
      message: error.message || "Failed to search YouTube",
      results: [],
    });
  }
};
