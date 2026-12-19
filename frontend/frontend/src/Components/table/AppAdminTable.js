import React, { useEffect, useState } from "react";
import axios from "axios";
import dayjs from "dayjs";
import { Link } from "react-router-dom";
import { warning } from "../../util/Alert";
import AppAdminDialog from "../Dialog/AppAdminDialog";

const AppAdminTable = () => {
    const [data, setData] = useState([]);
    const [isDialogOpen, setIsDialogOpen] = useState(false);

    const [editData, setEditData] = useState(null);

    useEffect(() => {
        fetchAdmins();
    }, []);

    const fetchAdmins = () => {
        axios.get("/admin/getAppAdmins")
            .then((res) => {
                if (res.data.status) {
                    setData(res.data.appAdmins);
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

    const handleRemove = async (userId) => {
        const result = await warning("Remove App Admin privileges");
        if (result.isConfirmed) {
            axios.delete(`/admin/removeAppAdmin/${userId}`)
                .then((res) => {
                    if (res.data.status) {
                        fetchAdmins();
                    }
                })
                .catch((err) => console.log(err));
        }
    };

    return (
        <>
            <div className="row py-2 align-items-center">
                <div className="col-xl-6 col-md-6 col-sm-12 col-12">
                    <h4 className="table_title">App Admins Management</h4>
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
                                <a href={() => false}> App Admins </a>
                            </li>
                        </ul>
                    </div>
                </div>
            </div>

            <div className="row">
                <div className="col-12">
                    <button className="btn btn-primary float-right mb-3" onClick={() => setIsDialogOpen(true)}>
                        <i className="fa-solid fa-plus me-1"></i> Assign App Admin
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
                                        <th>Name</th>
                                        <th>Email</th>
                                        <th>Unique ID</th>
                                        <th>Added At</th>
                                        <th>Action</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {data.length > 0 ? (
                                        data.map((item, i) => (
                                            <tr key={i} className="text-center">
                                                <td>{i + 1}</td>
                                                <td>{item.name}</td>
                                                <td>{item.email || "N/A"}</td>
                                                <td><span className="badge badge-dark">{item.uniqueId}</span></td>
                                                <td>{dayjs(item.createdAt).format("DD MMM YYYY")}</td>
                                                <td>
                                                    <button
                                                        className="btn btn-sm btn-info mr-2"
                                                        onClick={() => handleEdit(item)}
                                                    >
                                                        Edit
                                                    </button>
                                                    <button
                                                        className="btn btn-sm btn-danger"
                                                        onClick={() => handleRemove(item._id)}
                                                    >
                                                        Remove Privileges
                                                    </button>
                                                </td>
                                            </tr>
                                        ))
                                    ) : (
                                        <tr>
                                            <td colSpan="6" className="text-center font-weight-bold py-4">
                                                No App Admins found!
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
                <AppAdminDialog 
                    isOpen={isDialogOpen} 
                    onClose={handleClose} 
                    editData={editData}
                    onSuccess={() => { handleClose(); fetchAdmins(); }}
                />
            )}
        </>
    );
};

export default AppAdminTable;
