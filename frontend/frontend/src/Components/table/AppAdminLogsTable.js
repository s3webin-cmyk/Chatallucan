import React, { useEffect, useState } from "react";
import axios from "axios";
import dayjs from "dayjs";
import { Link } from "react-router-dom";

const AppAdminLogsTable = () => {
    const [data, setData] = useState([]);

    useEffect(() => {
        fetchLogs();
    }, []);

    const fetchLogs = () => {
        axios.get("/admin/getAppAdminLogs")
            .then((res) => {
                if (res.data.status) {
                    setData(res.data.logs);
                }
            })
            .catch((err) => console.log(err));
    };

    return (
        <>
            <div className="row py-2 align-items-center">
                <div className="col-xl-6 col-md-6 col-sm-12 col-12">
                    <h4 className="table_title">App Admin Activity Logs</h4>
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
                                <a href={() => false}> App Admin Logs </a>
                            </li>
                        </ul>
                    </div>
                </div>
            </div>

            <div className="row layout-top-spacing">
                <div id="tableDropdown" className="col-lg-12 col-12">
                    <div className="widget-content widget-content-area">
                        <div className="table-responsive">
                            <table className="table table-striped">
                                <thead>
                                    <tr>
                                        <th>#</th>
                                        <th>App Admin</th>
                                        <th>Action Taken</th>
                                        <th>Target User</th>
                                        <th>Additional Details</th>
                                        <th>Date</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {data.length > 0 ? (
                                        data.map((log, i) => (
                                            <tr key={i}>
                                                <td>{i + 1}</td>
                                                <td>
                                                    <strong>{log.adminId?.name || "Unknown"}</strong>
                                                    <br />
                                                    <small className="text-muted">{log.adminId?.uniqueId}</small>
                                                </td>
                                                <td>
                                                    <span className={`badge ${log.action.includes('BLOCK') ? 'badge-danger' : log.action.includes('RECOVER') ? 'badge-success' : 'badge-info'}`}>
                                                        {log.action}
                                                    </span>
                                                </td>
                                                <td>
                                                    {log.targetUserId ? (
                                                        <>
                                                            <strong>{log.targetUserId.name}</strong><br/>
                                                            <small className="text-muted">{log.targetUserId.uniqueId}</small>
                                                        </>
                                                    ) : "N/A"}
                                                </td>
                                                <td>{log.details || "-"}</td>
                                                <td>{dayjs(log.createdAt).format("DD MMM YYYY, hh:mm A")}</td>
                                            </tr>
                                        ))
                                    ) : (
                                        <tr>
                                            <td colSpan="6" className="text-center font-weight-bold py-4">
                                                No activity logs found!
                                            </td>
                                        </tr>
                                    )}
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </div>
        </>
    );
};

export default AppAdminLogsTable;
