import React, { useEffect, useState } from "react";
import { useDispatch, useSelector } from "react-redux";
import { getAdminUserPosts, deletePost, updatePost } from "../../store/post/post.action";
import { CLOSE_DIALOGUE } from "../../store/dialog/dialog.type";
import { baseURL } from "../../util/config";

const UserAllVideosDialog = () => {
    const { dialog: open, dialogData, type } = useSelector((state) => state.dialog);
    const { post } = useSelector((state) => state.post);
    const [editPost, setEditPost] = useState(null);
    const [editData, setEditData] = useState({ video: "", postImage: "", description: "" });
    const dispatch = useDispatch();

    useEffect(() => {
        if (open && type === "userVideos" && dialogData) {
            dispatch(getAdminUserPosts(dialogData._id));
        }
    }, [open, type, dialogData, dispatch]);

    if (!open || type !== "userVideos") return null;

    const handleDelete = (postId) => {
        if (window.confirm("Are you sure you want to delete this post?")) {
            dispatch(deletePost(postId));
        }
    };

    const handleEdit = (item) => {
        setEditPost(item._id);
        setEditData({
            video: item.video || "",
            postImage: item.postImage || "",
            description: item.description || ""
        });
    };

    const handleUpdate = () => {
        dispatch(updatePost(editPost, editData));
        setEditPost(null);
    };

    return (
        <div className="dialog">
            <div className="w-100">
                <div className="row justify-content-center">
                    <div className="col-xl-9 col-md-11 col-11">
                        <div className="mainDiaogBox">
                            <div className="d-flex justify-content-between align-items-center formHead">
                                <div>
                                    <h2 className="text-theme m0">
                                        Posts &amp; Videos for <b>{dialogData?.name}</b>
                                        {dialogData?.isFake && (
                                            <span className="badge badge-warning ms-2" style={{ fontSize: "0.65rem" }}>Fake</span>
                                        )}
                                    </h2>
                                </div>
                                <div>
                                    <div
                                        className="closeBtn boxCenter"
                                        onClick={() => dispatch({ type: CLOSE_DIALOGUE })}
                                    >
                                        <i className="fa-solid fa-xmark-lg"></i>
                                    </div>
                                </div>
                            </div>

                            <div className="formBody" style={{ maxHeight: "70vh", overflowY: "auto" }}>
                                <div className="table-responsive">
                                    <table className="table table-striped">
                                        <thead>
                                            <tr className="text-center">
                                                <th>#</th>
                                                <th>Media</th>
                                                <th>Type</th>
                                                <th>Description</th>
                                                <th>Date</th>
                                                <th>Action</th>
                                            </tr>
                                        </thead>
                                        <tbody>
                                            {post?.length > 0 ? (
                                                post.map((item, i) => (
                                                    <tr key={item._id} className="text-center">
                                                        <td>{i + 1}</td>
                                                        <td>
                                                            {item.video ? (
                                                                <video
                                                                    src={item.video.startsWith("http") ? item.video : baseURL + item.video}
                                                                    style={{ width: "100px", height: "70px", borderRadius: "4px", objectFit: "cover" }}
                                                                    controls
                                                                />
                                                            ) : item.postImage ? (
                                                                <img
                                                                    src={item.postImage.startsWith("http") ? item.postImage : baseURL + item.postImage}
                                                                    alt="post"
                                                                    style={{ width: "100px", height: "70px", borderRadius: "4px", objectFit: "cover" }}
                                                                />
                                                            ) : (
                                                                <span className="text-muted">No media</span>
                                                            )}
                                                        </td>
                                                        <td>
                                                            {item.video ? (
                                                                <span className="badge badge-info">Video</span>
                                                            ) : (
                                                                <span className="badge badge-secondary">Image</span>
                                                            )}
                                                        </td>
                                                        <td>
                                                            {editPost === item._id ? (
                                                                <input
                                                                    type="text"
                                                                    className="form-control form-control-sm"
                                                                    value={editData.description}
                                                                    onChange={(e) => setEditData({ ...editData, description: e.target.value })}
                                                                />
                                                            ) : (
                                                                <div style={{ maxWidth: "200px", overflow: "hidden", textOverflow: "ellipsis" }}>
                                                                    {item.description || "-"}
                                                                </div>
                                                            )}
                                                            {editPost === item._id && (
                                                                <div className="mt-2">
                                                                    <input
                                                                        type="text"
                                                                        placeholder="Video URL"
                                                                        className="form-control form-control-sm mb-1"
                                                                        value={editData.video}
                                                                        onChange={(e) => setEditData({ ...editData, video: e.target.value })}
                                                                    />
                                                                    <input
                                                                        type="text"
                                                                        placeholder="Image URL"
                                                                        className="form-control form-control-sm"
                                                                        value={editData.postImage}
                                                                        onChange={(e) => setEditData({ ...editData, postImage: e.target.value })}
                                                                    />
                                                                </div>
                                                            )}
                                                        </td>
                                                        <td style={{ whiteSpace: "nowrap" }}>{item.date || new Date(item.createdAt).toLocaleDateString()}</td>
                                                        <td>
                                                            {editPost === item._id ? (
                                                                <div className="d-flex justify-content-center">
                                                                    <button className="btn btn-success btn-sm me-1" onClick={handleUpdate}>
                                                                        <i className="fa-solid fa-check"></i>
                                                                    </button>
                                                                    <button className="btn btn-secondary btn-sm" onClick={() => setEditPost(null)}>
                                                                        <i className="fa-solid fa-xmark"></i>
                                                                    </button>
                                                                </div>
                                                            ) : (
                                                                <div className="d-flex justify-content-center">
                                                                    <button className="btn btn-info btn-sm me-1" onClick={() => handleEdit(item)}>
                                                                        <i className="fa-solid fa-pen-to-square"></i>
                                                                    </button>
                                                                    <button
                                                                        className="btn btn-danger btn-sm"
                                                                        onClick={() => handleDelete(item._id)}
                                                                    >
                                                                        <i className="fa-solid fa-trash-can"></i>
                                                                    </button>
                                                                </div>
                                                            )}
                                                        </td>
                                                    </tr>
                                                ))
                                            ) : (
                                                <tr>
                                                    <td colSpan="6" className="text-center py-4">
                                                        <i className="bi bi-camera-video" style={{ fontSize: "2rem", color: "#ccc" }}></i>
                                                        <p className="mt-2 text-muted">No posts or videos found for this user</p>
                                                    </td>
                                                </tr>
                                            )}
                                        </tbody>
                                    </table>
                                </div>
                            </div>

                            <div className="col-12 mt-4 d-flex justify-content-end p-3">
                                <button type="button" className="btn btn-secondary" onClick={() => dispatch({ type: CLOSE_DIALOGUE })}>Close</button>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    );
};

export default UserAllVideosDialog;
