import React, { useEffect, useState, useRef } from "react";
import axios from "axios";
import dayjs from "dayjs";
import { Link } from "react-router-dom";
import { setToast } from "../../util/toast";
import { warning } from "../../util/Alert";
import $ from "jquery";

const MusicTable = () => {
    const [data, setData] = useState([]);
    const [title, setTitle] = useState("");
    const [singer, setSinger] = useState("");
    const [audioFile, setAudioFile] = useState(null);
    const audioRef = useRef(null);

    // Assuming adminId is needed (from existing controller logic, though not explicitly required in routes, usually good practice)
    const admin = JSON.parse(localStorage.getItem("admin"));
    const adminId = admin?._id;

    useEffect(() => {
        fetchMusic();
    }, []);

    const fetchMusic = () => {
        axios.get(`/music/list?userId=${adminId}`)
            .then((res) => {
                if (res.data.status) {
                    setData(res.data.music);
                }
            })
            .catch((err) => console.log(err));
    };

    const handleUpload = () => {
        if (!title || !audioFile) {
            setToast("error", "Title and Audio File are required");
            return;
        }

        const formData = new FormData();
        formData.append("title", title);
        formData.append("singer", singer);
        formData.append("userId", adminId); // Using adminId as the uploader
        formData.append("audioFile", audioFile);

        axios.post("/music/upload", formData)
            .then((res) => {
                if (res.data.status) {
                    setToast("success", "Music uploaded successfully");
                    fetchMusic();
                    // Reset form
                    setTitle("");
                    setSinger("");
                    setAudioFile(null);
                    if (audioRef.current) audioRef.current.value = "";
                    $("#uploadMusicModal").modal("hide");
                } else {
                    setToast("error", res.data.message);
                }
            })
            .catch((err) => console.log(err));
    };

    const handleDelete = async (musicId) => {
        const result = await warning("Delete Music?");
        if (result.isConfirmed) {
            axios.delete(`/music?musicId=${musicId}`)
                .then((res) => {
                    if (res.data.status) {
                        setToast("success", "Music deleted");
                        fetchMusic();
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
                        <h3 className="mb-3 text-white">Music Management</h3>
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
                                    Music
                                </li>
                            </ol>
                        </nav>
                    </div>
                </div>
            </div>

            <div className="row">
                <div className="col-12">
                    <div className="card">
                        <div className="card-header d-flex justify-content-between align-items-center">
                            <h4 className="card-title">Live Room Background Music</h4>
                            <button
                                className="btn btn-danger"
                                data-toggle="modal"
                                data-target="#uploadMusicModal"
                            >
                                <i className="bi bi-cloud-upload"></i> Upload Music
                            </button>
                        </div>
                        <div className="card-body">
                            <table className="table table-striped table-bordered text-center">
                                <thead>
                                    <tr>
                                        <th>No.</th>
                                        <th>Title</th>
                                        <th>Singer</th>
                                        <th>Preview</th>
                                        <th>Uploaded Date</th>
                                        <th>Action</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {data.length > 0 ? (
                                        data.map((music, index) => (
                                            <tr key={music._id}>
                                                <td>{index + 1}</td>
                                                <td className="fw-bold">{music.title}</td>
                                                <td>{music.singer || "Unknown"}</td>
                                                <td>
                                                    <audio controls src={music.music} style={{ height: "35px" }} />
                                                </td>
                                                <td>{dayjs(music.createdAt).format("DD MMM YYYY")}</td>
                                                <td>
                                                    <button
                                                        className="btn btn-danger btn-sm"
                                                        onClick={() => handleDelete(music._id)}
                                                    >
                                                        <i className="bi bi-trash"></i> Delete
                                                    </button>
                                                </td>
                                            </tr>
                                        ))
                                    ) : (
                                        <tr>
                                            <td colSpan="6">No music found</td>
                                        </tr>
                                    )}
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </div>

            {/* Upload Music Modal */}
            <div className="modal fade" id="uploadMusicModal" tabIndex="-1" aria-labelledby="uploadMusicModalLabel" aria-hidden="true">
                <div className="modal-dialog">
                    <div className="modal-content">
                        <div className="modal-header">
                            <h5 className="modal-title text-white" id="uploadMusicModalLabel">Upload New Music</h5>
                            <button type="button" className="close" data-dismiss="modal" aria-label="Close">
                                <span aria-hidden="true">&times;</span>
                            </button>
                        </div>
                        <div className="modal-body">
                            <div className="form-group">
                                <label className="text-white">Title <span className="text-danger">*</span></label>
                                <input
                                    type="text"
                                    className="form-control"
                                    value={title}
                                    onChange={(e) => setTitle(e.target.value)}
                                    placeholder="Song Title"
                                />
                            </div>
                            <div className="form-group mt-3">
                                <label className="text-white">Singer (Optional)</label>
                                <input
                                    type="text"
                                    className="form-control"
                                    value={singer}
                                    onChange={(e) => setSinger(e.target.value)}
                                    placeholder="Artist Name"
                                />
                            </div>
                            <div className="form-group mt-3">
                                <label className="text-white">Audio File (.mp3) <span className="text-danger">*</span></label>
                                <input
                                    type="file"
                                    className="form-control"
                                    accept="audio/mp3,audio/wav,audio/mpeg"
                                    onChange={(e) => setAudioFile(e.target.files[0])}
                                    ref={audioRef}
                                />
                            </div>
                        </div>
                        <div className="modal-footer">
                            <button type="button" className="btn btn-secondary" data-dismiss="modal">Close</button>
                            <button type="button" className="btn btn-danger" onClick={handleUpload}>Upload</button>
                        </div>
                    </div>
                </div>
            </div>
        </>
    );
};

export default MusicTable;
