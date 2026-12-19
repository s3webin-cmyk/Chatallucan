import React, { useState, useEffect } from "react";
import axios from "axios";
import { baseURL, secretKey } from "../../util/config";
import dayjs from "dayjs";
import { toast } from 'react-toastify';

const MonthlyCardTable = () => {
  const [data, setData] = useState([]);
  const [planName, setPlanName] = useState("");
  const [price, setPrice] = useState("");
  const [durationDays, setDurationDays] = useState("30");
  const [dailyCoinReward, setDailyCoinReward] = useState("");

  const fetchData = async () => {
    try {
      const res = await axios.get(`${baseURL}monthlyCard/`, { headers: { key: secretKey } });
      if (res.data.status) {
        setData(res.data.cards);
      }
    } catch (error) {
      console.log(error);
    }
  };

  useEffect(() => {
    fetchData();
  }, []);

  const handleCreate = async () => {
    try {
      const res = await axios.post(`${baseURL}monthlyCard/create`, {
        planName, price, durationDays, dailyCoinReward
      }, { headers: { key: secretKey } });
      if (res.data.status) {
        toast.success("Monthly Card plan created successfully!");
        fetchData();
      } else {
        toast.error(res.data.message || "Failed to create monthly card plan");
      }
    } catch (error) {
      toast.error("Error creating monthly card plan");
    }
  };

  return (
    <>
      <div className="row justify-content-between align-items-center mb-3">
        <div className="col-12 col-md-4">
          <h5 className="mb-0">Monthly Cards Management</h5>
        </div>
      </div>
      <div className="row mb-4">
        <div className="col-12">
          <div className="card">
            <div className="card-body">
              <h6>Create New VIP Plan</h6>
              <div className="d-flex gap-2">
                <input type="text" placeholder="Plan Name" className="form-control" value={planName} onChange={(e) => setPlanName(e.target.value)} />
                <input type="number" placeholder="Price ($)" className="form-control" value={price} onChange={(e) => setPrice(e.target.value)} />
                <input type="number" placeholder="Duration (Days)" className="form-control" value={durationDays} onChange={(e) => setDurationDays(e.target.value)} />
                <input type="number" placeholder="Daily Coin Reward" className="form-control" value={dailyCoinReward} onChange={(e) => setDailyCoinReward(e.target.value)} />
                <button className="btn btn-primary" onClick={handleCreate}>Create</button>
              </div>
            </div>
          </div>
        </div>
      </div>
      <div className="row">
        <div className="col-12">
          <div className="card">
            <div className="card-body p-0">
              <div className="table-responsive">
                <table className="table table-hover mb-0">
                  <thead className="table-light">
                    <tr>
                      <th>Plan Name</th>
                      <th>Price</th>
                      <th>Duration</th>
                      <th>Daily Coins</th>
                      <th>Status</th>
                    </tr>
                  </thead>
                  <tbody>
                    {data.map((item) => (
                      <tr key={item._id}>
                        <td>{item.planName}</td>
                        <td>${item.price}</td>
                        <td>{item.durationDays} Days</td>
                        <td>{item.dailyCoinReward}</td>
                        <td>{item.isActive ? "Active" : "Inactive"}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
          </div>
        </div>
      </div>
    </>
  );
};

export default MonthlyCardTable;
