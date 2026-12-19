import React, { useState, useEffect } from "react";
import { useDispatch, useSelector } from "react-redux";
import { editUser } from "../../store/user/user.action";
import { addPost } from "../../store/post/post.action";
import { CLOSE_DIALOGUE } from "../../store/dialog/dialog.type";

const UserVideoDialog = () => {
    const [video, setVideo] = useState(null);
    const [videoPath, setVideoPath] = useState("");
    const [description, setDescription] = useState("");
    const [error, setError] = useState("");

    const { dialog: open, dialogData, type } = useSelector((state) => state.dialog);
    const dispatch = useDispatch();

    useEffect(() => {
        if (dialogData) {
            setVideoPath(dialogData.video || "");
            setVideo(null);
            setDescription("");
            setError("");
        }
    }, [dialogData]);

    const handleSubmit = () => {
        if (!video) {
            return setError("Please select a video file");
        }

        const formData = new FormData();
        formData.append("video", video);
        formData.append("userId", dialogData._id);
        formData.append("description", description || `Video post by ${dialogData.name}`);

        dispatch(addPost(formData));
        dispatch({ type: CLOSE_DIALOGUE });
    };

    const handleVideo = (e) => {
        const file = e.target.files[0];
        if (file) {
            if (file.size > 100 * 1024 * 1024) { // 100MB limit
                return setError("Video size should be less than 100MB");
            }
            setVideo(file);
            setVideoPath(URL.createObjectURL(file));
            setError("");
        }
    };

    if (!open || type !== "uploadVideo") return null;

    return (
        <div className="dialog">
            <div className="w-100">
                <div className="row justify-content-center">
                    <div className="col-xl-4 col-md-6 col-11">
                        <div className="mainDiaogBox">
                            <div className="d-flex justify-content-between align-items-center formHead">
                                <div>
                                    <h2 className="text-theme m0">Upload User Video</h2>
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

                            <div className="row align-items-start formBody">
                                <div className="col-12">
                                    <p className="mb-2">User: <strong>{dialogData?.name}</strong></p>
                                    <div className="inputData text flex-row justify-content-start text-start mt-3">
                                        <label className="ms-2 order-1">Select Video File</label>
                                        <input
                                            type="file"
                                            accept="video/*"
                                            className="form-control"
                                            onChange={handleVideo}
                                        />
                                        {error && <p className="errorMessage text-start">{error}</p>}
                                    </div>

                                    <div className="inputData text flex-row justify-content-start text-start mt-3">
                                        <label className="ms-2 order-1">Description (Optional)</label>
                                        <input
                                            type="text"
                                            className="form-control"
                                            placeholder="Enter video description"
                                            value={description}
                                            onChange={(e) => setDescription(e.target.value)}
                                        />
                                    </div>
                                </div>

                                {videoPath && (
                                    <div className="col-12 mt-3">
                                        <label className="form-label">Preview / Current Video</label>
                                        <div className="video_preview" style={{ width: "100%", height: "200px", borderRadius: "8px", overflow: "hidden", backgroundColor: "#000" }}>
                                            <video src={videoPath} controls style={{ width: "100%", height: "100%" }} />
                                        </div>
                                    </div>
                                )}

                                <div className="col-12 mt-4 d-flex justify-content-end">
                                    <button type="button" className="btn btn-secondary me-2" onClick={() => dispatch({ type: CLOSE_DIALOGUE })}>Close</button>
                                    <button type="button" className="btn btn-primary" onClick={handleSubmit}>Upload</button>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    );
};

export default UserVideoDialog;
