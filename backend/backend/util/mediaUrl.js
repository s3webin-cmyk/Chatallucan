const net = require("net");
const path = require("path");

function isPrivateOrLoopbackHost(hostname) {
  if (!hostname) return true;
  const host = hostname.toLowerCase().replace(/^\[|\]$/g, "");
  if (host === "localhost" || host.endsWith(".localhost") || host === "0.0.0.0") {
    return true;
  }
  const ipVersion = net.isIP(host);
  if (ipVersion === 4) {
    const parts = host.split(".").map(Number);
    if (parts[0] === 127) return true; // 127.0.0.0/8
    if (parts[0] === 10) return true; // 10.0.0.0/8
    if (parts[0] === 172 && parts[1] >= 16 && parts[1] <= 31) return true; // 172.16.0.0/12
    if (parts[0] === 192 && parts[1] === 168) return true; // 192.168.0.0/16
    if (parts[0] === 169 && parts[1] === 254) return true; // 169.254.0.0/16 link-local / metadata
    if (parts[0] === 0) return true;
  } else if (ipVersion === 6) {
    if (host === "::1" || host === "::" || host.startsWith("fe80:") || host.startsWith("fc") || host.startsWith("fd")) {
      return true;
    }
    if (host.startsWith("::ffff:")) {
      return isPrivateOrLoopbackHost(host.slice("::ffff:".length));
    }
  }
  return false;
}

function isSafeClientMediaUrl(val, storageRoot) {
  if (val === "") return true;
  if (typeof val !== "string") return false;
  const trimmed = val.trim();
  if (!trimmed) return true;
  if (trimmed.includes("\0") || trimmed.includes("\\")) return false;
  if (trimmed.includes("..") || /%2e%2e/i.test(trimmed)) return false;
  let parsed;
  try {
    parsed = new URL(trimmed);
  } catch (_) {
    return false;
  }
  if (parsed.protocol !== "http:" && parsed.protocol !== "https:") {
    return false;
  }
  if (isPrivateOrLoopbackHost(parsed.hostname)) {
    return false;
  }
  if (storageRoot) {
    const idx = parsed.pathname.indexOf("/storage/");
    if (idx !== -1) {
      const rel = parsed.pathname.slice(idx + "/storage/".length);
      const resolved = path.resolve(storageRoot, rel);
      if (!resolved.startsWith(storageRoot + path.sep)) return false;
    }
  }
  return true;
}

module.exports = { isPrivateOrLoopbackHost, isSafeClientMediaUrl };
