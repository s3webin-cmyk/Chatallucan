import React from "react";
import dayjs from "dayjs";

const CoinSellTable = ({ data, isAdmin, onApprove, onDecline, loading }) => {
    return (
        <div className="table-responsive">
            <table className="table table-striped ">
                <thead>
                    <tr className="text-center">
                        <th>Sr. No</th>
                        {isAdmin && <th>Agent</th>}
                        <th>User</th>
                        <th>Stars</th>
                        {/* <th>Amount ($)</th> */}
                        <th>Status</th>
                        <th>Created At</th>
                        {isAdmin && <th>Action</th>}
                    </tr>
                </thead>
                <tbody>
                    {loading ? (
                        <tr>
                            <td colSpan={isAdmin ? 8 : 6} className="text-center">Loading Requests...</td>
                        </tr>
                    ) : data?.length > 0 ? (
                        data.map((item, i) => (
                            <tr key={i} className="text-center">
                                <td>{i + 1}</td>
                                {isAdmin && (
                                    <td>
                                        <div className="d-flex align-items-center justify-content-center">
                                            {item.agentId?.image && <img src={item.agentId?.image} width="30" height="30" className="rounded-circle mr-2" alt="" />}
                                            <div className="text-left">
                                                <div className="font-weight-bold">{item.agentId?.name || "Unknown Agent"}</div>
                                                <div className="text-muted small">{item.agentId?.email}</div>
                                            </div>
                                        </div>
                                    </td>
                                )}
                                <td>
                                    <div className="d-flex align-items-center justify-content-center">
                                        {item.userId?.profileImage && <img src={item.userId?.profileImage} width="30" height="30" className="rounded-circle mr-2" alt="" />}
                                        <div className="text-left">
                                            <div className="font-weight-bold">{item.userId?.name || "Unknown User"}</div>
                                            <div className="text-primary small">{item.userId?.uniqueId}</div>
                                        </div>
                                    </div>
                                </td>
                                <td className="font-weight-bold">{item.coin.toLocaleString()}</td>
                                {/* <td>${item.amount}</td> */}
                                <td>
                                    <span className={`badge ${item.status === 1 ? 'badge-success' : item.status === 2 ? 'badge-danger' : 'badge-warning'}`}>
                                        {item.status === 1 ? "Approved" : item.status === 2 ? "Declined" : "Pending"}
                                    </span>
                                </td>
                                <td>{dayjs(item.createdAt).format("DD MMM YYYY, HH:mm")}</td>
                                {isAdmin && (
                                    <td>
                                        {item.status === 0 ? (
                                            <>
                                                <button 
                                                    className="btn btn-sm btn-success mr-2"
                                                    onClick={() => onApprove(item._id)}
                                                >
                                                    Approve
                                                </button>
                                                <button 
                                                    className="btn btn-sm btn-danger"
                                                    onClick={() => onDecline(item._id)}
                                                >
                                                    Decline
                                                </button>
                                            </>
                                        ) : (
                                            <span className="text-muted italic">Processed</span>
                                        )}
                                    </td>
                                )}
                            </tr>
                        ))
                    ) : (
                        <tr>
                            <td colSpan={isAdmin ? 8 : 6} className="text-center">No Requests Found!</td>
                        </tr>
                    )}
                </tbody>
            </table>
        </div>
    );
};

export default CoinSellTable;
