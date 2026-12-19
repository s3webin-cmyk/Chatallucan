import React from "react";
import { useSelector } from "react-redux";
import { setToast } from "../../util/toast";

const InviteGuestDialog = ({ isOpen, onClose }) => {
  const { admin } = useSelector((state) => state.admin);
  const referralCode = admin?.uniqueId || "";
  const registrationLink = `${window.location.origin}/agentRegistration?ref=${referralCode}`;

  const handleCopy = (text, message) => {
    navigator.clipboard.writeText(text).then(() => {
      setToast("success", message);
    }).catch((err) => {
      console.error("Could not copy text: ", err);
      setToast("error", "Failed to copy!");
    });
  };

  if (!isOpen) return null;

  return (
    <div className="modal fade show" style={{ display: "block", backgroundColor: "rgba(0,0,0,0.5)", zIndex: 1060 }}>
      <div className="modal-dialog modal-dialog-centered">
        <div className="modal-content text-white" style={{ backgroundColor: "#1b1b28", border: "1px solid #32325d" }}>
          <div className="modal-header border-0">
            <h5 className="modal-title fw-bold" style={{ color: "#87CEEB" }}>Invite Guest</h5>
            <button type="button" className="close text-white" onClick={onClose} style={{ opacity: 1 }}>
              <span style={{ fontSize: "25px" }}>&times;</span>
            </button>
          </div>
          <div className="modal-body text-center">
            <div className="form-group mb-4">
              <label className="fw-bold mb-3 d-block" style={{ color: "#87CEEB", fontSize: "1.1rem" }}>Your Referral Code</label>
              <div className="d-flex align-items-center justify-content-center bg-white rounded p-2 mb-3">
                <span 
                  className="fw-bold" 
                  style={{ fontSize: "32px", letterSpacing: "4px", color: "#87CEEB", flex: 1 }}
                >
                  {referralCode}
                </span>
                <button 
                  className="btn ms-2" 
                  style={{ backgroundColor: "#87CEEB", color: "white", padding: "10px 15px" }}
                  onClick={() => handleCopy(referralCode, "Referral Code Copied!")}
                >
                  <i className="bi bi-clipboard fs-5"></i>
                </button>
              </div>
              <p className="text-white opacity-75 mt-3">
                Share this code with new users. They must enter it during registration in the mobile app to be linked to your account.
              </p>
            </div>
          </div>
          <div className="modal-footer border-0 justify-content-center pb-4">
            <button 
              type="button" 
              className="btn px-5" 
              style={{ backgroundColor: "#6f42c1", color: "white", borderRadius: "10px" }} 
              onClick={onClose}
            >
              Done
            </button>
          </div>
        </div>
      </div>
    </div>
  );
};

export default InviteGuestDialog;
