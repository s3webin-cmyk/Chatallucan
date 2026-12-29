import React, { useEffect, useState } from "react";
import axios from "axios";
import dayjs from "dayjs";
import { Link } from "react-router-dom";
import { warning } from "../../util/Alert";
import { setToast } from "../../util/toast";
import {
  LottiePlayer,
  AnimatedFrameThumbnail,
  GiftFxStage,
  AssetPreviewModal,
} from "../common/AssetAnimationPreview";

const CATEGORIES = [
  { value: "all", label: "All Categories" },
  { value: "frame", label: "Avatar Frames" },
  { value: "skin", label: "Room Skins" },
  { value: "dressup", label: "3D Dressups" },
  { value: "vip_badge", label: "VIP Badges" },
  { value: "vip_preview", label: "VIP Previews" },
  { value: "pk_chest", label: "PK Chests" },
  { value: "pk_reward", label: "PK Rewards" },
  { value: "entrance", label: "Entrance Effects" },
  { value: "quick_avatar", label: "Quick Avatars" },
  { value: "icon3d", label: "3D Icons" },
  { value: "ui_graphic", label: "UI Graphics" },
  { value: "lottie", label: "Lottie JSON" },
  { value: "banner", label: "Banners" },
  { value: "video", label: "Videos" },
];

const UNLOCK_MODES = [
  { value: "free", label: "Free for Users" },
  { value: "coin", label: "Buy with Coins" },
  { value: "diamond", label: "Buy with Diamonds" },
  { value: "level", label: "Unlock by User Level" },
  { value: "vip", label: "Unlock by VIP Level" },
  { value: "coin_level", label: "Coins + Min User Level" },
  { value: "event", label: "Event / Task Reward" },
];

const INITIAL_FORM = {
  _id: "",
  category: "frame",
  key: "",
  name: "",
  description: "",
  isFree: false,
  unlockType: "coin",
  currency: "coin",
  price: "",
  minLevel: "1",
  vipRequirement: "0",
  inBackpack: true,
  subCategory: "",
  primaryColor: "0xFFFFD700",
  secondaryColor: "0xFFFFA000",
  unlockHint: "",
  sortOrder: "0",
  isActive: true,
};

const AppAssetsTable = () => {
  const [assets, setAssets] = useState([]);
  const [filterCat, setFilterCat] = useState("all");
  const [filterStatus, setFilterStatus] = useState("all");
  const [searchQuery, setSearchQuery] = useState("");
  const [assetCounts, setAssetCounts] = useState({ total: 0, active: 0, inactive: 0 });
  const [loading, setLoading] = useState(false);
  const [dialogOpen, setDialogOpen] = useState(false);
  const [form, setForm] = useState(INITIAL_FORM);
  const [file, setFile] = useState(null);
  const [previewUrl, setPreviewUrl] = useState("");
  const [previewLottieData, setPreviewLottieData] = useState(null);
  const [previewModal, setPreviewModal] = useState(null);
  const [saving, setSaving] = useState(false);

  const fetchAssets = (cat = filterCat, statusVal = filterStatus, searchVal = searchQuery) => {
    setLoading(true);
    const params = new URLSearchParams({ status: statusVal || "all" });
    if (statusVal === "all") params.set("includeInactive", "true");
    if (cat && cat !== "all") params.set("category", cat);
    if (searchVal && searchVal.trim()) params.set("search", searchVal.trim());
    axios
      .get(`/appAssets?${params.toString()}`)
      .then((res) => {
        if (res.data && res.data.status) {
          setAssets(res.data.assets || []);
          if (res.data.counts) setAssetCounts(res.data.counts);
        }
      })
      .catch((err) => {
        console.error(err);
        setToast("error", "Failed to load assets");
      })
      .finally(() => setLoading(false));
  };

  useEffect(() => {
    const timer = setTimeout(() => {
      fetchAssets(filterCat, filterStatus, searchQuery);
    }, searchQuery ? 250 : 0);
    return () => clearTimeout(timer);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [filterCat, filterStatus, searchQuery]);

  const openCreate = () => {
    setForm({
      ...INITIAL_FORM,
      category: filterCat !== "all" ? filterCat : "frame",
    });
    setFile(null);
    setPreviewUrl("");
    setPreviewLottieData(null);
    setDialogOpen(true);
  };

  const openEdit = (item) => {
    const m = item.meta || {};
    const priceNum = Number(m.price || 0);
    const isFree = m.isFree === true || (m.unlockType === "free");
    setForm({
      _id: item._id,
      category: item.category || "frame",
      key: item.key || "",
      name: item.name || "",
      description: item.description || "",
      isFree,
      unlockType: m.unlockType || (isFree ? "free" : priceNum > 0 ? (m.currency === "diamond" ? "diamond" : "coin") : (Number(m.vipRequirement || m.vipLevel || 0) > 0 ? "vip" : "free")),
      currency: m.currency === "diamond" ? "diamond" : "coin",
      price: m.price !== undefined ? String(m.price) : "0",
      minLevel: String(m.minLevel || m.unlockLevel || 1),
      vipRequirement: String(m.vipRequirement ?? m.vipLevel ?? 0),
      inBackpack: m.inBackpack !== false,
      subCategory: m.subCategory || "",
      primaryColor: m.primaryColor || "0xFFFFD700",
      secondaryColor: m.secondaryColor || "0xFFFFA000",
      unlockHint: m.unlockHint || "",
      sortOrder: String(item.sortOrder || 0),
      isActive: item.isActive !== false,
    });
    setFile(null);
    setPreviewUrl(item.url || "");
    setPreviewLottieData(null);
    setDialogOpen(true);
  };

  const handleFileChange = (e) => {
    const f = e.target.files && e.target.files[0];
    if (!f) return;
    setFile(f);
    setPreviewLottieData(null);
    if ((f.name || "").toLowerCase().endsWith(".json")) {
      const reader = new FileReader();
      reader.onload = () => {
        try {
          setPreviewLottieData(JSON.parse(reader.result));
          setPreviewUrl("lottie");
        } catch (_) {
          setPreviewUrl("");
        }
      };
      reader.readAsText(f);
    } else if (f.type.startsWith("image/") || f.type.startsWith("video/")) {
      setPreviewUrl(URL.createObjectURL(f));
    } else {
      setPreviewUrl("");
    }
  };

  const handleSubmit = async () => {
    if (!form.name.trim()) {
      setToast("error", "Name is required");
      return;
    }
    if (!form._id && !file) {
      setToast("error", "Please select an asset file to upload");
      return;
    }

    setSaving(true);
    try {
      const fd = new FormData();
      fd.append("category", form.category);
      if (form.key.trim()) fd.append("key", form.key.trim());
      fd.append("name", form.name.trim());
      fd.append("description", form.description.trim());
      fd.append("sortOrder", form.sortOrder || "0");
      fd.append("isActive", String(form.isActive));
      fd.append("isFree", String(form.isFree));
      fd.append("unlockType", form.isFree ? "free" : form.unlockType);
      fd.append("currency", form.currency);
      fd.append("price", form.isFree ? "0" : (form.price !== "" ? String(form.price) : "0"));
      fd.append("minLevel", String(form.minLevel || "1"));
      fd.append("vipRequirement", String(form.vipRequirement || "0"));
      fd.append("inBackpack", String(form.inBackpack));
      if (form.subCategory.trim()) fd.append("subCategory", form.subCategory.trim());
      if (form.primaryColor.trim()) fd.append("primaryColor", form.primaryColor.trim());
      if (form.secondaryColor.trim()) fd.append("secondaryColor", form.secondaryColor.trim());
      if (form.unlockHint.trim()) fd.append("unlockHint", form.unlockHint.trim());
      if (file) fd.append("file", file);

      const res = form._id
        ? await axios.patch(`/appAssets/${form._id}`, fd)
        : await axios.post("/appAssets", fd);

      if (res.data && res.data.status) {
        setToast("success", form._id ? "Asset updated" : "Asset uploaded");
        setDialogOpen(false);
        fetchAssets(filterCat);
      } else {
        setToast("error", (res.data && res.data.message) || "Save failed");
      }
    } catch (err) {
      console.error(err);
      setToast("error", "Server error saving asset");
    } finally {
      setSaving(false);
    }
  };

  const handleToggleActive = async (item) => {
    try {
      const res = await axios.patch(`/appAssets/${item._id}`, {
        isActive: !item.isActive,
      });
      if (res.data && res.data.status) {
        setToast("success", item.isActive ? "Asset disabled" : "Asset enabled");
        fetchAssets(filterCat);
      }
    } catch (err) {
      console.error(err);
      setToast("error", "Update failed");
    }
  };

  const handleDelete = async (id) => {
    const result = await warning("Delete Asset");
    if (!result.isConfirmed) return;
    try {
      const res = await axios.delete(`/appAssets/${id}`);
      if (res.data && res.data.status) {
        setToast("success", "Asset deleted");
        fetchAssets(filterCat);
      } else {
        setToast("error", res.data.message || "Delete failed");
      }
    } catch (err) {
      console.error(err);
      setToast("error", "Delete failed");
    }
  };

  const handleSeedDefaults = async () => {
    try {
      const res = await axios.post("/appAssets/seed");
      if (res.data && res.data.status) {
        setToast("success", `Synced defaults (${res.data.inserted || 0} added)`);
        fetchAssets(filterCat);
      }
    } catch (err) {
      console.error(err);
      setToast("error", "Seed failed");
    }
  };

  return (
    <>
      <div className="row py-2 align-items-center">
        <div className="col-xl-6 col-md-6 col-sm-12 col-12">
          <h4 className="table_title">App Assets &amp; Graphics</h4>
        </div>
        <div className="col-xl-6 col-md-6 col-sm-12 col-12">
          <div className="breadcrumb-four float-right">
            <ul className="breadcrumb">
              <li>
                <Link to="/admin/dashboard">
                  <i className="fa-solid fa-house"></i>
                </Link>
              </li>
              <li className="active">
                <a href="#app-assets" onClick={(e) => e.preventDefault()}> App Assets </a>
              </li>
            </ul>
          </div>
        </div>
      </div>

      <div className="row mb-3 align-items-center g-2">
        <div className="col-lg-3 col-md-6 col-12">
          <input
            type="search"
            className="form-control"
            placeholder="Search name, key, price..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
          />
        </div>
        <div className="col-lg-3 col-md-3 col-6">
          <select
            className="form-control"
            value={filterCat}
            onChange={(e) => setFilterCat(e.target.value)}
          >
            {CATEGORIES.map((c) => (
              <option key={c.value} value={c.value}>
                {c.label}
              </option>
            ))}
          </select>
        </div>
        <div className="col-lg-2 col-md-3 col-6">
          <select
            className="form-control"
            value={filterStatus}
            onChange={(e) => setFilterStatus(e.target.value)}
          >
            <option value="all">All Status ({assetCounts.total})</option>
            <option value="active">Active ({assetCounts.active})</option>
            <option value="inactive">Inactive ({assetCounts.inactive})</option>
          </select>
        </div>
        <div className="col-lg-4 col-12 text-end">
          <button className="btn btn-outline-secondary me-2" onClick={handleSeedDefaults}>
            Sync Built-in Defaults
          </button>
          <button className="btn btn-primary" onClick={openCreate}>
            <i className="fa-solid fa-plus me-1"></i> Upload Asset
          </button>
        </div>
      </div>

      <div className="row layout-top-spacing">
        <div className="col-lg-12 col-12">
          <div className="widget-content widget-content-area">
            <div className="table-responsive">
              <table className="table table-striped align-middle">
                <thead>
                  <tr className="text-center">
                    <th>Preview</th>
                    <th>Category</th>
                    <th>Name &amp; Key</th>
                    <th>Price / Meta</th>
                    <th>Status</th>
                    <th>Updated</th>
                    <th>Action</th>
                  </tr>
                </thead>
                <tbody>
                  {loading ? (
                    <tr>
                      <td colSpan="7" className="text-center py-4">
                        Loading assets...
                      </td>
                    </tr>
                  ) : assets.length > 0 ? (
                    assets.map((item) => {
                      const url = item.url || "";
                      const isVideo = /\.(mp4|webm|mov)(\?|$)/i.test(url);
                      const isJson = /\.json(\?|$)/i.test(url) || item.category === "lottie";
                      const m = item.meta || {};
                      const openAssetStage = () =>
                        setPreviewModal({
                          title: item.name,
                          subtitle: `${item.category} • ${item.key}`,
                          category: item.category,
                          imageUrl: url,
                          animationUrl: (isVideo || isJson || item.category === "entrance") ? url : "",
                          animationType: isJson ? "lottie" : isVideo ? "video" : "image",
                          animationStyle: item.category === "entrance" ? "rocket_launch" : "golden_glow",
                          primaryColor: m.primaryColor || "0xFFFFD700",
                          secondaryColor: m.secondaryColor || "0xFFFFA000",
                          metaPills: [
                            m.isFree === true || m.unlockType === "free" ? "FREE" : `${m.price || 0} ${m.currency === "diamond" ? "Diamonds" : "Coins"}`,
                            Number(m.minLevel || m.unlockLevel || 1) > 1 ? `Min Lv.${m.minLevel || m.unlockLevel}` : "Lv. 1+",
                            Number(m.vipRequirement || m.vipLevel || 0) > 0 ? `VIP ${m.vipRequirement || m.vipLevel}+` : "Any VIP",
                          ],
                        });

                      return (
                        <tr key={item._id} className="text-center">
                          <td>
                            <div
                              onClick={openAssetStage}
                              style={{ cursor: "pointer", display: "inline-flex", alignItems: "center", justifyContent: "center" }}
                              title="Click to play live animation preview"
                            >
                              {isVideo ? (
                                <video src={url} width="60" height="60" muted loop autoPlay playsInline style={{ objectFit: "cover", borderRadius: 8 }} />
                              ) : isJson ? (
                                <LottiePlayer url={url} width={60} height={60} />
                              ) : item.category === "frame" ? (
                                <AnimatedFrameThumbnail
                                  url={url}
                                  primaryColor={m.primaryColor}
                                  secondaryColor={m.secondaryColor}
                                  name={item.name}
                                  size={58}
                                />
                              ) : item.category === "entrance" ? (
                                <GiftFxStage
                                  imageUrl={url}
                                  animationUrl={url}
                                  animationType="image"
                                  animationStyle="rocket_launch"
                                  name={item.name}
                                  size={60}
                                />
                              ) : url ? (
                                <img src={url} alt={item.name} width="58" height="58" style={{ objectFit: "contain", borderRadius: 8 }} />
                              ) : (
                                <span className="text-muted">No Preview</span>
                              )}
                            </div>
                          </td>
                          <td>
                            <span className="badge badge-dark">{item.category}</span>
                          </td>
                          <td className="text-start">
                            <strong>{item.name}</strong>
                            <div className="text-muted" style={{ fontSize: 12 }}>
                              <code>{item.key}</code>
                            </div>
                          </td>
                          <td>
                            <div className="d-flex flex-wrap justify-content-center gap-1">
                              {item.meta && (item.meta.isFree === true || item.meta.unlockType === "free") ? (
                                <span className="badge badge-success">FREE</span>
                              ) : item.meta && Number(item.meta.price || 0) > 0 ? (
                                <span className="badge badge-warning">
                                  {Number(item.meta.price).toLocaleString()}{" "}
                                  {item.meta.currency === "diamond" ? "💎" : "Coins"}
                                </span>
                              ) : (
                                <span className="badge badge-secondary">Reward / Unlock</span>
                              )}
                              {item.meta && Number(item.meta.minLevel || item.meta.unlockLevel || 1) > 1 && (
                                <span className="badge badge-primary">
                                  Lv. {item.meta.minLevel || item.meta.unlockLevel}+
                                </span>
                              )}
                              {item.meta && Number(item.meta.vipRequirement || item.meta.vipLevel || 0) > 0 && (
                                <span className="badge badge-danger">
                                  VIP {item.meta.vipRequirement || item.meta.vipLevel}+
                                </span>
                              )}
                              {item.meta && item.meta.inBackpack !== false && ["frame", "entrance", "dressup"].includes(item.category) && (
                                <span className="badge badge-info">Backpack</span>
                              )}
                            </div>
                          </td>
                          <td>
                            <button
                              className={`btn btn-sm ${item.isActive ? "btn-success" : "btn-secondary"}`}
                              onClick={() => handleToggleActive(item)}
                            >
                              {item.isActive ? "Active" : "Hidden"}
                            </button>
                          </td>
                          <td>{item.updatedAt ? dayjs(item.updatedAt).format("DD MMM YYYY") : "-"}</td>
                          <td>
                            <button
                              type="button"
                              className="btn btn-sm btn-primary me-1"
                              onClick={openAssetStage}
                              title="Play Animation Preview"
                            >
                              <i className="fa-solid fa-play"></i>
                            </button>
                            <button className="btn btn-sm btn-info me-1" onClick={() => openEdit(item)}>
                              Edit
                            </button>
                            <button className="btn btn-sm btn-danger" onClick={() => handleDelete(item._id)}>
                              Delete
                            </button>
                          </td>
                        </tr>
                      );
                    })
                  ) : (
                    <tr>
                      <td colSpan="7" className="text-center py-4">
                        No assets found for this category.
                      </td>
                    </tr>
                  )}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      </div>

      {dialogOpen && (
        <div className="dialog">
          <div className="w-100">
            <div className="row justify-content-center">
              <div className="col-xl-6 col-md-9 col-11">
                <div className="mainDiaogBox">
                  <div className="d-flex justify-content-between align-items-center formHead">
                    <div>
                      <h2 className="text-theme m0">{form._id ? "Edit Asset" : "Upload New Asset"}</h2>
                    </div>
                    <div className="closeBtn boxCenter" onClick={() => setDialogOpen(false)}>
                      <i className="fa-solid fa-xmark-lg"></i>
                    </div>
                  </div>
                  <div className="row align-items-start formBody">
                    <div className="col-md-6 col-12 mb-2">
                      <label>Category</label>
                      <select
                        className="form-control"
                        value={form.category}
                        onChange={(e) => setForm({ ...form, category: e.target.value })}
                      >
                        {CATEGORIES.filter((c) => c.value !== "all").map((c) => (
                          <option key={c.value} value={c.value}>
                            {c.label}
                          </option>
                        ))}
                      </select>
                    </div>
                    <div className="col-md-6 col-12 mb-2">
                      <label>Unique Key (optional on create)</label>
                      <input
                        type="text"
                        className="form-control"
                        disabled={Boolean(form._id)}
                        placeholder="e.g. frame_gold_dragon"
                        value={form.key}
                        onChange={(e) => setForm({ ...form, key: e.target.value })}
                      />
                    </div>
                    <div className="col-md-8 col-12 mb-2">
                      <label>Display Name</label>
                      <input
                        type="text"
                        className="form-control"
                        value={form.name}
                        onChange={(e) => setForm({ ...form, name: e.target.value })}
                      />
                    </div>
                    <div className="col-md-4 col-12 mb-2">
                      <label>Sort Order</label>
                      <input
                        type="number"
                        className="form-control"
                        value={form.sortOrder}
                        onChange={(e) => setForm({ ...form, sortOrder: e.target.value })}
                      />
                    </div>
                    <div className="col-md-4 col-12 mb-2">
                      <label>Purchase / Unlock Mode</label>
                      <select
                        className="form-control"
                        value={form.isFree ? "free" : form.unlockType}
                        onChange={(e) => {
                          const mode = e.target.value;
                          const freeMode = mode === "free";
                          setForm({
                            ...form,
                            unlockType: mode,
                            isFree: freeMode,
                            currency: mode === "diamond" ? "diamond" : "coin",
                            price: freeMode ? "0" : form.price,
                          });
                        }}
                      >
                        {UNLOCK_MODES.map((m) => (
                          <option key={m.value} value={m.value}>
                            {m.label}
                          </option>
                        ))}
                      </select>
                    </div>
                    <div className="col-md-4 col-6 mb-2">
                      <label>Price ({form.currency === "diamond" ? "Diamonds" : "Coins"})</label>
                      <input
                        type="number"
                        min="0"
                        disabled={form.isFree}
                        className="form-control"
                        value={form.isFree ? "0" : form.price}
                        onChange={(e) => setForm({ ...form, price: e.target.value })}
                      />
                    </div>
                    <div className="col-md-4 col-6 mb-2">
                      <label>Currency</label>
                      <select
                        className="form-control"
                        disabled={form.isFree}
                        value={form.currency}
                        onChange={(e) => setForm({ ...form, currency: e.target.value })}
                      >
                        <option value="coin">Coins</option>
                        <option value="diamond">Diamonds</option>
                      </select>
                    </div>

                    <div className="col-md-4 col-6 mb-2">
                      <label>Min User Level</label>
                      <input
                        type="number"
                        min="1"
                        className="form-control"
                        value={form.minLevel}
                        onChange={(e) => setForm({ ...form, minLevel: e.target.value })}
                      />
                    </div>
                    <div className="col-md-4 col-6 mb-2">
                      <label>Min VIP Level</label>
                      <input
                        type="number"
                        min="0"
                        className="form-control"
                        value={form.vipRequirement}
                        onChange={(e) => setForm({ ...form, vipRequirement: e.target.value })}
                      />
                    </div>
                    <div className="col-md-4 col-12 mb-2">
                      <label>Sub-Category</label>
                      <input
                        type="text"
                        className="form-control"
                        placeholder="Royal / Mythic"
                        value={form.subCategory}
                        onChange={(e) => setForm({ ...form, subCategory: e.target.value })}
                      />
                    </div>

                    <div className="col-md-6 col-12 mb-2">
                      <label>Unlock Requirement Text (Shown in App)</label>
                      <input
                        type="text"
                        className="form-control"
                        placeholder="e.g. Free / Lv. 10 / 5,000 Coins"
                        value={form.unlockHint}
                        onChange={(e) => setForm({ ...form, unlockHint: e.target.value })}
                      />
                    </div>
                    <div className="col-md-6 col-12 mb-2 d-flex align-items-end gap-3 pb-2">
                      <div className="form-check">
                        <input
                          id="asset-free-check"
                          type="checkbox"
                          className="form-check-input"
                          checked={form.isFree}
                          onChange={(e) =>
                            setForm({
                              ...form,
                              isFree: e.target.checked,
                              unlockType: e.target.checked ? "free" : (form.unlockType === "free" ? "coin" : form.unlockType),
                              price: e.target.checked ? "0" : form.price,
                            })
                          }
                        />
                        <label htmlFor="asset-free-check" className="form-check-label">
                          Free Item
                        </label>
                      </div>
                      <div className="form-check">
                        <input
                          id="asset-backpack-check"
                          type="checkbox"
                          className="form-check-input"
                          checked={form.inBackpack}
                          onChange={(e) => setForm({ ...form, inBackpack: e.target.checked })}
                        />
                        <label htmlFor="asset-backpack-check" className="form-check-label">
                          Show in Backpack
                        </label>
                      </div>
                    </div>
                    <div className="col-12 mb-2">
                      <label>Description</label>
                      <input
                        type="text"
                        className="form-control"
                        value={form.description}
                        onChange={(e) => setForm({ ...form, description: e.target.value })}
                      />
                    </div>
                    <div className="col-12 mt-2">
                      <label>Asset File (PNG / JPG / GIF / WebP / MP4 / Lottie JSON)</label>
                      <div className="d-flex align-items-center">
                        <input
                          type="file"
                          accept="image/*,video/*,.json,application/json"
                          className="form-control"
                          onChange={handleFileChange}
                        />
                        {previewLottieData ? (
                          <div className="ms-3">
                            <LottiePlayer animationData={previewLottieData} width={72} height={72} />
                          </div>
                        ) : previewUrl && /\.json(\?|$)/i.test(previewUrl) ? (
                          <div className="ms-3">
                            <LottiePlayer url={previewUrl} width={72} height={72} />
                          </div>
                        ) : previewUrl && /\.(mp4|webm|mov)(\?|$)/i.test(previewUrl) ? (
                          <video src={previewUrl} width="72" height="72" muted loop autoPlay playsInline className="ms-3" style={{ borderRadius: 8, objectFit: "cover" }} />
                        ) : previewUrl && previewUrl !== "lottie" ? (
                          <img
                            src={previewUrl}
                            alt="Preview"
                            className="ms-3"
                            width="72"
                            height="72"
                            style={{ borderRadius: 8, objectFit: "contain" }}
                          />
                        ) : null}
                      </div>
                    </div>
                    <div className="col-12 mt-4 d-flex justify-content-end">
                      <button className="btn btn-secondary me-2" onClick={() => setDialogOpen(false)}>
                        Close
                      </button>
                      <button className="btn btn-primary" disabled={saving} onClick={handleSubmit}>
                        {saving ? "Saving..." : "Submit"}
                      </button>
                    </div>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      )}
      <AssetPreviewModal preview={previewModal} onClose={() => setPreviewModal(null)} />
    </>
  );
};

export default AppAssetsTable;
