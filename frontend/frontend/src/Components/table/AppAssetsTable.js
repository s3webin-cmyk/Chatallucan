import React, { useEffect, useState } from "react";
import axios from "axios";
import dayjs from "dayjs";
import { Link } from "react-router-dom";
import { warning } from "../../util/Alert";
import { setToast } from "../../util/toast";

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

const INITIAL_FORM = {
  _id: "",
  category: "frame",
  key: "",
  name: "",
  description: "",
  price: "",
  vipRequirement: "",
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
  const [loading, setLoading] = useState(false);
  const [dialogOpen, setDialogOpen] = useState(false);
  const [form, setForm] = useState(INITIAL_FORM);
  const [file, setFile] = useState(null);
  const [previewUrl, setPreviewUrl] = useState("");
  const [saving, setSaving] = useState(false);

  const fetchAssets = (cat = filterCat) => {
    setLoading(true);
    const params = new URLSearchParams({ includeInactive: "true" });
    if (cat && cat !== "all") params.set("category", cat);
    axios
      .get(`/appAssets?${params.toString()}`)
      .then((res) => {
        if (res.data && res.data.status) {
          setAssets(res.data.assets || []);
        }
      })
      .catch((err) => {
        console.error(err);
        setToast("error", "Failed to load assets");
      })
      .finally(() => setLoading(false));
  };

  useEffect(() => {
    fetchAssets(filterCat);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [filterCat]);

  const openCreate = () => {
    setForm({
      ...INITIAL_FORM,
      category: filterCat !== "all" ? filterCat : "frame",
    });
    setFile(null);
    setPreviewUrl("");
    setDialogOpen(true);
  };

  const openEdit = (item) => {
    const m = item.meta || {};
    setForm({
      _id: item._id,
      category: item.category || "frame",
      key: item.key || "",
      name: item.name || "",
      description: item.description || "",
      price: m.price !== undefined ? String(m.price) : "",
      vipRequirement: m.vipRequirement !== undefined ? String(m.vipRequirement) : "",
      subCategory: m.subCategory || "",
      primaryColor: m.primaryColor || "0xFFFFD700",
      secondaryColor: m.secondaryColor || "0xFFFFA000",
      unlockHint: m.unlockHint || "",
      sortOrder: String(item.sortOrder || 0),
      isActive: item.isActive !== false,
    });
    setFile(null);
    setPreviewUrl(item.url || "");
    setDialogOpen(true);
  };

  const handleFileChange = (e) => {
    const f = e.target.files && e.target.files[0];
    if (!f) return;
    setFile(f);
    if (f.type.startsWith("image/")) {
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
      if (form.price !== "") fd.append("price", form.price);
      if (form.vipRequirement !== "") fd.append("vipRequirement", form.vipRequirement);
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

      <div className="row mb-3 align-items-center">
        <div className="col-md-5 col-12 mb-2">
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
        <div className="col-md-7 col-12 text-end">
          <button className="btn btn-outline-secondary me-2 mb-2" onClick={handleSeedDefaults}>
            Sync Built-in Defaults
          </button>
          <button className="btn btn-primary mb-2" onClick={openCreate}>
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
                      const isVideo = /\.(mp4|webm|mov)$/i.test(url);
                      const isJson = /\.json$/i.test(url);
                      return (
                        <tr key={item._id} className="text-center">
                          <td>
                            {isVideo ? (
                              <video src={url} width="56" height="56" muted loop autoPlay style={{ objectFit: "cover", borderRadius: 8 }} />
                            ) : isJson ? (
                              <span className="badge badge-info">JSON Lottie</span>
                            ) : url ? (
                              <img src={url} alt={item.name} width="56" height="56" style={{ objectFit: "contain", borderRadius: 8 }} />
                            ) : (
                              <span className="text-muted">Paint Only</span>
                            )}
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
                            {item.meta && item.meta.price ? `${item.meta.price} Coins` : "Free / Default"}
                            {item.meta && item.meta.vipRequirement > 0 ? ` • VIP ${item.meta.vipRequirement}+` : ""}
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
                      <label>Coin Price</label>
                      <input
                        type="number"
                        className="form-control"
                        value={form.price}
                        onChange={(e) => setForm({ ...form, price: e.target.value })}
                      />
                    </div>
                    <div className="col-md-4 col-12 mb-2">
                      <label>Min VIP Level</label>
                      <input
                        type="number"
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
                          accept="image/*,video/*,.json"
                          className="form-control"
                          onChange={handleFileChange}
                        />
                        {previewUrl && (
                          <img
                            src={previewUrl}
                            alt="Preview"
                            className="ms-3"
                            width="72"
                            height="72"
                            style={{ borderRadius: 8, objectFit: "contain" }}
                          />
                        )}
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
    </>
  );
};

export default AppAssetsTable;
