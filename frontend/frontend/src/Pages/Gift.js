import React, { useEffect, useState } from "react";
import { connect, useDispatch, useSelector } from "react-redux";
import { Link } from "react-router-dom";
import dayjs from "dayjs";
import {
  getGift,
  seedGifts,
  createGift,
  updateGift,
  deleteGift,
} from "../store/Gift/gift.action";
import { warning } from "../util/Alert";
import { baseURL } from "../util/config";
import { setToast } from "../util/toast";
import {
  GiftFxStage,
  AssetPreviewModal,
} from "../Components/common/AssetAnimationPreview";

const GIFT_CATEGORIES = [
  { value: "all", label: "All Categories" },
  { value: "gift", label: "Gift (Main)" },
  { value: "activity", label: "Activity" },
  { value: "intimacy", label: "Intimacy" },
  { value: "playful", label: "Playful" },
];

const ANIMATION_STYLES = [
  { value: "pulse_aura", label: "Pulse Aura" },
  { value: "confetti_burst", label: "Confetti Burst" },
  { value: "fireworks", label: "Fireworks" },
  { value: "heart_shower", label: "Heart Shower" },
  { value: "rocket_launch", label: "Rocket Launch" },
  { value: "golden_glow", label: "Golden Glow" },
];

const INITIAL_FORM = {
  _id: "",
  name: "",
  badge: "",
  category: "gift",
  coin: "",
  isFree: false,
  unlockLevel: "1",
  platFormType: "2",
  animationStyle: "pulse_aura",
  sortOrder: "0",
  isActive: true,
  clearAnimation: false,
};

const resolveMediaUrl = (pathStr) => {
  if (!pathStr) return "";
  const raw = String(pathStr).trim().replace(/\\/g, "/");
  if (!raw) return "";
  if (raw.startsWith("http://") || raw.startsWith("https://")) return raw;
  const root = baseURL.endsWith("/") ? baseURL : `${baseURL}/`;
  return root + raw.replace(/^\/+/, "");
};

const Gift = (props) => {
  const { gift } = useSelector((state) => state.gift);
  const dispatch = useDispatch();

  const [filterCat, setFilterCat] = useState("all");
  const [filterStatus, setFilterStatus] = useState("all");
  const [searchQuery, setSearchQuery] = useState("");
  const [filterAnimOnly, setFilterAnimOnly] = useState(false);
  const [giftCounts, setGiftCounts] = useState({ total: 0, active: 0, inactive: 0 });
  const [loading, setLoading] = useState(false);
  const [dialogOpen, setDialogOpen] = useState(false);
  const [saving, setSaving] = useState(false);

  const [form, setForm] = useState(INITIAL_FORM);
  const [imageFile, setImageFile] = useState(null);
  const [imagePreview, setImagePreview] = useState("");
  const [animFile, setAnimFile] = useState(null);
  const [animPreview, setAnimPreview] = useState("");
  const [animPreviewType, setAnimPreviewType] = useState("none");
  const [animLottieData, setAnimLottieData] = useState(null);
  const [previewModal, setPreviewModal] = useState(null);

  const loadGifts = async (
    cat = filterCat,
    statusVal = filterStatus,
    searchVal = searchQuery,
    animOnlyVal = filterAnimOnly
  ) => {
    setLoading(true);
    try {
      const res = await dispatch(
        getGift(cat, {
          status: statusVal,
          search: searchVal,
          hasAnimation: animOnlyVal ? "true" : "",
        })
      );
      if (res && res.counts) {
        setGiftCounts(res.counts);
      }
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    const timer = setTimeout(() => {
      loadGifts(filterCat, filterStatus, searchQuery, filterAnimOnly);
    }, searchQuery ? 250 : 0);
    return () => clearTimeout(timer);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [filterCat, filterStatus, searchQuery, filterAnimOnly]);

  const openCreate = () => {
    setForm({
      ...INITIAL_FORM,
      category: filterCat !== "all" ? filterCat : "gift",
    });
    setImageFile(null);
    setImagePreview("");
    setAnimFile(null);
    setAnimPreview("");
    setAnimPreviewType("none");
    setAnimLottieData(null);
    setDialogOpen(true);
  };

  const openEdit = (item) => {
    setForm({
      _id: item._id,
      name: item.name || "",
      badge: item.badge || "",
      category: item.category || "gift",
      coin: item.coin !== undefined ? String(item.coin) : "",
      isFree: Boolean(item.isFree) || Number(item.coin) === 0,
      unlockLevel: String(item.unlockLevel || 1),
      platFormType:
        item.platFormType !== undefined ? String(item.platFormType) : "2",
      animationStyle: item.animationStyle || "pulse_aura",
      sortOrder: String(item.sortOrder || 0),
      isActive: item.isActive !== false,
      clearAnimation: false,
    });
    setImageFile(null);
    setImagePreview(resolveMediaUrl(item.image));
    setAnimFile(null);
    const animUrl = resolveMediaUrl(item.animation);
    setAnimPreview(animUrl);
    setAnimPreviewType(item.animation ? item.animationType || "image" : "none");
    setAnimLottieData(null);
    setDialogOpen(true);
  };

  const handleImageChange = (e) => {
    const f = e.target.files && e.target.files[0];
    if (!f) return;
    setImageFile(f);
    setImagePreview(URL.createObjectURL(f));
  };

  const handleAnimChange = (e) => {
    const f = e.target.files && e.target.files[0];
    if (!f) return;
    setAnimFile(f);
    setAnimLottieData(null);
    setForm((prev) => ({ ...prev, clearAnimation: false }));
    const lower = (f.name || "").toLowerCase();
    if (lower.endsWith(".json")) {
      setAnimPreviewType("lottie");
      setAnimPreview(f.name);
      const reader = new FileReader();
      reader.onload = () => {
        try {
          setAnimLottieData(JSON.parse(reader.result));
        } catch (_) {}
      };
      reader.readAsText(f);
    } else if (lower.endsWith(".mp4") || lower.endsWith(".webm") || lower.endsWith(".mov")) {
      setAnimPreviewType("video");
      setAnimPreview(URL.createObjectURL(f));
    } else if (lower.endsWith(".gif")) {
      setAnimPreviewType("gif");
      setAnimPreview(URL.createObjectURL(f));
    } else {
      setAnimPreviewType("image");
      setAnimPreview(URL.createObjectURL(f));
    }
  };

  const handleClearAnimation = () => {
    setAnimFile(null);
    setAnimPreview("");
    setAnimPreviewType("none");
    setAnimLottieData(null);
    setForm((prev) => ({ ...prev, clearAnimation: true }));
  };

  const handleSubmit = async () => {
    if (!form.name.trim()) {
      setToast("error", "Gift name is required");
      return;
    }
    if (!form.isFree && (!form.coin || Number(form.coin) < 0)) {
      setToast("error", "Valid diamond / coin price is required (or mark Free)");
      return;
    }
    if (!form._id && !imageFile) {
      setToast("error", "Please upload a gift icon / image");
      return;
    }

    setSaving(true);
    try {
      const fd = new FormData();
      fd.append("name", form.name.trim());
      fd.append("badge", form.badge.trim().toUpperCase());
      fd.append("category", form.category);
      fd.append("isFree", String(form.isFree));
      fd.append("coin", form.isFree ? "0" : String(form.coin || 0));
      fd.append("unlockLevel", String(form.unlockLevel || "1"));
      fd.append("platFormType", String(form.platFormType));
      fd.append("animationStyle", form.animationStyle);
      fd.append("sortOrder", String(form.sortOrder || "0"));
      fd.append("isActive", String(form.isActive));
      if (form.clearAnimation) {
        fd.append("clearAnimation", "true");
      }
      if (imageFile) fd.append("image", imageFile);
      if (animFile) fd.append("animation", animFile);

      const res = form._id
        ? await dispatch(updateGift(form._id, fd))
        : await dispatch(createGift(fd));

      if (res && res.status) {
        setDialogOpen(false);
        await loadGifts(filterCat);
      }
    } finally {
      setSaving(false);
    }
  };

  const handleToggleActive = async (item) => {
    const fd = new FormData();
    fd.append("isActive", String(!(item.isActive !== false)));
    const res = await dispatch(updateGift(item._id, fd));
    if (res && res.status) {
      await loadGifts(filterCat);
    }
  };

  const handleDelete = async (id) => {
    const result = await warning("Delete Gift");
    if (result && result.isConfirmed) {
      await dispatch(deleteGift(id));
      await loadGifts(filterCat);
    }
  };

  const handleSyncAppGifts = async () => {
    setLoading(true);
    try {
      await dispatch(seedGifts());
      await loadGifts(filterCat);
    } finally {
      setLoading(false);
    }
  };

  const styleLabel = (val) => {
    const found = ANIMATION_STYLES.find((s) => s.value === val);
    return found ? found.label : "Pulse Aura";
  };

  const items = Array.isArray(gift) ? gift : [];

  return (
    <>
      <div className="row py-2 align-items-center">
        <div className="col-xl-6 col-md-6 col-sm-12 col-12">
          <h4 className="table_title">Gifts &amp; Animations</h4>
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
                <a href="#gifts" onClick={(e) => e.preventDefault()}>
                  Gift Catalog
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
            placeholder="Search name, key, badge, price..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
          />
        </div>
        <div className="col-lg-2 col-md-3 col-6">
          <select
            className="form-control"
            value={filterCat}
            onChange={(e) => setFilterCat(e.target.value)}
          >
            {GIFT_CATEGORIES.map((c) => (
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
            <option value="all">All Status ({giftCounts.total})</option>
            <option value="active">Active ({giftCounts.active})</option>
            <option value="inactive">Inactive ({giftCounts.inactive})</option>
          </select>
        </div>
        <div className="col-lg-5 col-12 d-flex flex-wrap justify-content-lg-end align-items-center gap-2">
          <button
            type="button"
            className={`btn btn-sm ${filterAnimOnly ? "btn-info text-white" : "btn-outline-info"}`}
            onClick={() => setFilterAnimOnly((v) => !v)}
          >
            <i className="fa-solid fa-film me-1"></i>
            {filterAnimOnly ? "Animated Only" : "Has Animation"}
          </button>
          <button
            className="btn btn-outline-secondary"
            onClick={handleSyncAppGifts}
            disabled={loading}
          >
            <i className="fa-solid fa-rotate me-1"></i> Sync App Gifts
          </button>
          <button className="btn btn-primary" onClick={openCreate}>
            <i className="fa-solid fa-plus me-1"></i> New Gift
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
                    <th>Icon</th>
                    <th>Animation</th>
                    <th>Name &amp; Badge</th>
                    <th>Category</th>
                    <th>Price &amp; Level</th>
                    <th>Platform</th>
                    <th>Status</th>
                    <th>Updated</th>
                    <th>Action</th>
                  </tr>
                </thead>
                <tbody>
                  {loading ? (
                    <tr>
                      <td colSpan="9" className="text-center py-4">
                        Loading gifts...
                      </td>
                    </tr>
                  ) : items.length > 0 ? (
                    items.map((item) => {
                      const imgUrl = resolveMediaUrl(item.image);
                      const animUrl = resolveMediaUrl(item.animation);
                      const aType = item.animationType || "none";
                      const openGiftPreview = () =>
                        setPreviewModal({
                          title: item.name || `Gift ${item.coin}`,
                          subtitle: `${item.category || "gift"} • ${styleLabel(item.animationStyle)}`,
                          category: "gift",
                          imageUrl: imgUrl,
                          animationUrl: animUrl,
                          animationType: aType,
                          animationStyle: item.animationStyle || "pulse_aura",
                          metaPills: [
                            item.isFree || Number(item.coin || 0) === 0 ? "FREE" : `${Number(item.coin || 0).toLocaleString()} Coins`,
                            `Unlock Lv.${item.unlockLevel || 1}+`,
                            styleLabel(item.animationStyle),
                          ],
                        });

                      return (
                        <tr key={item._id} className="text-center">
                          <td>
                            {imgUrl ? (
                              <img
                                src={imgUrl}
                                alt={item.name || "Gift"}
                                width="56"
                                height="56"
                                onClick={openGiftPreview}
                                style={{
                                  objectFit: "cover",
                                  borderRadius: 10,
                                  border: "1px solid #e0e0e0",
                                  cursor: "pointer",
                                }}
                              />
                            ) : (
                              <span className="text-muted">No image</span>
                            )}
                          </td>
                          <td>
                            <div className="d-flex flex-column align-items-center gap-1">
                              <GiftFxStage
                                imageUrl={imgUrl}
                                animationUrl={animUrl}
                                animationType={aType}
                                animationStyle={item.animationStyle || "pulse_aura"}
                                name={item.name || "Gift"}
                                size={62}
                                onClick={openGiftPreview}
                              />
                              <small className="text-muted" style={{ fontSize: 10 }}>
                                {animUrl ? `${aType.toUpperCase()} + ` : ""}
                                {styleLabel(item.animationStyle)}
                              </small>
                            </div>
                          </td>
                          <td className="text-start">
                            <strong>{item.name || `Gift ${item.coin}`}</strong>
                            {item.badge && (
                              <span className="badge badge-primary ms-2">
                                {item.badge}
                              </span>
                            )}
                            {item.key && (
                              <div
                                className="text-muted"
                                style={{ fontSize: 12 }}
                              >
                                <code>{item.key}</code>
                              </div>
                            )}
                          </td>
                          <td>
                            <span className="badge badge-dark text-capitalize">
                              {item.category || "gift"}
                            </span>
                          </td>
                          <td>
                            <div className="d-flex flex-column align-items-center gap-1">
                              {item.isFree || Number(item.coin || 0) === 0 ? (
                                <span className="badge badge-success">FREE</span>
                              ) : (
                                <strong>{Number(item.coin || 0).toLocaleString()}</strong>
                              )}
                              <span className="badge badge-primary">
                                Lv. {item.unlockLevel || 1}+
                              </span>
                            </div>
                          </td>
                          <td>
                            {item.platFormType === 0 && "Android"}
                            {item.platFormType === 1 && "iOS"}
                            {(item.platFormType === 2 ||
                              item.platFormType === undefined) &&
                              "Both"}
                          </td>
                          <td>
                            <button
                              type="button"
                              className={`btn btn-sm ${
                                item.isActive !== false
                                  ? "btn-success"
                                  : "btn-secondary"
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
                              onClick={openGiftPreview}
                              title="Play Live Room Animation Preview"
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
                      <td colSpan="9" className="text-center py-4">
                        No gifts found. Click <strong>Sync App Gifts</strong> or{" "}
                        <strong>New Gift</strong> to populate.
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
                        {form._id ? "Edit Gift & Animation" : "Add New Gift"}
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
                    <div className="col-md-7 col-12 mb-2">
                      <label>Gift Name</label>
                      <input
                        type="text"
                        className="form-control"
                        placeholder="e.g. Emerald Box"
                        value={form.name}
                        onChange={(e) =>
                          setForm({ ...form, name: e.target.value })
                        }
                      />
                    </div>
                    <div className="col-md-5 col-12 mb-2">
                      <label>Badge Tag (optional)</label>
                      <input
                        type="text"
                        className="form-control"
                        placeholder="HOT / VIP / MYTHIC / LOVE"
                        value={form.badge}
                        onChange={(e) =>
                          setForm({ ...form, badge: e.target.value })
                        }
                      />
                    </div>

                    <div className="col-md-4 col-12 mb-2">
                      <label>Category Tab</label>
                      <select
                        className="form-control"
                        value={form.category}
                        onChange={(e) =>
                          setForm({ ...form, category: e.target.value })
                        }
                      >
                        {GIFT_CATEGORIES.filter((c) => c.value !== "all").map(
                          (c) => (
                            <option key={c.value} value={c.value}>
                              {c.label}
                            </option>
                          )
                        )}
                      </select>
                    </div>
                    <div className="col-md-4 col-12 mb-2">
                      <label>Diamonds / Coins</label>
                      <input
                        type="number"
                        disabled={form.isFree}
                        className="form-control"
                        placeholder="e.g. 14777"
                        value={form.isFree ? "0" : form.coin}
                        onChange={(e) =>
                          setForm({ ...form, coin: e.target.value })
                        }
                      />
                    </div>
                    <div className="col-md-4 col-12 mb-2">
                      <label>Platform</label>
                      <select
                        className="form-control"
                        value={form.platFormType}
                        onChange={(e) =>
                          setForm({ ...form, platFormType: e.target.value })
                        }
                      >
                        <option value="2">Both (Android &amp; iOS)</option>
                        <option value="0">Android</option>
                        <option value="1">iOS</option>
                      </select>
                    </div>

                    <div className="col-md-4 col-12 mb-2">
                      <label>Built-in Animation Effect</label>
                      <select
                        className="form-control"
                        value={form.animationStyle}
                        onChange={(e) =>
                          setForm({ ...form, animationStyle: e.target.value })
                        }
                      >
                        {ANIMATION_STYLES.map((s) => (
                          <option key={s.value} value={s.value}>
                            {s.label}
                          </option>
                        ))}
                      </select>
                    </div>
                    <div className="col-md-3 col-6 mb-2">
                      <label>Unlock Level</label>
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
                    <div className="col-md-2 col-6 mb-2">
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
                    <div className="col-md-3 col-12 mb-2 d-flex align-items-end gap-3 pb-2">
                      <div className="form-check">
                        <input
                          id="gift-free-check"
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
                        <label
                          htmlFor="gift-free-check"
                          className="form-check-label"
                        >
                          Free Gift
                        </label>
                      </div>
                      <div className="form-check">
                        <input
                          id="gift-active-check"
                          type="checkbox"
                          className="form-check-input"
                          checked={form.isActive}
                          onChange={(e) =>
                            setForm({ ...form, isActive: e.target.checked })
                          }
                        />
                        <label
                          htmlFor="gift-active-check"
                          className="form-check-label"
                        >
                          Active
                        </label>
                      </div>
                    </div>

                    <div className="col-12 mt-2">
                      <label>
                        Gift Icon / Thumbnail (PNG / JPG / WebP / GIF)
                      </label>
                      <div className="d-flex align-items-center">
                        <input
                          type="file"
                          accept="image/*"
                          className="form-control"
                          onChange={handleImageChange}
                        />
                        {imagePreview && (
                          <img
                            src={imagePreview}
                            alt="Gift Icon Preview"
                            className="ms-3"
                            width="64"
                            height="64"
                            style={{
                              borderRadius: 10,
                              objectFit: "cover",
                              border: "1px solid #ddd",
                            }}
                          />
                        )}
                      </div>
                    </div>

                    <div className="col-12 mt-3">
                      <label>
                        Gift Animation File (Optional: GIF / WebP / Lottie .json /
                        MP4 / WebM)
                      </label>
                      <div className="d-flex align-items-center">
                        <input
                          type="file"
                          accept="image/gif,image/webp,image/png,video/*,.json,application/json"
                          className="form-control"
                          onChange={handleAnimChange}
                        />
                        <div className="ms-3 d-flex align-items-center gap-2">
                          <GiftFxStage
                            imageUrl={imagePreview}
                            animationUrl={animPreview}
                            animationType={animPreviewType}
                            animationStyle={form.animationStyle}
                            animationData={animLottieData}
                            name={form.name || "Gift Preview"}
                            size={76}
                          />
                          {animPreview && (
                            <button
                              type="button"
                              className="btn btn-sm btn-outline-danger"
                              onClick={handleClearAnimation}
                              title="Remove Animation File"
                            >
                              <i className="fa-solid fa-trash"></i>
                            </button>
                          )}
                        </div>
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
                        {saving ? "Saving..." : form._id ? "Save Changes" : "Create Gift"}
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

export default connect(null, {
  getGift,
  seedGifts,
  createGift,
  updateGift,
  deleteGift,
})(Gift);
