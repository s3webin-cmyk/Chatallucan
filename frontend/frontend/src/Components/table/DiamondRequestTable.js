import React, { useEffect, useState } from "react";
import axios from "axios";
import dayjs from "dayjs";
import { setToast } from "../../util/toast";
import { warning } from "../../util/Alert";
import { Link } from "react-router-dom";

const DiamondRequestTable = () => {
    const [data, setData] = useState([]);
    const [filterStatus, setFilterStatus] = useState("all");
    const admin = JSON.parse(localStorage.getItem("admin"));
    const adminId = admin?._id;

    useEffect(() => {
        fetchRequests();
    }, [filterStatus]);

    const fetchRequests = () => {
        let url = `/diamondRequest/list?adminId=${adminId}`;
        if (filterStatus !== "all") {
            url += `&status=${filterStatus}`;
        }
        axios.get(url)
            .then((res) => {
                if (res.data.status) {
                    setData(res.data.requests);
                }
            })
            .catch((err) => console.log(err));
    };

    const handleApprove = async (requestId, type, amount) => {
        const result = await warning(`Approve ${amount} ${type || "diamond"}s for this user?`);
        if (result.isConfirmed) {
            axios.post(`/diamondRequest/approve`, { requestId, adminId })
                .then((res) => {
                    if (res.data.status) {
                        setToast("success", res.data.message);
                        fetchRequests();
                    } else {
                        setToast("error", res.data.message);
                    }
                })
                .catch((err) => console.log(err));
        }
    };

    const handleReject = async (requestId) => {
        const result = await warning("Reject Request?");
        if (result.isConfirmed) {
            axios.post(`/diamondRequest/reject`, { requestId, adminId })
                .then((res) => {
                    if (res.data.status) {
                        setToast("success", res.data.message);
                        fetchRequests();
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
                        <h3 className="mb-3 text-dark">Coin & Diamond Requests</h3>
                    </div>
                    <div className="col-12 col-md-6 order-md-2 order-first">
                        <nav aria-label="breadcrumb" className="breadcrumb-header float-start float-lg-end">
                            <ol className="breadcrumb">
                                <li className="breadcrumb-item">
                                    <Link to="/admin/dashboard" className="text-danger">
                                        Dashboard
                                    </Link>
                                </li>
                                <li className="breadcrumb-item active text-dark" aria-current="page">
                                    Requests
                                </li>
                            </ol>
                        </nav>
                    </div>
                </div>
            </div>

            <div className="row mb-3">
                <div className="col-12">
                    <div className="btn-group" role="group">
                        <button
                            type="button"
                            className={`btn ${filterStatus === "all" ? "btn-primary" : "btn-outline-primary"}`}
                            onClick={() => setFilterStatus("all")}
                        >
                            All Requests
                        </button>
                        <button
                            type="button"
                            className={`btn ${filterStatus === "0" ? "btn-warning" : "btn-outline-warning"}`}
                            onClick={() => setFilterStatus("0")}
                        >
                            Pending
                        </button>
                        <button
                            type="button"
                            className={`btn ${filterStatus === "1" ? "btn-success" : "btn-outline-success"}`}
                            onClick={() => setFilterStatus("1")}
                        >
                            Approved
                        </button>
                        <button
                            type="button"
                            className={`btn ${filterStatus === "2" ? "btn-danger" : "btn-outline-danger"}`}
                            onClick={() => setFilterStatus("2")}
                        >
                            Rejected
                        </button>
                    </div>
                </div>
            </div>

            <div className="row">
                <div className="col-12">
                    <div className="card">
                        <div className="card-body">
                            <div className="table-responsive">
                                <table className="table table-striped table-bordered text-center">
                                    <thead>
                                        <tr>
                                            <th>No.</th>
                                            <th>User Info</th>
                                            <th>Current Balances</th>
                                            <th>Type</th>
                                            <th>Requested Amount</th>
                                            <th>Status</th>
                                            <th>Date</th>
                                            <th>Action</th>
                                        </tr>
                                    </thead>
                                    <tbody>
                                        {data.length > 0 ? (
                                            data.map((request, index) => {
                                                const isCoin = request.type === "coin" || (request.coin > 0 && (!request.diamond || request.diamond === 0));
                                                const amount = request.amount || (isCoin ? request.coin : request.diamond) || request.requestedAmount || 0;
                                                return (
                                                    <tr key={request._id}>
                                                        <td>{index + 1}</td>
                                                        <td>
                                                            <div className="d-flex align-items-center justify-content-center">
                                                                <img
                                                                    src={request.userId?.profileImage || request.userId?.image || ""}
                                                                    alt=""
                                                                    width="40"
                                                                    height="40"
                                                                    className="rounded-circle mr-2"
                                                                    style={{ objectFit: "cover" }}
                                                                />
                                                                <div className="text-start">
                                                                    <b>{request.userId?.name || request.userName || "User"}</b>
                                                                    <div className="text-muted" style={{ fontSize: "12px" }}>ID: {request.userId?.uniqueId || "---"}</div>
                                                                </div>
                                                            </div>
                                                        </td>
                                                        <td>
                                                            <div>🪙 Coins: <b>{request.userId?.coin ?? "---"}</b></div>
                                                            <div>💎 Diamonds: <b>{request.userId?.diamond ?? "---"}</b></div>
                                                        </td>
                                                        <td>
                                                            {isCoin ? (
                                                                <span className="badge badge-warning" style={{ fontSize: "12px" }}>🪙 Coin</span>
                                                            ) : (
                                                                <span className="badge badge-info" style={{ fontSize: "12px" }}>💎 Diamond</span>
                                                            )}
                                                        </td>
                                                        <td className="fw-bold" style={{ fontSize: "16px", color: isCoin ? "#e67e22" : "#2980b9" }}>
                                                            {amount}
                                                        </td>
                                                        <td>
                                                            {request.status === 1 ? (
                                                                <span className="badge badge-success">Approved</span>
                                                            ) : request.status === 2 ? (
                                                                <span className="badge badge-danger">Rejected</span>
                                                            ) : (
                                                                <span className="badge badge-warning">Pending</span>
                                                            )}
                                                        </td>
                                                        <td>
                                                            {dayjs(request.createdAt).format("DD MMM YYYY, hh:mm A")}
                                                        </td>
                                                        <td>
                                                            {request.status === 0 ? (
                                                                <div className="d-flex justify-content-center">
                                                                    <button
                                                                        className="btn btn-success btn-sm me-2"
                                                                        onClick={() => handleApprove(request._id, isCoin ? "coin" : "diamond", amount)}
                                                                    >
                                                                        Approve
                                                                    </button>
                                                                    <button
                                                                        className="btn btn-danger btn-sm"
                                                                        onClick={() => handleReject(request._id)}
                                                                    >
                                                                        Reject
                                                                    </button>
                                                                </div>
                                                            ) : (
                                                                <span className="text-muted" style={{ fontSize: "12px" }}>Processed</span>
                                                            )}
                                                        </td>
                                                    </tr>
                                                );
                                            })
                                        ) : (
                                            <tr>
                                                <td colSpan="8">No requests found</td>
                                            </tr>
                                        )}
                                    </tbody>
                                </table>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </>
    );
};

export default DiamondRequestTable;
