import React, { useEffect, useState } from "react";
import axios from "axios";
import dayjs from "dayjs";
import { useSelector } from "react-redux";
import { Link } from "react-router-dom";
import { success, warning, errorMessage } from "../../util/Alert";
import "../../assets/css/tables/table-basic.css";

const SalaryTable = () => {
    const { admin } = useSelector((state) => state.admin);
    const [data, setData] = useState([]);
    const [month, setMonth] = useState(dayjs().format("YYYY-MM"));
    const [monthForApi, setMonthForApi] = useState(dayjs().format("MM-YYYY"));
    const [loading, setLoading] = useState(false);

    const getSalaryData = async (selectedMonth) => {
        setLoading(true);
        try {
            const token = localStorage.getItem("token");
            const res = await axios.get(`/salary/stats?month=${selectedMonth}`, {
                headers: {
                    Authorization: token
                }
            });
            if (res.data.status) {
                setData(res.data.data);
            } else {
                errorMessage(res.data.message || res.data.error || "Something went wrong while fetching statistics");
            }
        } catch (error) {
            console.error(error);
            const msg = error.response?.data?.message || error.response?.data?.error || error.message || "Failed to fetch salary data";
            errorMessage(msg);
        }
        setLoading(false);
    };

    useEffect(() => {
        getSalaryData(monthForApi);
    }, [monthForApi]);

    const handlePay = async (item) => {
        if (item.commission <= 0) {
            errorMessage("Commission must be greater than 0 to pay.");
            return;
        }

        const result = await warning(`Mark $${item.commission} as Paid for ${item.name}?`);
        if (result.isConfirmed) {
            try {
                const res = await axios.post("/salary/pay", {
                    adminId: item.adminId,
                    amount: item.commission,
                    month: month
                });
                if (res.data.status) {
                    success("Salary marked as paid successfully.");
                    getSalaryData(month); // Refresh
                } else {
                    errorMessage(res.data.message);
                }
            } catch (error) {
                console.error(error);
                errorMessage("Failed to process payment");
            }
        }
    };

    return (
        <>
            <div className="row py-2 align-items-center">
                <div className="col-xl-6 col-md-6 col-sm-12 col-12">
                    <h4 className="table_title">Admin Salary & Commission Management</h4>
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
                                <a href={() => false}> Salary </a>
                            </li>
                        </ul>
                    </div>
                </div>
            </div>

            <div className="row mb-4">
                <div className="col-lg-3 col-md-4 col-sm-6">
                    <label className="text-dark font-weight-bold">Select Month</label>
                    <input 
                        type="month" 
                        className="form-control" 
                        value={month}
                        onChange={(e) => {
                            const val = e.target.value;
                            if (val) {
                                setMonth(val);
                                setMonthForApi(dayjs(val).format("MM-YYYY"));
                            }
                        }}
                    />
                </div>
                <div className="col-lg-9 col-md-8 col-sm-6 text-right pt-4">
                   <span className="badge badge-info p-2 mt-2">
                       Scheme: $1.20 = 10,000 Coins
                   </span>
                </div>
            </div>

            <div className="row layout-top-spacing">
                <div id="tableDropdown" className="col-lg-12 col-12">
                    <div className="widget-content widget-content-area">
                        <div className="table-responsive">
                            <table className="table table-striped ">
                                <thead>
                                    <tr className="text-center">
                                        <th>Sr. No</th>
                                        <th>Admin Name</th>
                                        <th>Agencies (Total/Active)</th>
                                        <th>Revenue (Coins)</th>
                                        <th>Revenue ($)</th>
                                        <th>Identified Tier</th>
                                        <th>Commission</th>
                                        <th>Status</th>
                                        <th>Action</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {loading ? (
                                        <tr>
                                            <td colSpan="9" className="text-center">Loading Performance Data...</td>
                                        </tr>
                                    ) : data?.length > 0 ? (
                                        data.map((item, i) => (
                                            <tr key={i} className="text-center">
                                                <td>{i + 1}</td>
                                                <td>
                                                    <div className="d-flex align-items-center justify-content-center">
                                                        {item.image && <img src={item.image} width="30" height="30" className="rounded-circle mr-2" alt="" />}
                                                        <div>
                                                            <div className="font-weight-bold">{item.name}</div>
                                                            <div className="text-muted small">{item.email}</div>
                                                        </div>
                                                    </div>
                                                </td>
                                                <td>
                                                   <span className="badge badge-primary">{item.totalAgencies}</span> / <span className="badge badge-success">{item.activeAgencies}</span>
                                                </td>
                                                <td>{item.totalCoins.toLocaleString()}</td>
                                                <td className="font-weight-bold text-dark">${item.revenue}</td>
                                                <td>
                                                    <small className="d-block text-primary">{item.tier}</small>
                                                </td>
                                                <td className="font-weight-bold text-success">${item.commission}</td>
                                                <td>
                                                    <span className={`badge ${item.status === 'Paid' ? 'badge-success' : item.status === 'Pending' ? 'badge-warning' : 'badge-secondary'}`}>
                                                        {item.status}
                                                    </span>
                                                </td>
                                                <td>
                                                    {item.status !== 'Paid' && item.commission > 0 && (
                                                        <button 
                                                            className="btn btn-sm btn-primary"
                                                            onClick={() => handlePay(item)}
                                                        >
                                                            Mark Paid
                                                        </button>
                                                    )}
                                                    {item.status === 'Paid' && (
                                                        <i className="fa-solid fa-circle-check text-success"></i>
                                                    )}
                                                </td>
                                            </tr>
                                        ))
                                    ) : (
                                        <tr>
                                            <td colSpan="9" className="text-center">No Admin Data Found!</td>
                                        </tr>
                                    )}
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </div>
            
            {/* Legend / Tiers Info */}
            <div className="row mt-4">
                <div className="col-12">
                    <div className="card shadow-sm border-0">
                        <div className="card-body bg-light">
                            <h5 className="card-title"><i className="bi bi-info-circle mr-2"></i>Commission Task Tiers</h5>
                            <div className="row">
                                <div className="col-md-3">
                                    <div className="p-2 border rounded bg-white mb-2">
                                        <div className="small text-muted">Tier 1</div>
                                        <div className="font-weight-bold">$1000 Target + 5 Agencies</div>
                                        <div className="text-success">$30 Commission</div>
                                    </div>
                                </div>
                                <div className="col-md-3">
                                    <div className="p-2 border rounded bg-white mb-2">
                                        <div className="small text-muted">Tier 2</div>
                                        <div className="font-weight-bold">$1500 Target + 5 Active Agencies</div>
                                        <div className="text-success">$50 Commission</div>
                                    </div>
                                </div>
                                <div className="col-md-3">
                                    <div className="p-2 border rounded bg-white mb-2">
                                        <div className="small text-muted">Tier 3</div>
                                        <div className="font-weight-bold">$2000 Target + 5 Active Agencies</div>
                                        <div className="text-success">$80 Commission</div>
                                    </div>
                                </div>
                                <div className="col-md-3">
                                    <div className="p-2 border rounded bg-white mb-2">
                                        <div className="small text-muted">Tier 4</div>
                                        <div className="font-weight-bold">$3000 Target + 5 Active Agencies</div>
                                        <div className="text-success">$120 Commission</div>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </>
    );
};

export default SalaryTable;
