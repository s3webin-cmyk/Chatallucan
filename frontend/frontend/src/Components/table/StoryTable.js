import React, { useEffect, useState } from "react";
import { baseURL } from "../../util/config";
import axios from "axios";
import { warning } from "../../util/Alert";
import { setToast } from "../../util/toast";
import dayjs from "dayjs";
import relativeTime from "dayjs/plugin/relativeTime";

dayjs.extend(relativeTime);

const StoryTable = () => {
    const [data, setData] = useState([]);

    useEffect(() => {
        getStories();
    }, []);

    const getStories = () => {
        // Admin needs to see all stories, let's assume we have an endpoint for that or use the same one if it supports admin
        // For now, I'll call the general story endpoint, but in a real scenario, we'd have /story/admin
        axios
            .get("story")
            .then((res) => {
                if (res.data.status) {
                    // Flatten the grouped stories for the table view
                    const allStories = res.data.stories.flatMap(userGroup =>
                        userGroup.stories.map(story => ({
                            ...story,
                            userName: userGroup.name,
                            userImage: userGroup.profileImage,
                            userId: userGroup._id
                        }))
                    );
                    setData(allStories);
                }
            })
            .catch((err) => console.log(err));
    };

    const handleDelete = (id) => {
        warning().then((result) => {
            if (result) {
                axios
                    .delete(`story?storyId=${id}`)
                    .then((res) => {
                        if (res.data.status) {
                            setToast("success", "Story deleted successfully");
                            getStories();
                        } else {
                            setToast("error", res.data.message);
                        }
                    })
                    .catch((err) => console.log(err));
            }
        });
    };

    return (
        <>
            <div className="row layout-top-spacing">
                <div className="col-xl-12 col-lg-12 col-sm-12 col-12">
                    <h4 className="table_title">Stories Management</h4>
                </div>
            </div>
            <div className="row layout-top-spacing">
                <div className="col-xl-12 col-lg-12 col-md-12 col-sm-12 col-12">
                    <div className="table-responsive">
                        <table className="table table-hover" style={{ width: "100%" }}>
                            <thead>
                                <tr>
                                    <th>User</th>
                                    <th>Media</th>
                                    <th>Type</th>
                                    <th>Created At</th>
                                    <th>Views</th>
                                    <th className="text-center">Action</th>
                                </tr>
                            </thead>
                            <tbody>
                                {data.length > 0 ? (
                                    data.map((story, index) => (
                                        <tr key={index}>
                                            <td>
                                                <div className="d-flex align-items-center">
                                                    <img
                                                        src={story.userImage ? (story.userImage.startsWith("http") ? story.userImage : baseURL + story.userImage) : "https://via.placeholder.com/150"}
                                                        alt=""
                                                        className="rounded-circle mr-2"
                                                        style={{ width: "40px", height: "40px", objectFit: "cover" }}
                                                    />
                                                    <span>{story.userName}</span>
                                                </div>
                                            </td>
                                            <td>
                                                {story.image ? (
                                                    <img
                                                        src={story.image.startsWith("http") ? story.image : baseURL + story.image}
                                                        alt="Story"
                                                        className="rounded"
                                                        style={{ width: "60px", height: "80px", objectFit: "cover" }}
                                                    />
                                                ) : story.video ? (
                                                    <div className="position-relative">
                                                        <video
                                                            src={story.video.startsWith("http") ? story.video : baseURL + story.video}
                                                            style={{ width: "60px", height: "80px", objectFit: "cover" }}
                                                            className="rounded"
                                                        />
                                                        <i className="fa-solid fa-play position-absolute top-50 start-50 translate-middle text-white"></i>
                                                    </div>
                                                ) : "N/A"}
                                            </td>
                                            <td>{story.image ? "Image" : "Video"}</td>
                                            <td>{dayjs(story.createdAt).fromNow()}</td>
                                            <td>{story.viewers?.length || 0}</td>
                                            <td className="text-center">
                                                <button
                                                    className="btn btn-danger btn-sm"
                                                    onClick={() => handleDelete(story._id)}
                                                >
                                                    <i className="fa-solid fa-trash-can"></i>
                                                </button>
                                            </td>
                                        </tr>
                                    ))
                                ) : (
                                    <tr>
                                        <td colSpan="6" className="text-center">No Stories Found</td>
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

export default StoryTable;
