import React, { useEffect, useState } from "react";
import axios from "axios";
import dayjs from "dayjs";
import { Link } from "react-router-dom";
import { warning } from "../util/Alert";
import { baseURL } from "../util/config";
import { setToast } from "../util/toast";
import { LottiePlayer, AssetPreviewModal } from "../Components/common/AssetAnimationPreview";

const EMOJI_CATEGORIES = [
  { value: "all", label: "All Categories" },
  { value: "game", label: "Game & Dice" },
  { value: "expression", label: "Expressions" },
  { value: "vip", label: "VIP Special" },
  { value: "party", label: "Party & Stickers" },
];

const QUICK_EMOJIS = ["😍", "🔥", "😂", "🥳", "🤩", "💖", "👑", "💎", "🚀", "🌹", "🎲", "👏", "💯", "🎉", "🥂", "🦁"];

const INITIAL_FORM = {
  _id: "",
  character: "",
  name: "",
  category: "expression",
  isFree: true,
  coin: "0",
  unlockLevel: "1",
  minVipLevel: "0",
  sortOrder: "0",
  isActive: true,
  clearImage: false,
};

const resolveUrl = (p) => {
  if (!p) return "";
  const raw = String(p).trim().replace(/\\/g, "/");
  if (!raw) return "";
  if (raw.startsWith("http://") || raw.startsWith("https://")) return raw;
  const root = baseURL.endsWith("/") ? baseURL : `${baseURL}/`;
  return root + raw.replace(/^\/+/, "");
};

const Emojis = () => {
  const [emojis, setEmojis] = useState([]);
  const [filterCat, setFilterCat] = useState("all");
  const [filterStatus, setFilterStatus] = useState("all");
  const [searchQuery, setSearchQuery] = useState("");
  const [emojiCounts, setEmojiCounts] = useState({ total: 0, active: 0, inactive: 0 });
  const [loading, setLoading] = useState(false);
  const [dialogOpen, setDialogOpen] = useState(false);
  const [saving, setSaving] = useState(false);
  const [form, setForm] = useState(INITIAL_FORM);
  const [imageFile, setImageFile] = useState(null);
  const [imagePreview, setImagePreview] = useState("");
  const [lottieData, setLottieData] = useState(null);
  const [previewModal, setPreviewModal] = useState(null);

  const fetchEmojis = async (cat = filterCat, statusVal = filterStatus, searchVal = searchQuery) => {
    setLoading(true);
    try {
      const params = new URLSearchParams({ status: statusVal || "all" });
      if (statusVal === "all") params.set("includeInactive", "true");
      if (cat && cat !== "all") params.set("category", cat);
      if (searchVal && searchVal.trim()) params.set("search", searchVal.trim());
      const res = await axios.get(`/emoji?${params.toString()}`);
      if (res.data && res.data.status) {
        setEmojis(res.data.emojis || []);
        if (res.data.counts) setEmojiCounts(res.data.counts);
      }
    } catch (err) {
      console.error(err);
      setToast("error", "Failed to load emojis");
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    const timer = setTimeout(() => {
      fetchEmojis(filterCat, filterStatus, searchQuery);
    }, searchQuery ? 250 : 0);
    return () => clearTimeout(timer);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [filterCat, filterStatus, searchQuery]);

  const openCreate = () => {
    const defaultCat = filterCat !== "all" ? filterCat : "expression";
    setForm({
      ...INITIAL_FORM,
      category: defaultCat,
      minVipLevel: defaultCat === "vip" ? "5" : "0",
    });
    setImageFile(null);
    setImagePreview("");
    setLottieData(null);
    setDialogOpen(true);
  };

  const openEdit = (item) => {
    setForm({
      _id: item._id,
      character: item.character || "",
      name: item.name || "",
      category: item.category || "expression",
      isFree: item.isFree !== false,
      coin: String(item.coin || 0),
      unlockLevel: String(item.unlockLevel || 1),
      minVipLevel: String(item.minVipLevel || 0),
      sortOrder: String(item.sortOrder || 0),
      isActive: item.isActive !== false,
      clearImage: false,
    });
    setImageFile(null);
    setImagePreview(resolveUrl(item.image));
    setLottieData(null);
    setDialogOpen(true);
  };

  const handleFileChange = (e) => {
    const f = e.target.files && e.target.files[0];
    if (!f) return;
    setImageFile(f);
    setLottieData(null);
    setForm((prev) => ({ ...prev, clearImage: false }));
    if (f.name.toLowerCase().endsWith(".json")) {
      setImagePreview("lottie");
      const reader = new FileReader();
      reader.onload = () => {
        try {
          setLottieData(JSON.parse(reader.result));
        } catch (_) {}
      };
      reader.readAsText(f);
    } else {
      setImagePreview(URL.createObjectURL(f));
    }
  };

  const handleSubmit = async () => {
    if (!form.character.trim() && !imageFile && !imagePreview) {
      setToast("error", "Enter an Emoji character or upload an image / GIF / Lottie");
      return;
    }

    setSaving(true);
    try {
      const fd = new FormData();
      fd.append("character", form.character.trim());
      fd.append("name", (form.name.trim() || form.character.trim() || "Emoji"));
      fd.append("category", form.category);
      fd.append("isFree", String(form.isFree));
      fd.append("coin", form.isFree ? "0" : String(form.coin || 0));
      fd.append("unlockLevel", String(form.unlockLevel || 1));
      fd.append("minVipLevel", String(form.minVipLevel || 0));
      fd.append("sortOrder", String(form.sortOrder || 0));
      fd.append("isActive", String(form.isActive));
      if (form.clearImage) fd.append("clearImage", "true");
      if (imageFile) fd.append("image", imageFile);

      const res = form._id
        ? await axios.patch(`/emoji/${form._id}`, fd)
        : await axios.post("/emoji", fd);

      if (res.data && res.data.status) {
        setToast("success", form._id ? "Emoji updated" : "Emoji added");
        setDialogOpen(false);
        fetchEmojis(filterCat);
      } else {
        setToast("error", (res.data && res.data.message) || "Save failed");
      }
    } catch (err) {
      console.error(err);
      setToast("error", "Server error saving emoji");
    } finally {
      setSaving(false);
    }
  };

  const handleToggleActive = async (item) => {
    try {
      const res = await axios.patch(`/emoji/${item._id}`, {
        isActive: !(item.isActive !== false),
      });
      if (res.data && res.data.status) {
        setToast("success", item.isActive ? "Emoji hidden" : "Emoji activated");
        fetchEmojis(filterCat);
      }
    } catch (_) {
      setToast("error", "Update failed");
    }
  };

  const handleDelete = async (id) => {
    const result = await warning("Delete Emoji");
    if (result && result.isConfirmed) {
      try {
        const res = await axios.delete(`/emoji/${id}`);
        if (res.data && res.data.status) {
          setToast("success", "Emoji deleted");
          fetchEmojis(filterCat);
        }
      } catch (_) {
        setToast("error", "Delete failed");
      }
    }
  };

  const handleSyncDefaults = async () => {
    setLoading(true);
    try {
      const res = await axios.post("/emoji/seed");
      if (res.data && res.data.status) {
        setToast("success", `Synced app emojis (${res.data.inserted || 0} added)`);
        fetchEmojis(filterCat);
      }
    } catch (_) {
      setToast("error", "Sync failed");
    } finally {
      setLoading(false);
    }
  };

  return (
    <>
      <div className="row py-2 align-items-center">
        <div className="col-xl-6 col-md-6 col-sm-12 col-12">
          <h4 className="table_title">Emojis &amp; Unlock Levels</h4>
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
                <a href="#emojis" onClick={(e) => e.preventDefault()}>
                  Emojis
                </a>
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
            placeholder="Search emoji name, key, char..."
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
            {EMOJI_CATEGORIES.map((c) => (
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
            <option value="all">All Status ({emojiCounts.total})</option>
            <option value="active">Active ({emojiCounts.active})</option>
            <option value="inactive">Inactive ({emojiCounts.inactive})</option>
          </select>
        </div>
        <div className="col-lg-4 col-12 text-end">
          <button
            className="btn btn-outline-secondary me-2"
            onClick={handleSyncDefaults}
            disabled={loading}
          >
            <i className="fa-solid fa-rotate me-1"></i> Sync App Emojis
          </button>
          <button className="btn btn-primary" onClick={openCreate}>
            <i className="fa-solid fa-plus me-1"></i> New Emoji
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
                    <th>Emoji / Media</th>
                    <th>Name &amp; Key</th>
                    <th>Category</th>
                    <th>Unlock &amp; Price</th>
                    <th>Status</th>
                    <th>Updated</th>
                    <th>Action</th>
                  </tr>
                </thead>
                <tbody>
                  {loading ? (
                    <tr>
                      <td colSpan="7" className="text-center py-4">
                        Loading emojis...
                      </td>
                    </tr>
                  ) : emojis.length > 0 ? (
                    emojis.map((item) => {
                      const imgUrl = resolveUrl(item.image);
                      const isLottie =
                        item.animationType === "lottie" || /\.json(\?|$)/i.test(imgUrl);
                      const openEmojiPreview = () =>
                        setPreviewModal({
                          title: item.name || "Emoji",
                          subtitle: `${item.category} emoji`,
                          category: "emoji",
                          imageUrl: imgUrl,
                          animationType: isLottie ? "lottie" : "image",
                          emojiChar: item.character || "😊",
                          metaPills: [
                            item.isFree !== false ? "FREE" : `${item.coin || 0} Coins`,
                            `Lv. ${item.unlockLevel || 1}+`,
                            Number(item.minVipLevel || 0) > 0 ? `VIP ${item.minVipLevel}+` : "All Users",
                          ],
                        });

                      return (
                        <tr key={item._id} className="text-center">
                          <td>
                            <div
                              onClick={openEmojiPreview}
                              style={{ cursor: "pointer", display: "inline-flex", alignItems: "center", justifyContent: "center" }}
                              title="Click to preview animation"
                            >
                              {imgUrl ? (
                                isLottie ? (
                                  <LottiePlayer url={imgUrl} width={48} height={48} />
                                ) : (
                                  <img
                                    src={imgUrl}
                                    alt={item.name}
                                    width="48"
                                    height="48"
                                    style={{ objectFit: "contain", borderRadius: 8 }}
                                  />
                                )
                              ) : (
                                <span style={{ fontSize: 32, lineHeight: 1 }}>
                                  {item.character || "😊"}
                                </span>
                              )}
                            </div>
                          </td>
                          <td className="text-start">
                            <strong>{item.name}</strong>
                            <div className="text-muted" style={{ fontSize: 12 }}>
                              <code>{item.key}</code>
                            </div>
                          </td>
                          <td>
                            <span className="badge badge-dark text-capitalize">
                              {item.category}
                            </span>
                          </td>
                          <td>
                            <div className="d-flex flex-wrap justify-content-center gap-1">
                              <span className={`badge ${item.isFree !== false ? "badge-success" : "badge-warning"}`}>
                                {item.isFree !== false ? "FREE" : `${item.coin || 0} Coins`}
                              </span>
                              <span className="badge badge-primary">
                                Lv. {item.unlockLevel || 1}+
                              </span>
                              {Number(item.minVipLevel || 0) > 0 && (
                                <span className="badge badge-danger">
                                  VIP {item.minVipLevel}+
                                </span>
                              )}
                            </div>
                          </td>
                          <td>
                            <button
                              type="button"
                              className={`btn btn-sm ${
                                item.isActive !== false ? "btn-success" : "btn-secondary"
                              }`}
                              onClick={() => handleToggleActive(item)}
                            >
                              {item.isActive !== false ? "Active" : "Hidden"}
                            </button>
                          </td>
                          <td>
                            {item.updatedAt
                              ? dayjs(item.updatedAt).format("DD MMM YYYY")
                              : "-"}
                          </td>
                          <td>
                            <button
                              type="button"
                              className="btn btn-sm btn-primary me-1"
                              onClick={openEmojiPreview}
                              title="Preview Animation"
                            >
                              <i className="fa-solid fa-play"></i>
                            </button>
                            <button
                              type="button"
                              className="btn btn-sm btn-info me-1"
                              onClick={() => openEdit(item)}
                            >
                              Edit
                            </button>
                            <button
                              type="button"
                              className="btn btn-sm btn-danger"
                              onClick={() => handleDelete(item._id)}
                            >
                              Delete
                            </button>
                          </td>
                        </tr>
                      );
                    })
                  ) : (
                    <tr>
                      <td colSpan="7" className="text-center py-4">
                        No emojis found.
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
                      <h2 className="text-theme m0">
                        {form._id ? "Edit Emoji & Requirements" : "Add New Emoji"}
                      </h2>
                    </div>
                    <div
                      className="closeBtn boxCenter"
                      onClick={() => setDialogOpen(false)}
                    >
                      <i className="fa-solid fa-xmark-lg"></i>
                    </div>
                  </div>
                  <div className="row align-items-start formBody">
                    <div className="col-md-4 col-12 mb-2">
                      <label>Emoji Character</label>
                      <input
                        type="text"
                        className="form-control"
                        placeholder="😍"
                        value={form.character}
                        onChange={(e) =>
                          setForm({ ...form, character: e.target.value })
                        }
                      />
                    </div>
                    <div className="col-md-8 col-12 mb-2">
                      <label>Display Name</label>
                      <input
                        type="text"
                        className="form-control"
                        placeholder="e.g. Heart Eyes"
                        value={form.name}
                        onChange={(e) =>
                          setForm({ ...form, name: e.target.value })
                        }
                      />
                    </div>

                    <div className="col-12 mb-2">
                      <small className="text-muted d-block mb-1">Quick Pick:</small>
                      <div className="d-flex flex-wrap gap-1">
                        {QUICK_EMOJIS.map((em) => (
                          <button
                            key={em}
                            type="button"
                            className="btn btn-sm btn-outline-secondary"
                            style={{ fontSize: 18, padding: "2px 8px" }}
                            onClick={() => setForm({ ...form, character: em })}
                          >
                            {em}
                          </button>
                        ))}
                      </div>
                    </div>

                    <div className="col-md-4 col-12 mb-2">
                      <label>Category</label>
                      <select
                        className="form-control"
                        value={form.category}
                        onChange={(e) =>
                          setForm({ ...form, category: e.target.value })
                        }
                      >
                        {EMOJI_CATEGORIES.filter((c) => c.value !== "all").map((c) => (
                          <option key={c.value} value={c.value}>
                            {c.label}
                          </option>
                        ))}
                      </select>
                    </div>
                    <div className="col-md-4 col-6 mb-2">
                      <label>Min User Level</label>
                      <input
                        type="number"
                        min="1"
                        className="form-control"
                        value={form.unlockLevel}
                        onChange={(e) =>
                          setForm({ ...form, unlockLevel: e.target.value })
                        }
                      />
                    </div>
                    <div className="col-md-4 col-6 mb-2">
                      <label>Min VIP Level (0 = Any)</label>
                      <input
                        type="number"
                        min="0"
                        className="form-control"
                        value={form.minVipLevel}
                        onChange={(e) =>
                          setForm({ ...form, minVipLevel: e.target.value })
                        }
                      />
                    </div>

                    <div className="col-md-4 col-6 mb-2 d-flex align-items-end pb-2">
                      <div className="form-check">
                        <input
                          id="emoji-free-check"
                          type="checkbox"
                          className="form-check-input"
                          checked={form.isFree}
                          onChange={(e) =>
                            setForm({
                              ...form,
                              isFree: e.target.checked,
                              coin: e.target.checked ? "0" : form.coin,
                            })
                          }
                        />
                        <label htmlFor="emoji-free-check" className="form-check-label">
                          Free for Users
                        </label>
                      </div>
                    </div>
                    <div className="col-md-4 col-6 mb-2">
                      <label>Coins (if paid)</label>
                      <input
                        type="number"
                        min="0"
                        disabled={form.isFree}
                        className="form-control"
                        value={form.isFree ? "0" : form.coin}
                        onChange={(e) => setForm({ ...form, coin: e.target.value })}
                      />
                    </div>
                    <div className="col-md-4 col-6 mb-2">
                      <label>Sort Order</label>
                      <input
                        type="number"
                        className="form-control"
                        value={form.sortOrder}
                        onChange={(e) =>
                          setForm({ ...form, sortOrder: e.target.value })
                        }
                      />
                    </div>

                    <div className="col-12 mt-2">
                      <label>Custom Sticker / GIF / Lottie JSON (Optional)</label>
                      <div className="d-flex align-items-center">
                        <input
                          type="file"
                          accept="image/*,.json,application/json"
                          className="form-control"
                          onChange={handleFileChange}
                        />
                        {imagePreview && (
                          <div className="ms-3 d-flex align-items-center gap-2">
                            {lottieData ? (
                              <LottiePlayer animationData={lottieData} width={52} height={52} />
                            ) : imagePreview === "lottie" || /\.json(\?|$)/i.test(imagePreview) ? (
                              <LottiePlayer url={imagePreview === "lottie" ? "" : imagePreview} width={52} height={52} />
                            ) : (
                              <img
                                src={imagePreview}
                                alt="Preview"
                                width="48"
                                height="48"
                                style={{ borderRadius: 8, objectFit: "contain" }}
                              />
                            )}
                            <button
                              type="button"
                              className="btn btn-sm btn-outline-danger"
                              onClick={() => {
                                setImageFile(null);
                                setImagePreview("");
                                setLottieData(null);
                                setForm((prev) => ({ ...prev, clearImage: true }));
                              }}
                            >
                              <i className="fa-solid fa-trash"></i>
                            </button>
                          </div>
                        )}
                      </div>
                    </div>

                    <div className="col-12 mt-3">
                      <div className="form-check">
                        <input
                          id="emoji-active-check"
                          type="checkbox"
                          className="form-check-input"
                          checked={form.isActive}
                          onChange={(e) =>
                            setForm({ ...form, isActive: e.target.checked })
                          }
                        />
                        <label htmlFor="emoji-active-check" className="form-check-label">
                          Active (Visible in Rooms)
                        </label>
                      </div>
                    </div>

                    <div className="col-12 mt-4 d-flex justify-content-end">
                      <button
                        type="button"
                        className="btn btn-secondary me-2"
                        onClick={() => setDialogOpen(false)}
                      >
                        Close
                      </button>
                      <button
                        type="button"
                        className="btn btn-primary"
                        disabled={saving}
                        onClick={handleSubmit}
                      >
                        {saving ? "Saving..." : form._id ? "Save Changes" : "Create Emoji"}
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

export default Emojis;
