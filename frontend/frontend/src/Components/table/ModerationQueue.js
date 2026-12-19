import React, { useEffect, useState } from "react";
import axios from "axios";
import { setToast } from "../../util/toast";
import { warning } from "../../util/Alert";
import dayjs from "dayjs";
import relativeTime from "dayjs/plugin/relativeTime";
import { baseURL } from "../../util/config";

dayjs.extend(relativeTime);

const ModerationQueue = () => {
    const [posts, setPosts] = useState([]);
    const [loading, setLoading] = useState(false);

    useEffect(() => {
        fetchFlagged();
    }, []);

    const fetchFlagged = () => {
        setLoading(true);
        axios
            .get("post/admin/flagged")
            .then((res) => {
                if (res.data.status) setPosts(res.data.posts || []);
            })
            .catch((err) => console.log(err))
            .finally(() => setLoading(false));
    };

    const handleApprove = async (postId) => {
        await axios.put(`post/admin/moderate/${postId}`, { isFlagged: false });
        setToast("success", "Post approved");
        fetchFlagged();
    };

    const handleRemove = (postId) => {
        warning().then((result) => {
            if (result) {
                axios.delete(`post?postId=${postId}`).then((res) => {
                    if (res.data.status) {
                        setToast("success", "Post removed");
                        fetchFlagged();
                    }
                });
            }
        });
    };

    const MediaCell = ({ post }) => {
        if (post.video) {
            return (
                <video
                    src={post.video.startsWith("http") ? post.video : baseURL + post.video}
                    style={{ width: 80, height: 80, objectFit: "cover", borderRadius: 6 }}
                    muted
                />
            );
        }
        if (post.postImage) {
            return (
                <img
                    src={post.postImage.startsWith("http") ? post.postImage : baseURL + post.postImage}
                    alt="post"
                    style={{ width: 80, height: 80, objectFit: "cover", borderRadius: 6 }}
                />
            );
        }
        return <span className="text-muted">—</span>;
    };

    return (
        <>
            <div className="row layout-top-spacing">
                <div className="col-xl-12">
                    <div className="d-flex justify-content-between align-items-center">
                        <h4 className="table_title">🚨 Content Moderation Queue</h4>
                        <span className="badge bg-danger fs-6">{posts.length} Flagged</span>
                    </div>
                </div>
            </div>

            <div className="row layout-top-spacing">
                <div className="col-12">
                    {loading ? (
                        <div className="text-center py-4"><div className="spinner-border text-danger" /></div>
                    ) : (
                        <div className="table-responsive">
                            <table className="table table-hover align-middle">
                                <thead>
                                    <tr>
                                        <th>#</th>
                                        <th>Media</th>
                                        <th>User</th>
                                        <th>Risk Score</th>
                                        <th>Reasons</th>
                                        <th>Uploaded</th>
                                        <th className="text-center">Actions</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {posts.length > 0 ? (
                                        posts.map((post, i) => (
                                            <tr key={post._id}>
                                                <td>{i + 1}</td>
                                                <td><MediaCell post={post} /></td>
                                                <td>
                                                    <div className="d-flex align-items-center">
                                                        <img
                                                            src={post.userId?.profileImage
                                                                ? (post.userId.profileImage.startsWith("http")
                                                                    ? post.userId.profileImage
                                                                    : baseURL + post.userId.profileImage)
                                                                : "https://via.placeholder.com/36"}
                                                            className="rounded-circle mr-2"
                                                            style={{ width: 36, height: 36, objectFit: "cover" }}
                                                            alt=""
                                                        />
                                                        <span className="ml-2">{post.userId?.name || "—"}</span>
                                                    </div>
                                                </td>
                                                <td>
                                                    <div className="d-flex align-items-center gap-2">
                                                        <div
                                                            className="progress flex-grow-1"
                                                            style={{ height: 8 }}
                                                        >
                                                            <div
                                                                className="progress-bar bg-danger"
                                                                style={{ width: `${(post.moderationScore * 100).toFixed(0)}%` }}
                                                            />
                                                        </div>
                                                        <small>{(post.moderationScore * 100).toFixed(0)}%</small>
                                                    </div>
                                                </td>
                                                <td>
                                                    {(post.moderationReasons || []).map((r, idx) => (
                                                        <span key={idx} className="badge bg-warning text-dark me-1">{r}</span>
                                                    ))}
                                                </td>
                                                <td>{dayjs(post.createdAt).fromNow()}</td>
                                                <td className="text-center">
                                                    <button
                                                        className="btn btn-success btn-sm me-2"
                                                        onClick={() => handleApprove(post._id)}
                                                        title="Approve (remove flag)"
                                                    >
                                                        <i className="fa-solid fa-check-lg" /> Approve
                                                    </button>
                                                    <button
                                                        className="btn btn-danger btn-sm"
                                                        onClick={() => handleRemove(post._id)}
                                                        title="Delete post"
                                                    >
                                                        <i className="fa-solid fa-trash-can" /> Remove
                                                    </button>
                                                </td>
                                            </tr>
                                        ))
                                    ) : (
                                        <tr>
                                            <td colSpan="7" className="text-center py-4">
                                                <i className="fa-solid fa-shield-halved fs-2 text-success d-block mb-2" />
                                                No flagged content — all clear!
                                            </td>
                                        </tr>
                                    )}
                                </tbody>
                            </table>
                        </div>
                    )}
                </div>
            </div>
        </>
    );
};

export default ModerationQueue;
