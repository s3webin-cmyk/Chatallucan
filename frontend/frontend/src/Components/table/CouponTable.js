import React, { useState, useEffect } from "react";
import axios from "axios";
import { baseURL, secretKey } from "../../util/config";
import dayjs from "dayjs";
import { ToastContainer, toast } from 'react-toastify';

const CouponTable = () => {
  const [data, setData] = useState([]);
  const [code, setCode] = useState("");
  const [discountAmount, setDiscountAmount] = useState("");
  const [expirationDate, setExpirationDate] = useState("");
  const [maxUsage, setMaxUsage] = useState("");

  const fetchData = async () => {
    try {
      const res = await axios.get(`${baseURL}coupon/`, { headers: { key: secretKey } });
      if (res.data.status) {
        setData(res.data.coupons);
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
      const res = await axios.post(`${baseURL}coupon/create`, {
        code, discountAmount, expirationDate, maxUsage
      }, { headers: { key: secretKey } });
      if (res.data.status) {
        toast.success("Coupon created successfully!");
        fetchData();
      } else {
        toast.error(res.data.message || "Failed to create coupon");
      }
    } catch (error) {
      toast.error("Error creating coupon");
    }
  };

  return (
    <>
      <div className="row justify-content-between align-items-center mb-3">
        <div className="col-12 col-md-4">
          <h5 className="mb-0">Coupons Management</h5>
        </div>
      </div>
      <div className="row mb-4">
        <div className="col-12">
          <div className="card">
            <div className="card-body">
              <h6>Create New Coupon</h6>
              <div className="d-flex gap-2">
                <input type="text" placeholder="Code" className="form-control" value={code} onChange={(e) => setCode(e.target.value)} />
                <input type="number" placeholder="Discount Amount" className="form-control" value={discountAmount} onChange={(e) => setDiscountAmount(e.target.value)} />
                <input type="date" className="form-control" value={expirationDate} onChange={(e) => setExpirationDate(e.target.value)} />
                <input type="number" placeholder="Max Usage" className="form-control" value={maxUsage} onChange={(e) => setMaxUsage(e.target.value)} />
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
                      <th>Code</th>
                      <th>Discount</th>
                      <th>Used / Max</th>
                      <th>Expiration</th>
                      <th>Status</th>
                    </tr>
                  </thead>
                  <tbody>
                    {data.map((item) => (
                      <tr key={item._id}>
                        <td>{item.code}</td>
                        <td>{item.discountAmount}</td>
                        <td>{item.usageCount} / {item.maxUsage}</td>
                        <td>{dayjs(item.expirationDate).format("DD MMM YYYY")}</td>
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

export default CouponTable;
