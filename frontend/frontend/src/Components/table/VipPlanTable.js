import React, { useEffect, useState } from "react";
import axios from "axios";
import { Link } from "react-router-dom";
import { setToast } from "../../util/toast";
import { warning } from "../../util/Alert";
import $ from "jquery";

const VipPlanTable = () => {
    const [data, setData] = useState([]);
    
    // Form states
    const [editMode, setEditMode] = useState(false);
    const [currentId, setCurrentId] = useState("");
    const [name, setName] = useState("");
    const [coin, setCoin] = useState(0);
    const [validity, setValidity] = useState(30);
    const [description, setDescription] = useState("");
    const [isActive, setIsActive] = useState(true);

    useEffect(() => {
        fetchPlans();
    }, []);

    const fetchPlans = () => {
        axios.get("/vipPlan/all")
            .then((res) => {
                if (res.data.status) {
                    setData(res.data.plans);
                }
            })
            .catch((err) => console.log(err));
    };

    const handleOpenModal = (plan = null) => {
        if (plan) {
            setEditMode(true);
            setCurrentId(plan._id);
            setName(plan.name);
            setCoin(plan.coin);
            setValidity(plan.validity);
            setDescription(plan.description);
            setIsActive(plan.isActive);
        } else {
            setEditMode(false);
            setCurrentId("");
            setName("");
            setCoin(0);
            setValidity(30);
            setDescription("");
            setIsActive(true);
        }
        $("#vipPlanModal").modal("show");
    };

    const handleSubmit = () => {
        if (!name || coin <= 0 || validity <= 0) {
            setToast("error", "Please provide valid Plan Name, Coin cost, and Validity.");
            return;
        }

        const payload = {
            name,
            coin,
            validity,
            description,
            isActive
        };

        if (editMode) {
            axios.patch(`/vipPlan/update?planId=${currentId}`, payload)
                .then((res) => {
                    if (res.data.status) {
                        setToast("success", res.data.message);
                        fetchPlans();
                        $("#vipPlanModal").modal("hide");
                    } else {
                        setToast("error", res.data.message);
                    }
                })
                .catch((err) => console.log(err));
        } else {
            axios.post("/vipPlan/create", payload)
                .then((res) => {
                    if (res.data.status) {
                        setToast("success", res.data.message);
                        fetchPlans();
                        $("#vipPlanModal").modal("hide");
                    } else {
                        setToast("error", res.data.message);
                    }
                })
                .catch((err) => console.log(err));
        }
    };

    const handleDelete = async (planId) => {
        const result = await warning("Delete VIP Plan?");
        if (result.isConfirmed) {
            axios.delete(`/vipPlan/delete?planId=${planId}`)
                .then((res) => {
                    if (res.data.status) {
                        setToast("success", "VIP Plan deleted");
                        fetchPlans();
                    } else {
                        setToast("error", res.data.message);
                    }
                })
                .catch((err) => console.log(err));
        }
    };

    return (
        <>
            <div className="page-title">
                <div className="row">
                    <div className="col-12 col-md-6 order-md-1 order-last">
                        <h3 className="mb-3 text-white">VIP Subscription Plans</h3>
                    </div>
                    <div className="col-12 col-md-6 order-md-2 order-first">
                        <nav aria-label="breadcrumb" className="breadcrumb-header float-start float-lg-end">
                            <ol className="breadcrumb">
                                <li className="breadcrumb-item">
                                    <Link to="/admin/dashboard" className="text-danger">
                                        Dashboard
                                    </Link>
                                </li>
                                <li className="breadcrumb-item active text-white" aria-current="page">
                                    VIP Plans
                                </li>
                            </ol>
                        </nav>
                    </div>
                </div>
            </div>

            <div className="row">
                <div className="col-12">
                    <div className="card">
                        <div className="card-header d-flex justify-content-between align-items-center">
                            <h4 className="card-title">Manage Plans</h4>
                            <button className="btn btn-danger" onClick={() => handleOpenModal()}>
                                <i className="bi bi-plus"></i> New Plan
                            </button>
                        </div>
                        <div className="card-body">
                            <table className="table table-striped table-bordered text-center">
                                <thead>
                                    <tr>
                                        <th>No.</th>
                                        <th>Plan Name</th>
                                        <th>Price (Coins)</th>
                                        <th>Duration (Days)</th>
                                        <th>Status</th>
                                        <th>Action</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {data.length > 0 ? (
                                        data.map((plan, index) => (
                                            <tr key={plan._id}>
                                                <td>{index + 1}</td>
                                                <td className="fw-bold text-info">{plan.name}</td>
                                                <td className="text-warning fw-bold">{plan.coin} <i className="bi bi-coin"></i></td>
                                                <td>{plan.validity} Days</td>
                                                <td>
                                                    {plan.isActive ? (
                                                        <span className="badge bg-success">Active</span>
                                                    ) : (
                                                        <span className="badge bg-danger">Inactive</span>
                                                    )}
                                                </td>
                                                <td>
                                                    <button
                                                        className="btn btn-primary btn-sm me-2"
                                                        onClick={() => handleOpenModal(plan)}
                                                    >
                                                        <i className="bi bi-pencil-square"></i>
                                                    </button>
                                                    <button
                                                        className="btn btn-danger btn-sm"
                                                        onClick={() => handleDelete(plan._id)}
                                                    >
                                                        <i className="bi bi-trash"></i>
                                                    </button>
                                                </td>
                                            </tr>
                                        ))
                                    ) : (
                                        <tr>
                                            <td colSpan="6">No VIP plans found</td>
                                        </tr>
                                    )}
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </div>

            {/* VIP Plan Modal */}
            <div className="modal fade" id="vipPlanModal" tabIndex="-1" aria-labelledby="vipPlanModalLabel" aria-hidden="true">
                <div className="modal-dialog">
                    <div className="modal-content">
                        <div className="modal-header">
                            <h5 className="modal-title text-white" id="vipPlanModalLabel">{editMode ? "Edit VIP Plan" : "Create VIP Plan"}</h5>
                            <button type="button" className="close" data-dismiss="modal" aria-label="Close">
                                <span aria-hidden="true">&times;</span>
                            </button>
                        </div>
                        <div className="modal-body">
                            <div className="form-group">
                                <label className="text-white">Plan Name</label>
                                <input
                                    type="text"
                                    className="form-control"
                                    value={name}
                                    onChange={(e) => setName(e.target.value)}
                                    placeholder="e.g. 1 Month Premium"
                                />
                            </div>
                            <div className="form-group mt-3">
                                <label className="text-white">Price (Coins)</label>
                                <input
                                    type="number"
                                    className="form-control"
                                    value={coin}
                                    onChange={(e) => setCoin(Number(e.target.value))}
                                />
                            </div>
                            <div className="form-group mt-3">
                                <label className="text-white">Validity (Days)</label>
                                <input
                                    type="number"
                                    className="form-control"
                                    value={validity}
                                    onChange={(e) => setValidity(Number(e.target.value))}
                                />
                            </div>
                            <div className="form-group mt-3">
                                <label className="text-white">Description (Optional)</label>
                                <textarea
                                    className="form-control"
                                    value={description}
                                    onChange={(e) => setDescription(e.target.value)}
                                    rows="3"
                                ></textarea>
                            </div>
                            {editMode && (
                                <div className="form-group mt-3">
                                    <label className="text-white">Status</label>
                                    <select className="form-control" value={isActive} onChange={(e) => setIsActive(e.target.value === "true")}>
                                        <option value="true">Active</option>
                                        <option value="false">Inactive</option>
                                    </select>
                                </div>
                            )}
                        </div>
                        <div className="modal-footer">
                            <button type="button" className="btn btn-secondary" data-dismiss="modal">Close</button>
                            <button type="button" className="btn btn-danger" onClick={handleSubmit}>{editMode ? "Update" : "Create"}</button>
                        </div>
                    </div>
                </div>
            </div>
        </>
    );
};

export default VipPlanTable;
