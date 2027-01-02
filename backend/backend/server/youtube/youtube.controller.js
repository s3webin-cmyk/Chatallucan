const axios = require("axios");

const YOUTUBE_HEADERS = {
  "User-Agent":
    "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36",
  "Accept-Language": "en-US,en;q=0.9",
  Cookie: "CONSENT=YES+cb; SOCS=CAI",
};

function normalizeThumbnailUrl(url, videoId) {
  if (!url || typeof url !== "string") {
    return `https://i.ytimg.com/vi/${videoId}/hqdefault.jpg`;
  }
  return url.startsWith("//") ? `https:${url}` : url;
}

function extractVideosFromInitialData(initialData) {
  const contents =
    initialData?.contents?.twoColumnSearchResultsRenderer?.primaryContents
      ?.sectionListRenderer?.contents;

  if (!contents || !Array.isArray(contents)) {
    return [];
  }

  const results = [];
  const seenIds = new Set();

  for (const section of contents) {
    const itemSection = section?.itemSectionRenderer?.contents;
    if (!itemSection || !Array.isArray(itemSection)) continue;

    for (const item of itemSection) {
      const videoRenderer = item?.videoRenderer;
      if (!videoRenderer || !videoRenderer.videoId) continue;

      const videoId = String(videoRenderer.videoId).trim();
      if (!videoId || seenIds.has(videoId)) continue;
      seenIds.add(videoId);

      const titleRuns = videoRenderer.title?.runs;
      const title =
        (Array.isArray(titleRuns) && titleRuns.length > 0
          ? titleRuns.map((r) => r.text || "").join("")
          : videoRenderer.title?.simpleText) || "YouTube Video";

      const channelName =
        videoRenderer.ownerText?.runs?.[0]?.text ||
        videoRenderer.shortBylineText?.runs?.[0]?.text ||
        "Channel";

      const duration = videoRenderer.lengthText?.simpleText || "0:00";
      const viewCount =
        videoRenderer.viewCountText?.simpleText ||
        videoRenderer.shortViewCountText?.simpleText ||
        "";
      const rawThumb = videoRenderer.thumbnail?.thumbnails?.slice(-1)[0]?.url;
      const thumbnail = normalizeThumbnailUrl(rawThumb, videoId);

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

  return results;
}

async function fetchFromYouTubeHtml(query) {
  const url = `https://www.youtube.com/results?search_query=${encodeURIComponent(query)}`;
  const { data: html } = await axios.get(url, {
    headers: YOUTUBE_HEADERS,
    timeout: 9000,
  });

  if (typeof html !== "string") return [];
  const initialDataMatch =
    html.match(/ytInitialData\s*=\s*(\{[\s\S]*?\});\s*<\/script>/) ||
    html.match(/ytInitialData\s*=\s*(\{.+?\});<\/script>/);
  if (!initialDataMatch) return [];

  const initialData = JSON.parse(initialDataMatch[1]);
  return extractVideosFromInitialData(initialData);
}

async function fetchFromInnertube(query) {
  const { data } = await axios.post(
    "https://www.youtube.com/youtubei/v1/search",
    {
      context: {
        client: {
          clientName: "WEB",
          clientVersion: "2.20240726.00.00",
          hl: "en",
          gl: "US",
        },
      },
      query,
    },
    {
      headers: {
        ...YOUTUBE_HEADERS,
        "Content-Type": "application/json",
      },
      timeout: 9000,
    }
  );

  return extractVideosFromInitialData(data);
}

exports.searchYouTube = async (req, res) => {
  try {
    const rawQuery = req.query.q || req.query.query || req.query.search || "music";
    const query = String(rawQuery).trim() || "music";

    let results = [];
    let lastError = null;

    try {
      results = await fetchFromYouTubeHtml(query);
    } catch (err) {
      lastError = err;
    }

    if (results.length === 0) {
      try {
        results = await fetchFromInnertube(query);
      } catch (err) {
        lastError = err;
      }
    }

    if (results.length === 0 && lastError) {
      throw lastError;
    }

    return res.status(200).json({
      status: true,
      message: results.length > 0 ? "YouTube search successful" : "No videos found",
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
