import React, { useEffect, useState } from "react";
import { useDispatch, useSelector } from "react-redux";
import { getAdmins, deleteAdmin, blockAdmin } from "../../store/Admin/admin.action";
import dayjs from "dayjs";
import { Link } from "react-router-dom";
import { OPEN_DIALOGUE } from "../../store/dialog/dialog.type";
import AdminDialog from "../Dialog/AdminDialog";
import { warning } from "../../util/Alert";

const AdminManagementTable = () => {
    const dispatch = useDispatch();
    const { admins, admin } = useSelector((state) => state.admin);
    const { dialog: dialogueView, dialogData: dialogueData } = useSelector((state) => state.dialog);
    const [data, setData] = useState([]);

    useEffect(() => {
        dispatch(getAdmins());
    }, [dispatch]);

    useEffect(() => {
        setData(admins);
    }, [admins]);

    const handleSearch = (e) => {
        const value = e.target.value?.toUpperCase();
        if (value) {
            const filteredData = admins.filter((item) => {
                return (
                    item?.name?.toUpperCase()?.indexOf(value) > -1 ||
                    item?.email?.toUpperCase()?.indexOf(value) > -1
                );
            });
            setData(filteredData);
        } else {
            setData(admins);
        }
    };

    const handleOpenAddDialog = () => {
        dispatch({ type: OPEN_DIALOGUE, payload: { data: null } });
    };

    const handleEdit = (item) => {
        dispatch({ type: OPEN_DIALOGUE, payload: { data: item } });
    };

    const handleDelete = async (id) => {
        const result = await warning("Delete");
        if (result.isConfirmed) {
            dispatch(deleteAdmin(id));
        }
    };

    const handleBlock = (id) => {
        dispatch(blockAdmin(id));
    };

    return (
        <>
            <div className="row py-2 align-items-center">
                <div className="col-xl-6 col-md-6 col-sm-12 col-12">
                    <h4 className="table_title">{admin?.role === 1 ? "Agent Management" : "Administrative Management"}</h4>
                </div>
                <div className="col-xl-6 col-md-6 col-sm-12 col-12 ">
                    <div className="breadcrumb-four float-right">
                        <ul className="breadcrumb">
                            <li>
                                <Link to="/admin/dashboard">
                                    <i className="fa-solid fa-house"></i>
                                </Link>
                            </li>
                            <li className="active">
                                <a href={() => false}> Management </a>
                            </li>
                        </ul>
                    </div>
                </div>
            </div>

            <div className="row">
                <div className="col-12">
                    <button className="btn btn-primary float-right mb-3" onClick={handleOpenAddDialog}>
                        <i className="fa-solid fa-plus me-1"></i> {admin?.role === 1 ? "Add Agent" : "Add Admin/Agent"}
                    </button>
                </div>
            </div>

            <div className="row layout-top-spacing">
                <div id="tableDropdown" className="col-lg-12 col-12">
                    <div className="widget-content widget-content-area">
                        <div className="row mb-4">
                            <div className="col-xl-9 col-md-9 col-sm-12 col-12"></div>
                            <div className="col-xl-3 col-md-3 float-right col-sm-12 col-12 filtered-list-search ">
                                <form className="form-inline my-2 my-lg-0 justify-content-center">
                                    <div className="w-100">
                                        <input
                                            type="text"
                                            className="w-100 form-control product-search br-30"
                                            id="input-search"
                                            placeholder="Search Admin/Agent"
                                            onChange={(e) => handleSearch(e)}
                                        />
                                    </div>
                                </form>
                            </div>
                        </div>

                        <div className="table-responsive">
                            <table className="table table-striped ">
                                <thead>
                                    <tr className="text-center">
                                        <th>Sr. No</th>
                                        <th>Name</th>
                                        <th>Email</th>
                                        <th>Role</th>
                                        <th>Status</th>
                                        <th>Referral Code</th>
                                        {admin?.role === 0 && <th>Wallet Balance</th>}
                                        <th>Created At</th>
                                        <th>Action</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {data?.length > 0 ? (
                                        data.map((item, i) => (
                                            <tr key={i} className="text-center">
                                                <td>{i + 1}</td>
                                                <td>{item.name}</td>
                                                <td>{item.email}</td>
                                                <td>
                                                    <span className={`badge ${item.role === 1 ? 'badge-primary' : 'badge-info'}`}>
                                                        {item.role === 1 ? "Admin" : "Agent"}
                                                    </span>
                                                </td>
                                                <td>
                                                    <button 
                                                        className={`btn btn-sm ${item.isBlock ? 'btn-danger' : 'btn-success'}`}
                                                        onClick={() => handleBlock(item._id)}
                                                    >
                                                        {item.isBlock ? "Blocked" : "Active"}
                                                    </button>
                                                </td>
                                                <td><span className="badge badge-dark">{item.uniqueId}</span></td>
                                                {admin?.role === 0 && <td>${item?.wallet || 0}</td>}
                                                <td>{dayjs(item.createdAt).format("DD MMM YYYY")}</td>
                                                <td>
                                                    <button
                                                        className="btn btn-sm btn-info mr-2"
                                                        onClick={() => handleEdit(item)}
                                                    >
                                                        <i className="bi bi-pencil"></i>
                                                    </button>
                                                    <button
                                                        className="btn btn-sm btn-danger"
                                                        onClick={() => handleDelete(item._id)}
                                                    >
                                                        <i className="fa-solid fa-trash-can"></i>
                                                    </button>
                                                </td>
                                            </tr>
                                        ))
                                    ) : (
                                        <tr>
                                            <td colSpan={admin?.role === 0 ? 9 : 8} className="text-center font-weight-bold py-4">
                                                {admin?.role === 1 ? "You have no agents assigned yet." : "No Data Found!"}
                                            </td>
                                        </tr>
                                    )}
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </div>
            <AdminDialog />
        </>
    );
};

export default AdminManagementTable;
