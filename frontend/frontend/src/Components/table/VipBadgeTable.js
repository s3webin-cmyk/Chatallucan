import React, { useEffect, useState } from "react";
import axios from "axios";
import dayjs from "dayjs";
import { Link } from "react-router-dom";
import { warning } from "../../util/Alert";
import { setToast } from "../../util/toast";
import { baseURL } from "../../util/config";
import {
    LottiePlayer,
    AssetPreviewModal,
} from "../common/AssetAnimationPreview";

const resolveBadgeUrl = (p) => {
    if (!p) return "";
    const raw = String(p).trim().replace(/\\/g, "/");
    if (!raw) return "";
    if (raw.startsWith("http://") || raw.startsWith("https://")) return raw;
    const root = baseURL.endsWith("/") ? baseURL : `${baseURL}/`;
    return root + raw.replace(/^\/+/, "");
};

const VipBadgeTable = () => {
    const [data, setData] = useState([]);
    const [isDialogOpen, setIsDialogOpen] = useState(false);
    const [level, setLevel] = useState("");
    const [image, setImage] = useState(null);
    const [imagePath, setImagePath] = useState("");
    const [lottieData, setLottieData] = useState(null);
    const [previewModal, setPreviewModal] = useState(null);

    useEffect(() => {
        fetchBadges();
    }, []);

    const fetchBadges = () => {
        axios.get("/vipBadge")
            .then((res) => {
                if (res.data.status) {
                    setData(res.data.badges);
                }
            })
            .catch((err) => console.log(err));
    };

    const handleRemove = async (badgeId) => {
        const result = await warning("Delete VIP Badge");
        if (result.isConfirmed) {
            axios.delete(`/vipBadge/delete?badgeId=${badgeId}`)
                .then((res) => {
                    if (res.data.status) {
                        setToast("success", "VIP Badge deleted");
                        fetchBadges();
                    } else {
                        setToast("error", res.data.message);
                    }
                })
                .catch((err) => console.log(err));
        }
    };

    const handleImage = (e) => {
        const f = e.target.files && e.target.files[0];
        if (!f) return;
        setImage(f);
        setLottieData(null);
        if ((f.name || "").toLowerCase().endsWith(".json")) {
            setImagePath("lottie");
            const reader = new FileReader();
            reader.onload = () => {
                try {
                    setLottieData(JSON.parse(reader.result));
                } catch (_) {}
            };
            reader.readAsText(f);
        } else {
            setImagePath(URL.createObjectURL(f));
        }
    };

    const handleSubmit = () => {
        if (!level || !image) {
            setToast("error", "Level and Image are required");
            return;
        }

        const formData = new FormData();
        formData.append("level", level);
        formData.append("image", image);

        axios.post("/vipBadge/create", formData)
            .then((res) => {
                if (res.data.status) {
                    setToast("success", "VIP Badge Created!");
                    setIsDialogOpen(false);
                    setLevel("");
                    setImage(null);
                    setImagePath("");
                    fetchBadges();
                } else {
                    setToast("error", res.data.message);
                }
            })
            .catch((err) => {
                console.log(err);
                setToast("error", "Server Error");
            });
    };

    return (
        <>
            <div className="row py-2 align-items-center">
                <div className="col-xl-6 col-md-6 col-sm-12 col-12">
                    <h4 className="table_title">VIP Badges Management</h4>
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
                                <a href={() => false}> VIP Badges </a>
                            </li>
                        </ul>
                    </div>
                </div>
            </div>

            <div className="row">
                <div className="col-12">
                    <button className="btn btn-primary float-right mb-3" onClick={() => setIsDialogOpen(true)}>
                        <i className="fa-solid fa-plus me-1"></i> Add VIP Badge
                    </button>
                </div>
            </div>

            <div className="row layout-top-spacing">
                <div id="tableDropdown" className="col-lg-12 col-12">
                    <div className="widget-content widget-content-area">
                        <div className="table-responsive">
                            <table className="table table-striped">
                                <thead>
                                    <tr className="text-center">
                                        <th>Level</th>
                                        <th>Image</th>
                                        <th>Added At</th>
                                        <th>Action</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {data.length > 0 ? (
                                        data.map((item, i) => {
                                            const badgeUrl = resolveBadgeUrl(item.image);
                                            const isLottie = /\.json(\?|$)/i.test(badgeUrl);
                                            const openPreview = () =>
                                                setPreviewModal({
                                                    title: `VIP ${item.level} Badge`,
                                                    subtitle: "VIP Privilege Badge",
                                                    category: "vip_badge",
                                                    imageUrl: badgeUrl,
                                                    animationUrl: isLottie ? badgeUrl : "",
                                                    animationType: isLottie ? "lottie" : "image",
                                                    metaPills: [`VIP Level ${item.level}`],
                                                });
                                            return (
                                            <tr key={i} className="text-center">
                                                <td><span className="badge badge-dark">Level {item.level}</span></td>
                                                <td>
                                                    <div onClick={openPreview} style={{ cursor: "pointer", display: "inline-flex" }} title="Click to preview animation">
                                                        {isLottie ? (
                                                            <LottiePlayer url={badgeUrl} width={54} height={54} />
                                                        ) : (
                                                            <img src={badgeUrl} alt="badge" width="54" height="54" style={{objectFit: "contain"}}/>
                                                        )}
                                                    </div>
                                                </td>
                                                <td>{dayjs(item.createdAt).format("DD MMM YYYY")}</td>
                                                <td>
                                                    <button
                                                        type="button"
                                                        className="btn btn-sm btn-primary me-1"
                                                        onClick={openPreview}
                                                        title="Preview Animation"
                                                    >
                                                        <i className="fa-solid fa-play"></i>
                                                    </button>
                                                    <button
                                                        className="btn btn-sm btn-danger"
                                                        onClick={() => handleRemove(item._id)}
                                                    >
                                                        Delete
                                                    </button>
                                                </td>
                                            </tr>
                                        );})
                                    ) : (
                                        <tr>
                                            <td colSpan="4" className="text-center">
                                                No VIP Badges Found!
                                            </td>
                                        </tr>
                                    )}
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </div>

            {isDialogOpen && (
                <div className="dialog">
                    <div className="w-100">
                        <div className="row justify-content-center">
                            <div className="col-xl-5 col-md-8 col-11">
                                <div className="mainDiaogBox">
                                    <div className="d-flex justify-content-between align-items-center formHead">
                                        <div><h2 className="text-theme m0">Add VIP Badge</h2></div>
                                        <div className="closeBtn boxCenter" onClick={() => setIsDialogOpen(false)}>
                                            <i className="fa-solid fa-xmark-lg"></i>
                                        </div>
                                    </div>
                                    <div className="row align-items-start formBody">
                                        <div className="col-12">
                                            <label>VIP Level</label>
                                            <input type="number" className="form-control" value={level} onChange={(e) => setLevel(e.target.value)} />
                                        </div>
                                        <div className="col-12 mt-3">
                                            <label>Badge Image / GIF / Lottie JSON</label>
                                            <div className="d-flex align-items-center">
                                                <div className="select_image" style={{ position: "relative", width: "100px", height: "100px", border: "1px dashed #ccc", display: "flex", justifyContent: "center", alignItems: "center" }}>
                                                    <i className="fa-solid fa-plus" style={{ fontSize: "2rem", color: "#ccc" }}></i>
                                                    <input type="file" accept="image/*,.json,application/json" className="form-control" style={{ position: "absolute", top: 0, left: 0, width: "100%", height: "100%", opacity: 0, cursor: "pointer" }} onChange={handleImage} />
                                                </div>
                                                {lottieData ? (
                                                    <div className="ms-3"><LottiePlayer animationData={lottieData} width={96} height={96} /></div>
                                                ) : imagePath && imagePath !== "lottie" ? (
                                                    <img src={imagePath} alt="Profile" className="ms-3" width="100" height="100" style={{ borderRadius: "8px", objectFit: "contain" }} />
                                                ) : null}
                                            </div>
                                        </div>
                                        <div className="col-12 mt-4 d-flex justify-content-end">
                                            <button className="btn btn-secondary me-2" onClick={() => setIsDialogOpen(false)}>Close</button>
                                            <button className="btn btn-primary" onClick={handleSubmit}>Submit</button>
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

export default VipBadgeTable;
