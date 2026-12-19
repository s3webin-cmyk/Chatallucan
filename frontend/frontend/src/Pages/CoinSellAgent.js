import React, { useEffect, useState } from "react";
import axios from "axios";
import { Link } from "react-router-dom";
import CoinSellTable from "../Components/table/CoinSellTable";
import { success, errorMessage } from "../util/Alert";

const CoinSellAgent = () => {
    const [data, setData] = useState([]);
    const [loading, setLoading] = useState(false);
    const [searchId, setSearchId] = useState("");
    const [foundUser, setFoundUser] = useState(null);
    const [coins, setCoins] = useState("");
    const [submitting, setSubmitting] = useState(false);

    const getMyRequests = async () => {
        setLoading(true);
        try {
            const res = await axios.get("/coinSell/agent/requests");
            if (res.data.status) {
                setData(res.data.data);
            }
        } catch (error) {
            console.error(error);
        }
        setLoading(false);
    };

    useEffect(() => {
        getMyRequests();
    }, []);

    const handleSearchUser = async () => {
        if (!searchId) return;
        try {
            const res = await axios.get(`/user/search?uniqueId=${searchId}`);
            if (res.data.status) {
                setFoundUser(res.data.user);
            } else {
                setFoundUser(null);
                errorMessage(res.data.message);
            }
        } catch (error) {
            console.error(error);
            errorMessage("User not found");
        }
    };

    const handleSubmitRequest = async (e) => {
        e.preventDefault();
        if (!foundUser || !coins || coins <= 0) {
            errorMessage("Please select a user and enter a valid coin amount");
            return;
        }

        setSubmitting(true);
        try {
            const res = await axios.post("/coinSell/request", {
                userId: foundUser._id,
                coin: parseInt(coins),
                amount: 0 // Optional
            });

            if (res.data.status) {
                success("Request submitted successfully and pending approval");
                setFoundUser(null);
                setSearchId("");
                setCoins("");
                getMyRequests();
            } else {
                errorMessage(res.data.message);
            }
        } catch (error) {
            console.error(error);
            errorMessage("Failed to submit request");
        }
        setSubmitting(false);
    };

    return (
        <>
            <div className="row py-2 align-items-center">
                <div className="col-xl-6 col-md-6 col-sm-12 col-12">
                    <h4 className="table_title">Sell Stars to Users</h4>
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
                                <a href={() => false}> Sell Stars </a>
                            </li>
                        </ul>
                    </div>
                </div>
            </div>

            <div className="row mb-4">
                <div className="col-lg-5 col-md-12">
                    <div className="card shadow-sm border-0 h-100">
                        <div className="card-body">
                            <h5 className="card-title font-weight-bold mb-4">Create Sell Request</h5>
                            
                            <div className="form-group">
                                <label className="text-dark">Search User by Unique ID</label>
                                <div className="input-group">
                                    <input 
                                        type="text" 
                                        className="form-control" 
                                        placeholder="Enter User Unique ID (e.g. 12345678)"
                                        value={searchId}
                                        onChange={(e) => setSearchId(e.target.value)}
                                    />
                                    <div className="input-group-append">
                                        <button className="btn btn-primary" onClick={handleSearchUser}>
                                            <i className="fa-solid fa-magnifying-glass"></i>
                                        </button>
                                    </div>
                                </div>
                            </div>

                            {foundUser && (
                                <div className="p-3 border rounded bg-light mb-4 text-center">
                                    {foundUser.profileImage && <img src={foundUser.profileImage} className="rounded-circle mb-2" width="60" height="60" alt="" />}
                                    <div className="font-weight-bold h6">{foundUser.name}</div>
                                    <div className="text-primary small mb-3">ID: {foundUser.uniqueId}</div>
                                    
                                    <form onSubmit={handleSubmitRequest}>
                                        <div className="form-group text-left">
                                            <label className="text-dark">Coin Amount to Sell</label>
                                            <input 
                                                type="number" 
                                                className="form-control" 
                                                placeholder="Enter coins"
                                                value={coins}
                                                onChange={(e) => setCoins(e.target.value)}
                                                required
                                            />
                                        </div>
                                        <button 
                                            type="submit" 
                                            className="btn btn-block btn-success mt-3"
                                            disabled={submitting}
                                        >
                                            {submitting ? "Submitting..." : "Submit for Approval"}
                                        </button>
                                    </form>
                                </div>
                            )}

                            {!foundUser && (
                                <div className="text-center py-5 text-muted">
                                    <i className="bi bi-person-search h1 d-block mb-3"></i>
                                    Search for a user to start a sell request
                                </div>
                            )}
                        </div>
                    </div>
                </div>

                <div className="col-lg-7 col-md-12">
                    <div className="card shadow-sm border-0 h-100">
                        <div className="card-body">
                            <h5 className="card-title font-weight-bold mb-4">Your Recent Requests</h5>
                            <div className="widget-content widget-content-area border-0 p-0">
                                <CoinSellTable data={data} loading={loading} />
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </>
    );
};

export default CoinSellAgent;
