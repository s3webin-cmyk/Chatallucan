import React, { useState, useEffect } from "react";
import axios from "axios";
import { Dialog, DialogContent, DialogTitle, IconButton } from "@mui/material";

const AppAdminDialog = ({ isOpen, onClose, onSuccess, editData }) => {
    const [uniqueId, setUniqueId] = useState("");
    const [name, setName] = useState("");
    const [email, setEmail] = useState("");
    const [password, setPassword] = useState("");
    const [error, setError] = useState("");

    useEffect(() => {
        if (editData) {
            setUniqueId(editData.uniqueId || "");
            setName(editData.name || "");
            setEmail(editData.email || "");
            setPassword(""); // Leave password blank for edit unless they want to change it
        }
    }, [editData]);

    const handleSubmit = (e) => {
        e.preventDefault();
        setError("");

        if (!editData && !uniqueId && !email) {
            setError("You must provide either an existing Unique ID to upgrade, or an Email to create a new App Admin.");
            return;
        }

        const data = {};
        if (uniqueId) data.uniqueId = uniqueId;
        if (email) data.email = email;
        if (name) data.name = name;
        if (password) data.password = password;

        if (editData) {
            axios.patch(`/admin/updateAppAdmin/${editData._id}`, data)
                .then((res) => {
                    if (res.data.status) {
                        onSuccess();
                    } else {
                        setError(res.data.message);
                    }
                })
                .catch((err) => setError(err.message || "An error occurred"));
        } else {
            axios.post("/admin/assignAppAdmin", data)
                .then((res) => {
                    if (res.data.status) {
                        onSuccess();
                    } else {
                        setError(res.data.message);
                    }
                })
                .catch((err) => setError(err.message || "An error occurred"));
        }
    };

    return (
        <Dialog open={isOpen} onClose={onClose} fullWidth maxWidth="sm">
            <DialogTitle>
                {editData ? "Edit App Admin" : "Assign / Create App Admin"}
                <IconButton style={{ float: "right" }} onClick={onClose}>
                    <i className="fa-solid fa-xmark"></i>
                </IconButton>
            </DialogTitle>
            <DialogContent>
                <form onSubmit={handleSubmit}>
                    {!editData && (
                        <p className="text-muted">Enter a Unique ID to upgrade an existing user, OR enter Name, Email, and Password to create a brand new App Admin.</p>
                    )}
                    {error && <div className="alert alert-danger">{error}</div>}
                    
                    <div className="form-group mt-3">
                        <label>Existing User Unique ID {!editData && "(Optional)"}</label>
                        <input
                            type="text"
                            className="form-control"
                            value={uniqueId}
                            onChange={(e) => setUniqueId(e.target.value)}
                            placeholder="e.g. 12345678"
                            disabled={!!editData}
                        />
                    </div>
                    <hr />
                    <div className="form-group">
                        <label>Name {!editData && "(Optional)"}</label>
                        <input
                            type="text"
                            className="form-control"
                            value={name}
                            onChange={(e) => setName(e.target.value)}
                            placeholder="Admin Name"
                        />
                    </div>
                    <div className="form-group mt-2">
                        <label>Email ID</label>
                        <input
                            type="email"
                            className="form-control"
                            value={email}
                            onChange={(e) => setEmail(e.target.value)}
                            placeholder="admin@chatallucan.com"
                        />
                    </div>
                    <div className="form-group mt-2">
                        <label>{editData ? "New Password (Optional)" : "Password"}</label>
                        <input
                            type="text"
                            className="form-control"
                            value={password}
                            onChange={(e) => setPassword(e.target.value)}
                            placeholder={editData ? "Leave blank to keep unchanged" : "Assign a password"}
                        />
                    </div>
                    
                    <div className="mt-4 text-right">
                        <button type="button" className="btn btn-secondary mr-2" onClick={onClose}>Cancel</button>
                        <button type="submit" className="btn btn-primary">Save changes</button>
                    </div>
                </form>
            </DialogContent>
        </Dialog>
    );
};

export default AppAdminDialog;
