import React, { useEffect, useState } from "react";
import axios from "axios";
import dayjs from "dayjs";
import relativeTime from "dayjs/plugin/relativeTime";
import { baseURL } from "../../util/config";

dayjs.extend(relativeTime);

const statusBadge = {
    pending: "bg-warning text-dark",
    active: "bg-success",
    ended: "bg-secondary",
};

const PKBattleTable = () => {
    const [data, setData] = useState([]);
    const [filter, setFilter] = useState("all");

    useEffect(() => {
        fetchBattles();
    }, [filter]);

    const fetchBattles = () => {
        const params = filter !== "all" ? `?status=${filter}` : "";
        axios
            .get(`pkBattle/admin/all${params}`)
            .then((res) => {
                if (res.data.status) setData(res.data.battles);
            })
            .catch((err) => console.log(err));
    };

    const UserCell = ({ user }) => (
        <div className="d-flex align-items-center">
            <img
                src={user?.profileImage
                    ? (user.profileImage.startsWith("http") ? user.profileImage : baseURL + user.profileImage)
                    : "https://via.placeholder.com/36"}
                alt=""
                className="rounded-circle mr-2"
                style={{ width: 36, height: 36, objectFit: "cover" }}
            />
            <span className="ml-2">{user?.name || "—"}</span>
        </div>
    );

    return (
        <>
            <div className="row layout-top-spacing">
                <div className="col-xl-12">
                    <div className="d-flex justify-content-between align-items-center">
                        <h4 className="table_title">PK Battles</h4>
                        <select className="form-select w-auto" value={filter} onChange={(e) => setFilter(e.target.value)}>
                            <option value="all">All</option>
                            <option value="pending">Pending</option>
                            <option value="active">Active</option>
                            <option value="ended">Ended</option>
                        </select>
                    </div>
                </div>
            </div>

            <div className="row layout-top-spacing">
                <div className="col-12">
                    <div className="table-responsive">
                        <table className="table table-hover">
                            <thead>
                                <tr>
                                    <th>#</th>
                                    <th>Host A</th>
                                    <th>💎 A</th>
                                    <th>Host B</th>
                                    <th>💎 B</th>
                                    <th>Status</th>
                                    <th>Duration</th>
                                    <th>Started</th>
                                </tr>
                            </thead>
                            <tbody>
                                {data.length > 0 ? (
                                    data.map((battle, i) => (
                                        <tr key={battle._id}>
                                            <td>{i + 1}</td>
                                            <td><UserCell user={battle.hostA?.userId} /></td>
                                            <td><strong>{battle.hostA?.diamonds ?? 0}</strong></td>
                                            <td><UserCell user={battle.hostB?.userId} /></td>
                                            <td><strong>{battle.hostB?.diamonds ?? 0}</strong></td>
                                            <td>
                                                <span className={`badge ${statusBadge[battle.status] || "bg-secondary"}`}>
                                                    {battle.status}
                                                </span>
                                            </td>
                                            <td>{battle.durationMinutes} min</td>
                                            <td>{battle.startedAt ? dayjs(battle.startedAt).fromNow() : "—"}</td>
                                        </tr>
                                    ))
                                ) : (
                                    <tr>
                                        <td colSpan="8" className="text-center">No battles found</td>
                                    </tr>
                                )}
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </>
    );
};

export default PKBattleTable;
