import React, { useEffect, useState } from "react";
import axios from "axios";
import dayjs from "dayjs";
import { Link } from "react-router-dom";
import { warning } from "../../util/Alert";
import { setToast } from "../../util/toast";

const VipBadgeTable = () => {
    const [data, setData] = useState([]);
    const [isDialogOpen, setIsDialogOpen] = useState(false);
    const [level, setLevel] = useState("");
    const [image, setImage] = useState(null);
    const [imagePath, setImagePath] = useState("");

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
        setImage(e.target.files[0]);
        setImagePath(URL.createObjectURL(e.target.files[0]));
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
                                        data.map((item, i) => (
                                            <tr key={i} className="text-center">
                                                <td><span className="badge badge-dark">Level {item.level}</span></td>
                                                <td>
                                                    <img src={item.image} alt="badge" width="50" height="50" style={{objectFit: "contain"}}/>
                                                </td>
                                                <td>{dayjs(item.createdAt).format("DD MMM YYYY")}</td>
                                                <td>
                                                    <button
                                                        className="btn btn-sm btn-danger"
                                                        onClick={() => handleRemove(item._id)}
                                                    >
                                                        Delete
                                                    </button>
                                                </td>
                                            </tr>
                                        ))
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
                                            <label>Badge Image</label>
                                            <div className="d-flex align-items-center">
                                                <div className="select_image" style={{ position: "relative", width: "100px", height: "100px", border: "1px dashed #ccc", display: "flex", justifyContent: "center", alignItems: "center" }}>
                                                    <i className="fa-solid fa-plus" style={{ fontSize: "2rem", color: "#ccc" }}></i>
                                                    <input type="file" accept="image/*" className="form-control" style={{ position: "absolute", top: 0, left: 0, width: "100%", height: "100%", opacity: 0, cursor: "pointer" }} onChange={handleImage} />
                                                </div>
                                                {imagePath && <img src={imagePath} alt="Profile" className="ms-3" width="100" height="100" style={{ borderRadius: "8px", objectFit: "contain" }} />}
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
        </>
    );
};

export default VipBadgeTable;
