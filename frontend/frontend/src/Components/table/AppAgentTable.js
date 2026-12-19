import React, { useEffect, useState } from "react";
import axios from "axios";
import dayjs from "dayjs";
import { Link } from "react-router-dom";
import { warning } from "../../util/Alert";
import AppAgentDialog from "../Dialog/AppAgentDialog";

const AppAgentTable = () => {
    const [data, setData] = useState([]);
    const [isDialogOpen, setIsDialogOpen] = useState(false);
    const [editData, setEditData] = useState(null);
    const [search, setSearch] = useState("");

    useEffect(() => {
        fetchAgents();
    }, []);

    const fetchAgents = () => {
        axios.get("/admin/getAppAgents")
            .then((res) => {
                if (res.data.status) {
                    setData(res.data.appAgents || []);
                }
            })
            .catch((err) => console.log(err));
    };

    const handleEdit = (item) => {
        setEditData(item);
        setIsDialogOpen(true);
    };

    const handleClose = () => {
        setEditData(null);
        setIsDialogOpen(false);
    };

    const handleRemove = async (userId, name) => {
        const result = await warning(`Remove Agent privileges for ${name || "this user"}?`);
        if (result.isConfirmed) {
            axios.delete(`/admin/removeAppAgent/${userId}`)
                .then((res) => {
                    if (res.data.status) {
                        fetchAgents();
                    }
                })
                .catch((err) => console.log(err));
        }
    };

    const filteredAgents = data.filter((item) => {
        if (!search) return true;
        const q = search.toLowerCase();
        return (
            (item.name && item.name.toLowerCase().includes(q)) ||
            (item.email && item.email.toLowerCase().includes(q)) ||
            (item.uniqueId && item.uniqueId.toString().includes(q))
        );
    });

    return (
        <>
            <div className="row py-2 align-items-center">
                <div className="col-xl-6 col-md-6 col-sm-12 col-12">
                    <h4 className="table_title">App Agencies / Agents Management</h4>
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
                                <a href={() => false}> App Agents </a>
                            </li>
                        </ul>
                    </div>
                </div>
            </div>

            <div className="row mb-3 align-items-center">
                <div className="col-md-6">
                    <input
                        type="text"
                        className="form-control"
                        placeholder="Search agent by name, email, or uniqueId..."
                        value={search}
                        onChange={(e) => setSearch(e.target.value)}
                    />
                </div>
                <div className="col-md-6 text-right">
                    <button className="btn btn-primary" onClick={() => setIsDialogOpen(true)}>
                        <i className="fa-solid fa-plus me-1"></i> Designate / Add App Agent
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
                                        <th>#</th>
                                        <th>Avatar</th>
                                        <th>Agency / Agent Name</th>
                                        <th>Email</th>
                                        <th>Unique ID</th>
                                        <th>Assigned Hosts</th>
                                        <th>Created At</th>
                                        <th>Action</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {filteredAgents.length > 0 ? (
                                        filteredAgents.map((item, i) => (
                                            <tr key={i} className="text-center">
                                                <td>{i + 1}</td>
                                                <td>
                                                    <img
                                                        src={item.profileImage || "/assets/img/friends_forever_logo.png"}
                                                        alt={item.name}
                                                        width="40"
                                                        height="40"
                                                        style={{ borderRadius: "50%", objectFit: "cover" }}
                                                        onError={(e) => { e.target.src = "/assets/img/friends_forever_logo.png"; }}
                                                    />
                                                </td>
                                                <td className="font-weight-bold">{item.name || "N/A"}</td>
                                                <td>{item.email || "No Email"}</td>
                                                <td>
                                                    <span className="badge badge-info">{item.uniqueId || "N/A"}</span>
                                                </td>
                                                <td>
                                                    <span className="badge badge-success px-2 py-1 font-weight-bold">
                                                        {item.userCount || 0} Hosts
                                                    </span>
                                                </td>
                                                <td>{item.createdAt ? dayjs(item.createdAt).format("DD MMM YYYY") : "N/A"}</td>
                                                <td>
                                                    <button
                                                        className="btn btn-sm btn-outline-danger"
                                                        onClick={() => handleRemove(item._id, item.name)}
                                                        title="Revoke Agent Status"
                                                    >
                                                        <i className="fa-solid fa-user-xmark me-1"></i> Revoke
                                                    </button>
                                                </td>
                                            </tr>
                                        ))
                                    ) : (
                                        <tr>
                                            <td colSpan="8" className="text-center py-4 text-muted">
                                                No App Agents found. Click "Designate / Add App Agent" above to assign an agency.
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
                <AppAgentDialog
                    isOpen={isDialogOpen}
                    onClose={handleClose}
                    onSuccess={() => {
                        handleClose();
                        fetchAgents();
                    }}
                    editData={editData}
                />
            )}
        </>
    );
};

export default AppAgentTable;
