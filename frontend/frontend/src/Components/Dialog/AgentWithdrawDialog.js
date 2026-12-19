import React, { useState, useEffect } from "react";
import { useDispatch, useSelector } from "react-redux";
import { CLOSE_DIALOGUE } from "../../store/dialog/dialog.type";
import { createAdminRedeem } from "../../store/Redeem/RedeemAction";

const AgentWithdrawDialog = () => {
    const dispatch = useDispatch();
    const { dialog } = useSelector((state) => state.dialog);
    const { admin } = useSelector((state) => state.admin);

    const [paymentGateway, setPaymentGateway] = useState("");
    const [diamond, setDiamond] = useState("");
    const [details, setDetails] = useState("");
    const [error, setError] = useState({
        paymentGateway: "",
        diamond: "",
        details: ""
    });

    const closeDialog = () => {
        dispatch({ type: CLOSE_DIALOGUE });
    };

    const handleSubmit = () => {
        if (!paymentGateway || !diamond || !details) {
            let error = {};
            if (!paymentGateway) error.paymentGateway = "Payment Gateway is required!";
            if (!diamond) error.diamond = "Amount is required!";
            if (!details) error.details = "Description is required!";
            return setError(error);
        }

        if (parseInt(diamond) > admin.wallet) {
            return setError({ diamond: "Insufficient wallet balance!" });
        }

        const data = {
            paymentGateway,
            diamond,
            details
        };

        dispatch(createAdminRedeem(data));
        closeDialog();
    };

    if (!dialog) return null;

    return (
        <div className="modal fade show d-block" tabIndex="-1" role="dialog" style={{ backgroundColor: "rgba(0,0,0,0.5)" }}>
            <div className="modal-dialog modal-dialog-centered" role="document">
                <div className="modal-content shadow-lg" style={{ borderRadius: "15px", border: "none" }}>
                    <div className="modal-header border-0 pb-0">
                        <h5 className="modal-title fw-bold text-dark">Submit Withdrawal Request</h5>
                        <button type="button" className="close" onClick={closeDialog}>
                            <span>&times;</span>
                        </button>
                    </div>
                    <div className="modal-body pt-3">
                        <div className="form-group mb-3">
                            <label className="text-secondary small fw-bold">Payment Gateway</label>
                            <select className="form-control" value={paymentGateway} onChange={(e) => setPaymentGateway(e.target.value)}>
                                <option value="">Select Gateway</option>
                                <option value="PayPal">PayPal</option>
                                <option value="Bank Transfer">Bank Transfer</option>
                                <option value="UPI">UPI</option>
                                <option value="Crypto">Crypto</option>
                            </select>
                            {error.paymentGateway && <span className="text-danger small">{error.paymentGateway}</span>}
                        </div>
                        <div className="form-group mb-3">
                            <label className="text-secondary small fw-bold">Amount ($)</label>
                            <input
                                type="number"
                                className="form-control"
                                placeholder="Enter amount"
                                value={diamond}
                                onChange={(e) => setDiamond(e.target.value)}
                            />
                            {error.diamond && <span className="text-danger small">{error.diamond}</span>}
                            <div className="text-muted small mt-1">Available: ${admin.wallet || 0}</div>
                        </div>
                        <div className="form-group">
                            <label className="text-secondary small fw-bold">Description / Payment Details</label>
                            <textarea
                                className="form-control"
                                rows="3"
                                placeholder="Enter payment details (e.g., account number, email, etc.)"
                                value={details}
                                onChange={(e) => setDetails(e.target.value)}
                            ></textarea>
                            {error.details && <span className="text-danger small">{error.details}</span>}
                        </div>
                    </div>
                    <div className="modal-footer border-0 pt-0">
                        <button type="button" className="btn btn-secondary px-4" onClick={closeDialog}>Cancel</button>
                        <button type="button" className="btn btn-primary px-4" onClick={handleSubmit}>Submit Request</button>
                    </div>
                </div>
            </div>
        </div>
    );
};

export default AgentWithdrawDialog;
