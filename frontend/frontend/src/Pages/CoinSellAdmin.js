import React, { useEffect, useState } from "react";
import axios from "axios";
import { Link } from "react-router-dom";
import CoinSellTable from "../Components/table/CoinSellTable";
import { success, warning, errorMessage } from "../util/Alert";

const CoinSellAdmin = () => {
    const [data, setData] = useState([]);
    const [loading, setLoading] = useState(false);

    const getAllRequests = async () => {
        setLoading(true);
        try {
            const res = await axios.get("/coinSell/admin/requests");
            if (res.data.status) {
                setData(res.data.data);
            }
        } catch (error) {
            console.error(error);
        }
        setLoading(false);
    };

    useEffect(() => {
        getAllRequests();
    }, []);

    const handleAction = async (requestId, status) => {
        const actionText = status === 1 ? "Approve & Credit Coins" : "Decline";
        const result = await warning(`${actionText} star selling request?`);
        if (result.isConfirmed) {
            try {
                const res = await axios.put("/coinSell/approve", {
                    requestId,
                    status
                });

                if (res.data.status) {
                    success(res.data.message);
                    getAllRequests(); // Refresh
                } else {
                    errorMessage(res.data.message);
                }
            } catch (error) {
                console.error(error);
                errorMessage("Failed to process request");
            }
        }
    };

    return (
        <>
            <div className="row py-2 align-items-center">
                <div className="col-xl-6 col-md-6 col-sm-12 col-12">
                    <h4 className="table_title">Agent Star Sell Requests</h4>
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
                                <a href={() => false}> Star Sell Monitoring </a>
                            </li>
                        </ul>
                    </div>
                </div>
            </div>

            <div className="row layout-top-spacing">
                <div id="tableDropdown" className="col-lg-12 col-12">
                    <div className="widget-content widget-content-area">
                        <CoinSellTable 
                            data={data} 
                            isAdmin={true} 
                            loading={loading}
                            onApprove={(id) => handleAction(id, 1)}
                            onDecline={(id) => handleAction(id, 2)}
                        />
                    </div>
                </div>
            </div>
        </>
    );
};

export default CoinSellAdmin;
