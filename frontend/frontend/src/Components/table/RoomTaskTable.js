import React, { useEffect, useState } from "react";
import axios from "axios";
import { Link } from "react-router-dom";
import dayjs from "dayjs";

const RoomTaskTable = () => {
    const [data, setData] = useState([]);
    const [dateFilter, setDateFilter] = useState(dayjs().format("YYYY-MM-DD"));

    useEffect(() => {
        fetchTasks(dateFilter);
    }, [dateFilter]);

    const fetchTasks = (date) => {
        axios.get(`/roomTask/admin/all${date ? `?date=${date}` : ""}`)
            .then((res) => {
                if (res.data.status) {
                    setData(res.data.tasks);
                }
            })
            .catch((err) => console.log(err));
    };

    return (
        <>
            <div className="page-title">
                <div className="row">
                    <div className="col-12 col-md-6 order-md-1 order-last">
                        <h3 className="mb-3 text-white">Live Room Tasks (Metrics)</h3>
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
                                    Room Tasks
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
                            <h4 className="card-title">Daily Task Progress</h4>
                            <div className="d-flex align-items-center">
                                <label className="text-white me-2 mb-0">Filter Date:</label>
                                <input
                                    type="date"
                                    className="form-control"
                                    style={{ width: "200px" }}
                                    value={dateFilter}
                                    onChange={(e) => setDateFilter(e.target.value)}
                                />
                                <button className="btn btn-secondary ms-2" onClick={() => setDateFilter("")}>
                                    Clear
                                </button>
                            </div>
                        </div>
                        <div className="card-body">
                            <table className="table table-striped table-bordered text-center">
                                <thead>
                                    <tr>
                                        <th>No.</th>
                                        <th>User Info</th>
                                        <th>Mic Time (Mins)</th>
                                        <th>Shared Rooms</th>
                                        <th>Sent/Received Diamonds</th>
                                        <th>Stay Time (Mins)</th>
                                        <th>Intimacy Points</th>
                                        <th>Date</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {data.length > 0 ? (
                                        data.map((task, index) => (
                                            <tr key={task._id}>
                                                <td>{index + 1}</td>
                                                <td>
                                                    <div className="d-flex align-items-center justify-content-center">
                                                        <img
                                                            src={task.userId?.profileImage || ""}
                                                            alt=""
                                                            width="40"
                                                            height="40"
                                                            className="rounded-circle mr-2"
                                                        />
                                                        <div>
                                                            <b>{task.userId?.name}</b>
                                                            <div>{task.userId?.uniqueId}</div>
                                                        </div>
                                                    </div>
                                                </td>
                                                <td className="fw-bold">{task.micTimeMins || 0}</td>
                                                <td>{task.sharedRoomCount || 0}</td>
                                                <td>
                                                    <span className="text-danger fw-bold">{task.sentDiamondGift || 0}</span> / <span className="text-success fw-bold">{task.receivedDiamondGift || 0}</span>
                                                </td>
                                                <td className="fw-bold">{task.stayInRoomMins || 0}</td>
                                                <td className="text-info fw-bold">{task.intimacyPoints || 0}</td>
                                                <td>{task.date}</td>
                                            </tr>
                                        ))
                                    ) : (
                                        <tr>
                                            <td colSpan="8">No room task records found for this date.</td>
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

export default RoomTaskTable;
