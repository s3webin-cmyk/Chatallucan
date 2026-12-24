import React, { useEffect, useRef, useState } from "react";
import lottie from "lottie-web";
import "./AssetAnimationPreview.css";

export function parseFlutterHexColor(val, fallback = "#FFD700") {
  if (!val) return fallback;
  const s = String(val).trim();
  if (s.startsWith("#")) return s;
  if (/^0x[0-9a-fA-F]{8}$/i.test(s)) {
    return "#" + s.slice(4);
  }
  if (/^0x[0-9a-fA-F]{6}$/i.test(s)) {
    return "#" + s.slice(2);
  }
  return fallback;
}

export function getFxConfig(style = "pulse_aura") {
  switch (style) {
    case "confetti_burst":
      return {
        label: "Confetti Burst",
        glow: "radial-gradient(circle, rgba(0,229,255,0.45), rgba(255,64,129,0.22), transparent 72%)",
        particles: ["🎉", "🎊", "✨", "💎"],
      };
    case "fireworks":
      return {
        label: "Fireworks",
        glow: "radial-gradient(circle, rgba(255,152,0,0.5), rgba(124,77,255,0.25), transparent 72%)",
        particles: ["🎆", "🎇", "✨", "🌟"],
      };
    case "heart_shower":
      return {
        label: "Heart Shower",
        glow: "radial-gradient(circle, rgba(255,64,129,0.52), rgba(244,67,54,0.22), transparent 72%)",
        particles: ["💖", "💕", "💘", "🌹"],
      };
    case "rocket_launch":
      return {
        label: "Rocket Launch",
        glow: "radial-gradient(circle, rgba(255,193,7,0.52), rgba(41,121,255,0.25), transparent 72%)",
        particles: ["🚀", "🔥", "⭐", "✨"],
      };
    case "golden_glow":
      return {
        label: "Golden Glow",
        glow: "radial-gradient(circle, rgba(255,215,0,0.58), rgba(255,160,0,0.25), transparent 72%)",
        particles: ["👑", "✨", "💎", "🏆"],
      };
    default:
      return {
        label: "Pulse Aura",
        glow: "radial-gradient(circle, rgba(179,136,255,0.45), rgba(255,215,0,0.2), transparent 72%)",
        particles: ["✨", "💫", "🌟", "🎁"],
      };
  }
}

export const LottiePlayer = ({
  url,
  animationData,
  width = 56,
  height = 56,
  loop = true,
  fallbackText = "Lottie",
}) => {
  const containerRef = useRef(null);
  const [failed, setFailed] = useState(false);

  useEffect(() => {
    const el = containerRef.current;
    if (!el || (!url && !animationData)) return;

    let anim = null;
    let cancelled = false;
    setFailed(false);
    el.innerHTML = "";

    const mountAnim = (jsonObj) => {
      if (cancelled || !el) return;
      try {
        anim = lottie.loadAnimation({
          container: el,
          renderer: "svg",
          loop,
          autoplay: true,
          animationData: jsonObj,
        });
      } catch (err) {
        console.error("Lottie load error:", err);
        setFailed(true);
      }
    };

    if (animationData) {
      mountAnim(animationData);
    } else if (url) {
      fetch(url)
        .then((r) => {
          if (!r.ok) throw new Error(`HTTP ${r.status}`);
          return r.json();
        })
        .then((json) => mountAnim(json))
        .catch(() => {
          if (!cancelled) setFailed(true);
        });
    }

    return () => {
      cancelled = true;
      if (anim) {
        try {
          anim.destroy();
        } catch (_) {}
      }
    };
  }, [url, animationData, loop]);

  if (failed) {
    return (
      <span className="badge badge-info" title={url}>
        {fallbackText}
      </span>
    );
  }

  return (
    <div
      ref={containerRef}
      style={{
        width,
        height,
        display: "inline-flex",
        alignItems: "center",
        justifyContent: "center",
        overflow: "hidden",
      }}
    />
  );
};

export const AnimatedFrameThumbnail = ({
  url = "",
  primaryColor = "0xFFFFD700",
  secondaryColor = "0xFFFFA000",
  name = "Frame",
  size = 56,
  onClick,
}) => {
  const c1 = parseFlutterHexColor(primaryColor, "#FFD700");
  const c2 = parseFlutterHexColor(secondaryColor, "#FF8F00");
  const isAnimatedMedia = /\.(webp|gif)(\?|$)/i.test(String(url || ""));

  if (url) {
    return (
      <div
        onClick={onClick}
        title="Click to preview animated frame"
        style={{
          width: size,
          height: size,
          display: "inline-flex",
          alignItems: "center",
          justifyContent: "center",
          position: "relative",
          cursor: onClick ? "pointer" : "default",
        }}
      >
        <div
          className={isAnimatedMedia ? "" : "admin-fx-anim-golden_glow"}
          style={{ width: size, height: size, display: "flex", alignItems: "center", justifyContent: "center" }}
        >
          <img
            src={url}
            alt={name}
            width={size}
            height={size}
            style={{ objectFit: "contain", borderRadius: 8 }}
          />
        </div>
      </div>
    );
  }

  return (
    <div
      onClick={onClick}
      title={`${name} (Animated Gradient Frame) — Click to preview`}
      className="admin-paint-frame-ring"
      style={{
        width: size,
        height: size,
        cursor: onClick ? "pointer" : "default",
      }}
    >
      <div
        className="admin-paint-frame-ring-spinner"
        style={{
          background: `conic-gradient(${c1}, ${c2}, #ffffff, ${c1})`,
          boxShadow: `0 0 12px ${c1}88`,
        }}
      />
      <div className="admin-paint-frame-inner">
        <i className="fa-solid fa-crown" style={{ fontSize: Math.max(14, size * 0.3), color: c1 }} />
      </div>
    </div>
  );
};

export const GiftFxStage = ({
  imageUrl = "",
  animationUrl = "",
  animationType = "none",
  animationStyle = "pulse_aura",
  animationData = null,
  name = "Gift",
  size = 60,
  isStage = false,
  onClick,
}) => {
  const fx = getFxConfig(animationStyle);
  const resolvedAnim = (animationUrl || "").trim();
  const isLottie =
    Boolean(animationData) ||
    animationType === "lottie" ||
    /\.json(\?|$)/i.test(resolvedAnim);
  const isVid =
    animationType === "video" ||
    /\.(mp4|webm|mov)(\?|$)/i.test(resolvedAnim);

  const artSize = isStage ? 165 : Math.round(size * 0.72);
  const pFont = isStage ? 20 : 10;

  return (
    <div
      onClick={onClick}
      title={onClick ? "Click to play full animation preview" : name}
      className="admin-fx-box"
      style={{
        width: size,
        height: size,
        background: isStage
          ? `linear-gradient(145deg, #1b1035, #0e081f)`
          : "linear-gradient(145deg, rgba(35,20,70,0.92), rgba(18,12,38,0.95))",
        border: isStage ? "1.5px solid rgba(255,215,0,0.35)" : "1px solid rgba(179,136,255,0.28)",
        borderRadius: isStage ? 20 : 12,
      }}
    >
      <div
        style={{
          position: "absolute",
          inset: 0,
          background: fx.glow,
          pointerEvents: "none",
        }}
      />

      <div className="admin-fx-orbit-ring">
        <span className="admin-fx-particle" style={{ top: 2, left: "50%", transform: "translateX(-50%)", fontSize: pFont }}>
          {fx.particles[0]}
        </span>
        <span className="admin-fx-particle" style={{ right: 2, top: "50%", transform: "translateY(-50%)", fontSize: pFont }}>
          {fx.particles[1]}
        </span>
        <span className="admin-fx-particle" style={{ bottom: 2, left: "50%", transform: "translateX(-50%)", fontSize: pFont }}>
          {fx.particles[2]}
        </span>
        <span className="admin-fx-particle" style={{ left: 2, top: "50%", transform: "translateY(-50%)", fontSize: pFont }}>
          {fx.particles[3]}
        </span>
      </div>

      <div
        className={/\.(webp|gif)(\?|$)/i.test(resolvedAnim || imageUrl || "") ? "" : `admin-fx-anim-${animationStyle || "pulse_aura"}`}
        style={{
          position: "relative",
          zIndex: 1,
          width: artSize,
          height: artSize,
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
        }}
      >
        {isLottie ? (
          <LottiePlayer
            url={!animationData ? resolvedAnim : ""}
            animationData={animationData}
            width={artSize}
            height={artSize}
          />
        ) : isVid && resolvedAnim ? (
          <video
            src={resolvedAnim}
            width={artSize}
            height={artSize}
            autoPlay
            muted
            loop
            playsInline
            style={{ objectFit: "contain", borderRadius: 10 }}
          />
        ) : resolvedAnim || imageUrl ? (
          <img
            src={resolvedAnim || imageUrl}
            alt={name}
            width={artSize}
            height={artSize}
            style={{ objectFit: "contain", borderRadius: 8 }}
          />
        ) : (
          <i className="fa-solid fa-gift" style={{ fontSize: artSize * 0.5, color: "#FFD700" }} />
        )}
      </div>
    </div>
  );
};

export const AssetPreviewModal = ({ preview, onClose }) => {
  const [replayKey, setReplayKey] = useState(0);
  if (!preview) return null;

  const {
    title = "Asset Animation Preview",
    subtitle = "",
    category = "",
    imageUrl = "",
    animationUrl = "",
    animationType = "none",
    animationStyle = "pulse_aura",
    animationData = null,
    primaryColor = "0xFFFFD700",
    secondaryColor = "0xFFFFA000",
    emojiChar = "",
    metaPills = [],
  } = preview;

  const isFrame = category === "frame";
  const isGift = category === "gift" || Boolean(animationStyle && category !== "frame" && category !== "emoji");
  const isEmoji = category === "emoji";
  const resolvedAnim = (animationUrl || "").trim();
  const resolvedImg = (imageUrl || "").trim();
  const effectiveUrl = resolvedAnim || resolvedImg;
  const isLottie =
    Boolean(animationData) ||
    animationType === "lottie" ||
    /\.json(\?|$)/i.test(effectiveUrl);
  const isVid =
    animationType === "video" ||
    /\.(mp4|webm|mov)(\?|$)/i.test(effectiveUrl);

  return (
    <div className="dialog" style={{ zIndex: 1060 }} onClick={onClose}>
      <div className="w-100" onClick={(e) => e.stopPropagation()}>
        <div className="row justify-content-center">
          <div className="col-xl-5 col-md-8 col-11">
            <div className="mainDiaogBox">
              <div className="d-flex justify-content-between align-items-center formHead">
                <div>
                  <h2 className="text-theme m0">{title}</h2>
                  {subtitle && <small className="text-muted">{subtitle}</small>}
                </div>
                <div className="closeBtn boxCenter" onClick={onClose}>
                  <i className="fa-solid fa-xmark-lg"></i>
                </div>
              </div>

              <div className="formBody text-center">
                <div
                  key={replayKey}
                  style={{
                    background: "radial-gradient(circle at center, #291852 0%, #120c24 75%)",
                    borderRadius: 20,
                    padding: "22px 16px",
                    border: "1px solid rgba(255,215,0,0.28)",
                    position: "relative",
                    overflow: "hidden",
                    minHeight: 290,
                    display: "flex",
                    flexDirection: "column",
                    alignItems: "center",
                    justifyContent: "center",
                  }}
                >
                  {isGift ? (
                    <>
                      <div
                        style={{
                          background: "linear-gradient(90deg, #6A1B9A, #4A148C)",
                          border: "1.5px solid #FFD700",
                          borderRadius: 24,
                          padding: "6px 16px",
                          color: "#fff",
                          fontSize: 12,
                          fontWeight: 600,
                          marginBottom: 14,
                          boxShadow: "0 4px 14px rgba(255,215,0,0.25)",
                        }}
                      >
                        <span style={{ color: "#FFD700" }}>Host</span> sent <strong>{title} x1</strong> {getFxConfig(animationStyle).particles[0]}
                      </div>
                      <GiftFxStage
                        imageUrl={resolvedImg}
                        animationUrl={resolvedAnim}
                        animationType={animationType}
                        animationStyle={animationStyle}
                        animationData={animationData}
                        name={title}
                        size={210}
                        isStage={true}
                      />
                    </>
                  ) : isFrame ? (
                    <>
                      <div style={{ color: "#FFD700", fontSize: 11, fontWeight: 700, letterSpacing: 1.2, marginBottom: 14 }}>
                        LIVE ROOM AVATAR FRAME PREVIEW
                      </div>
                      <div style={{ position: "relative", width: 210, height: 210, display: "flex", alignItems: "center", justifyContent: "center" }}>
                        <div
                          style={{
                            position: "absolute",
                            width: 108,
                            height: 108,
                            borderRadius: "50%",
                            background: "radial-gradient(circle at 35% 30%, #4b5d8f, #242d4d 72%)",
                            border: "2px solid rgba(255,255,255,0.14)",
                            display: "flex",
                            alignItems: "center",
                            justifyContent: "center",
                            color: "rgba(255,255,255,0.35)",
                            fontSize: 38,
                          }}
                        >
                          <i className="fa-solid fa-user" />
                        </div>
                        <div style={{ position: "relative", zIndex: 2 }}>
                          <AnimatedFrameThumbnail
                            url={resolvedImg}
                            primaryColor={primaryColor}
                            secondaryColor={secondaryColor}
                            name={title}
                            size={210}
                          />
                        </div>
                      </div>
                    </>
                  ) : isEmoji ? (
                    <div className="admin-fx-anim-confetti_burst">
                      {isLottie ? (
                        <LottiePlayer url={!animationData ? effectiveUrl : ""} animationData={animationData} width={170} height={170} />
                      ) : effectiveUrl ? (
                        <img src={effectiveUrl} alt={title} width={150} height={150} style={{ objectFit: "contain" }} />
                      ) : (
                        <span style={{ fontSize: 96, lineHeight: 1 }}>{emojiChar || "😊"}</span>
                      )}
                    </div>
                  ) : isLottie ? (
                    <LottiePlayer url={!animationData ? effectiveUrl : ""} animationData={animationData} width={220} height={220} />
                  ) : isVid && effectiveUrl ? (
                    <video
                      src={effectiveUrl}
                      width="100%"
                      height="240"
                      controls
                      autoPlay
                      loop
                      playsInline
                      style={{ maxHeight: 240, borderRadius: 12, objectFit: "contain" }}
                    />
                  ) : effectiveUrl ? (
                    <div className={category === "entrance" ? "admin-fx-anim-rocket_launch" : "admin-fx-anim-pulse_aura"}>
                      <img
                        src={effectiveUrl}
                        alt={title}
                        style={{ maxWidth: "100%", maxHeight: 220, borderRadius: 14, objectFit: "contain" }}
                      />
                    </div>
                  ) : (
                    <span className="text-white-50">No media preview available</span>
                  )}
                </div>

                {metaPills.length > 0 && (
                  <div className="d-flex flex-wrap justify-content-center gap-2 mt-3">
                    {metaPills.map((p, idx) => (
                      <span key={idx} className="badge badge-dark px-2 py-1">
                        {p}
                      </span>
                    ))}
                  </div>
                )}

                <div className="d-flex justify-content-end gap-2 mt-4">
                  <button
                    type="button"
                    className="btn btn-outline-primary"
                    onClick={() => setReplayKey((k) => k + 1)}
                  >
                    <i className="fa-solid fa-rotate-right me-1"></i> Replay Animation
                  </button>
                  <button type="button" className="btn btn-secondary" onClick={onClose}>
                    Close
                  </button>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};
