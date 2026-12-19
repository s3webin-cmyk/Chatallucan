import React, { useEffect, useState } from "react";
import { useDispatch, useSelector } from "react-redux";
import { CLOSE_DIALOGUE } from "../../store/dialog/dialog.type";
import { createAdmin, editAdmin } from "../../store/Admin/admin.action";
import { setToast } from "../../util/toast";

const AdminDialog = () => {
  const dispatch = useDispatch();
  const { dialog: dialogueView, dialogData: dialogueData } = useSelector((state) => state.dialog);
  const { admin } = useSelector((state) => state.admin);

  const [name, setName] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [role, setRole] = useState(2); // Default to Agent
  const [wallet, setWallet] = useState(0);
  const [errors, setErrors] = useState({});

  useEffect(() => {
    if (dialogueData) {
      setName(dialogueData.name || "");
      setEmail(dialogueData.email || "");
      setRole(dialogueData.role || 2);
      setWallet(dialogueData.wallet || 0);
      setPassword("");
    } else {
      setName("");
      setEmail("");
      setRole(admin?.role === 1 ? 2 : 1); // If Admin creates, default to Agent. If SuperAdmin, default to Admin.
      setWallet(0);
      setPassword("");
    }
    setErrors({});
  }, [dialogueData, dialogueView, admin]);

  const handleSubmit = (e) => {
    e.preventDefault();
    let errorObj = {};
    if (!name) errorObj.name = "Name is required";
    if (!email) errorObj.email = "Email is required";
    if (!dialogueData && !password) errorObj.password = "Password is required";

    if (Object.keys(errorObj).length > 0) {
      setErrors(errorObj);
      return;
    }

    const data = { name, email, role };
    if (admin?.role === 0) data.wallet = Number(wallet);
    if (password) data.password = password;

    if (dialogueData) {
      dispatch(editAdmin(data, dialogueData._id));
    } else {
      dispatch(createAdmin(data));
    }
    dispatch({ type: CLOSE_DIALOGUE });
  };

  if (!dialogueView) return null;

  return (
    <div className="modal fade show" style={{ display: "block", backgroundColor: "rgba(0,0,0,0.5)" }}>
      <div className="modal-dialog modal-dialog-centered">
        <div className="modal-content">
          <div className="modal-header">
            <h5 className="modal-title">
              {dialogueData ? (admin?.role === 1 ? "Edit Agent" : "Edit Admin/Agent") : (admin?.role === 1 ? "Add Agent" : "Add Admin/Agent")}
            </h5>
            <button
              type="button"
              className="close"
              onClick={() => dispatch({ type: CLOSE_DIALOGUE })}
            >
              <span style={{ fontSize: "25px" }}>&times;</span>
            </button>
          </div>
          <form onSubmit={handleSubmit}>
            <div className="modal-body">
              {dialogueData && (
                <div className="form-group mb-3">
                  <label>Referral Code</label>
                  <input
                    type="text"
                    className="form-control"
                    value={dialogueData.uniqueId}
                    readOnly
                    disabled
                  />
                </div>
              )}
              <div className="form-group mb-3">
                <label>Name</label>
                <input
                  type="text"
                  className="form-control"
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  placeholder="Enter Name"
                />
                {errors.name && <small className="text-danger">{errors.name}</small>}
              </div>
              <div className="form-group mb-3">
                <label>Email</label>
                <input
                  type="email"
                  className="form-control"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="Enter Email"
                />
                {errors.email && <small className="text-danger">{errors.email}</small>}
              </div>
              <div className="form-group mb-3">
                <label>{dialogueData ? "New Password (Optional)" : "Password"}</label>
                <input
                  type="password"
                  className="form-control"
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder={dialogueData ? "Leave blank to keep current" : "Enter Password"}
                />
                {!dialogueData && errors.password && <small className="text-danger">{errors.password}</small>}
              </div>
              {admin?.role === 0 ? (
                <div className="form-group mb-3">
                  <label>Role</label>
                  <select
                    className="form-control"
                    value={role}
                    onChange={(e) => setRole(parseInt(e.target.value))}
                  >
                    <option value={1}>Admin</option>
                    <option value={2}>Agent</option>
                  </select>
                </div>
              ) : (
                <div className="form-group mb-3">
                  <label>Role</label>
                  <input type="text" className="form-control" value="Agent" readOnly disabled />
                </div>
              )}
              {admin?.role === 0 && (
                <div className="form-group mb-3">
                  <label>Wallet Balance ($)</label>
                  <input
                    type="number"
                    className="form-control"
                    value={wallet}
                    onChange={(e) => setWallet(e.target.value)}
                    placeholder="Enter Wallet Balance"
                  />
                </div>
              )}
            </div>
            <div className="modal-footer">
              <button
                type="button"
                className="btn btn-secondary"
                onClick={() => dispatch({ type: CLOSE_DIALOGUE })}
              >
                Cancel
              </button>
              <button type="submit" className="btn btn-primary">
                {dialogueData ? "Update" : "Save"}
              </button>
            </div>
          </form>
        </div>
      </div>
    </div>
  );
};

export default AdminDialog;
