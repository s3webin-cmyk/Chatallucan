import React, { useEffect, useState } from "react";
import axios from "axios";
import { warning } from "../../util/Alert";
import { setToast } from "../../util/toast";
import dayjs from "dayjs";
import relativeTime from "dayjs/plugin/relativeTime";
import { baseURL } from "../../util/config";

dayjs.extend(relativeTime);

const statusBadge = {
    pending: "bg-warning text-dark",
    accepted: "bg-success",
    declined: "bg-danger",
};

const MessageRequestTable = () => {
    const [data, setData] = useState([]);
    const [filter, setFilter] = useState("all");

    useEffect(() => {
        fetchRequests();
    }, [filter]);

    const fetchRequests = () => {
        const params = filter !== "all" ? `?status=${filter}` : "";
        axios
            .get(`messageRequest/admin/all${params}`)
            .then((res) => {
                if (res.data.status) setData(res.data.requests);
            })
            .catch((err) => console.log(err));
    };

    const handleDelete = (id) => {
        warning().then((result) => {
            if (result) {
                axios
                    .delete(`messageRequest/admin/${id}`)
                    .then((res) => {
                        if (res.data.status) {
                            setToast("success", "Deleted successfully");
                            fetchRequests();
                        } else {
                            setToast("error", res.data.message);
                        }
                    })
                    .catch((err) => console.log(err));
            }
        });
    };

    const UserCell = ({ user }) => (
        <div className="d-flex align-items-center">
            <img
                src={user?.profileImage
                    ? (user.profileImage.startsWith("http") ? user.profileImage : baseURL + user.profileImage)
                    : "https://via.placeholder.com/40"}
                alt=""
                className="rounded-circle mr-2"
                style={{ width: 36, height: 36, objectFit: "cover" }}
            />
            <span className="ml-2">{user?.name || "—"}</span>
        </div>
    );

    return (
        <>
            <div className="row layout-top-spacing">
                <div className="col-xl-12">
                    <div className="d-flex justify-content-between align-items-center">
                        <h4 className="table_title">Message Requests</h4>
                        <select
                            className="form-select w-auto"
                            value={filter}
                            onChange={(e) => setFilter(e.target.value)}
                        >
                            <option value="all">All</option>
                            <option value="pending">Pending</option>
                            <option value="accepted">Accepted</option>
                            <option value="declined">Declined</option>
                        </select>
                    </div>
                </div>
            </div>

            <div className="row layout-top-spacing">
                <div className="col-12">
                    <div className="table-responsive">
                        <table className="table table-hover">
                            <thead>
                                <tr>
                                    <th>#</th>
                                    <th>Sender</th>
                                    <th>Receiver</th>
                                    <th>Status</th>
                                    <th>Sent</th>
                                    <th className="text-center">Action</th>
                                </tr>
                            </thead>
                            <tbody>
                                {data.length > 0 ? (
                                    data.map((req, i) => (
                                        <tr key={req._id}>
                                            <td>{i + 1}</td>
                                            <td><UserCell user={req.sender} /></td>
                                            <td><UserCell user={req.receiver} /></td>
                                            <td>
                                                <span className={`badge ${statusBadge[req.status] || "bg-secondary"}`}>
                                                    {req.status}
                                                </span>
                                            </td>
                                            <td>{dayjs(req.createdAt).fromNow()}</td>
                                            <td className="text-center">
                                                <button
                                                    className="btn btn-danger btn-sm"
                                                    onClick={() => handleDelete(req._id)}
                                                >
                                                    <i className="fa-solid fa-trash-can" />
                                                </button>
                                            </td>
                                        </tr>
                                    ))
                                ) : (
                                    <tr>
                                        <td colSpan="6" className="text-center">No requests found</td>
                                    </tr>
                                )}
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </>
    );
};

export default MessageRequestTable;
