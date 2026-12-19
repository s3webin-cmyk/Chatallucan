import React, { useEffect, useState } from "react";
import axios from "axios";
import { Link } from "react-router-dom";
import dayjs from "dayjs";
import { setToast } from "../../util/toast";
import { warning } from "../../util/Alert";

const AllPostsTable = () => {
    const [data, setData] = useState([]);

    useEffect(() => {
        fetchPosts();
    }, []);

    const fetchPosts = () => {
        axios.get("/post/admin/all")
            .then((res) => {
                if (res.data.status) {
                    setData(res.data.posts);
                }
            })
            .catch((err) => console.log(err));
    };

    const handleDelete = async (postId) => {
        const result = await warning("Delete this post?");
        if (result.isConfirmed) {
            axios.delete(`/post?postId=${postId}`)
                .then((res) => {
                    if (res.data.status) {
                        setToast("success", "Post deleted");
                        fetchPosts();
                    } else {
                        setToast("error", res.data.message);
                    }
                })
                .catch((err) => console.log(err));
        }
    };

    return (
        <>
            <div className="page-title">
                <div className="row">
                    <div className="col-12 col-md-6 order-md-1 order-last">
                        <h3 className="mb-3 text-white">All User Posts</h3>
                    </div>
                    <div className="col-12 col-md-6 order-md-2 order-first">
                        <nav aria-label="breadcrumb" className="breadcrumb-header float-start float-lg-end">
                            <ol className="breadcrumb">
                                <li className="breadcrumb-item">
                                    <Link to="/admin/dashboard" className="text-danger">
                                        Dashboard
                                    </Link>
                                </li>
                                <li className="breadcrumb-item active text-white" aria-current="page">
                                    All Posts
                                </li>
                            </ol>
                        </nav>
                    </div>
                </div>
            </div>

            <div className="row">
                <div className="col-12">
                    <div className="card">
                        <div className="card-header">
                            <h4 className="card-title">Global Feed Moderation</h4>
                        </div>
                        <div className="card-body">
                            <table className="table table-striped table-bordered text-center">
                                <thead>
                                    <tr>
                                        <th>No.</th>
                                        <th>Author</th>
                                        <th>Content</th>
                                        <th>Description</th>
                                        <th>Likes/Comments</th>
                                        <th>Date</th>
                                        <th>Action</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {data.length > 0 ? (
                                        data.map((post, index) => (
                                            <tr key={post._id}>
                                                <td>{index + 1}</td>
                                                <td>
                                                    <div className="d-flex align-items-center justify-content-center">
                                                        <img
                                                            src={post.userId?.profileImage || ""}
                                                            alt=""
                                                            width="40"
                                                            height="40"
                                                            className="rounded-circle mr-2"
                                                        />
                                                        <div>
                                                            <b>{post.userId?.name}</b>
                                                            <div>{post.userId?.uniqueId}</div>
                                                        </div>
                                                    </div>
                                                </td>
                                                <td>
                                                    {post.video ? (
                                                        <video src={post.video} width="80" height="80" controls />
                                                    ) : (
                                                        <img src={post.postImage} alt="Post" width="80" height="80" style={{ objectFit: "cover" }} />
                                                    )}
                                                </td>
                                                <td>{post.description || "-"}</td>
                                                <td>
                                                    <div className="text-info"><i className="bi bi-heart-fill"></i> {post.like}</div>
                                                    <div className="text-warning"><i className="bi bi-chat-dots-fill"></i> {post.comment}</div>
                                                </td>
                                                <td>{dayjs(post.createdAt).format("DD MMM YYYY HH:mm")}</td>
                                                <td>
                                                    <button
                                                        className="btn btn-danger btn-sm"
                                                        onClick={() => handleDelete(post._id)}
                                                    >
                                                        <i className="bi bi-trash"></i> Delete
                                                    </button>
                                                </td>
                                            </tr>
                                        ))
                                    ) : (
                                        <tr>
                                            <td colSpan="7">No posts found</td>
                                        </tr>
                                    )}
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </div>
        </>
    );
};

export default AllPostsTable;
