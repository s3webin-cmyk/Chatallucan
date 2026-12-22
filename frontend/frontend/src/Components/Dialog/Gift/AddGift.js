import React, { useState } from "react";
import { useHistory } from "react-router-dom";
import ReactDropzone from "react-dropzone";
import { connect } from "react-redux";
import { createGift } from "../../../store/Gift/gift.action";

const AddGift = (props) => {
  const [name, setName] = useState("");
  const [badge, setBadge] = useState("");
  const [category, setCategory] = useState("gift");
  const [coin, setCoin] = useState("");
  const [images, setImages] = useState([]);
  const [animFile, setAnimFile] = useState(null);
  const [animationStyle, setAnimationStyle] = useState("pulse_aura");
  const [platFormType, setPlatFormType] = useState("2");
  const [errors, setError] = useState({ image: "", coin: "", name: "" });

  const history = useHistory();

  const handleSubmit = async (e) => {
    if (e) e.preventDefault();
    const errs = {};
    if (!name.trim()) errs.name = "Gift Name is Required!";
    if (!coin || Number(coin) < 0 || !/^\d+$/.test(String(coin))) {
      errs.coin = "Valid Coin / Diamond price is required!";
    }
    if (images.length === 0) errs.image = "Please select an Image!";
    if (Object.keys(errs).length > 0) {
      return setError(errs);
    }

    const formData = new FormData();
    formData.append("name", name.trim());
    formData.append("badge", badge.trim().toUpperCase());
    formData.append("category", category);
    formData.append("coin", String(coin));
    formData.append("platFormType", String(platFormType));
    formData.append("animationStyle", animationStyle);
    for (let i = 0; i < images.length; i++) {
      formData.append("image", images[i]);
    }
    if (animFile) {
      formData.append("animation", animFile);
    }

    const res = await props.createGift(formData);
    if (res && res.status) {
      history.push("/admin/gift");
    }
  };

  const onPreviewDrop = (files) => {
    setError({ ...errors, image: "" });
    files.map((file) =>
      Object.assign(file, { preview: URL.createObjectURL(file) })
    );
    setImages(images.concat(files));
  };

  const removeImage = (file) => {
    if (file.preview) {
      setImages(images.filter((ele) => ele.preview !== file.preview));
    }
  };

  return (
    <>
      <div className="row layout-top-spacing align-items-center">
        <div className="col-xl-6 col-md-6 col-sm-12 col-12">
          <h4 className="table_title">Add Gift</h4>
        </div>
        <div className="col-xl-6 col-md-6 col-sm-12 col-12 text-end">
          <button className="btn btn-primary" onClick={() => history.goBack()}>
            <i className="fa-solid fa-angles-left text-white fs-4" />
          </button>
        </div>
      </div>
      <div className="row mt-4">
        <div className="col">
          <div className="card" style={{ borderRadius: "15px" }}>
            <div className="card-body card-overflow">
              <form onSubmit={handleSubmit}>
                <div className="row">
                  <div className="col-md-4 mb-3">
                    <label>Gift Name</label>
                    <input
                      type="text"
                      className="form-control"
                      placeholder="e.g. Diamond Crown"
                      value={name}
                      onChange={(e) => {
                        setName(e.target.value);
                        setError({ ...errors, name: "" });
                      }}
                    />
                    {errors.name && <span className="text-danger">{errors.name}</span>}
                  </div>
                  <div className="col-md-4 mb-3">
                    <label>Badge Tag (Optional)</label>
                    <input
                      type="text"
                      className="form-control"
                      placeholder="HOT / VIP / MYTHIC"
                      value={badge}
                      onChange={(e) => setBadge(e.target.value)}
                    />
                  </div>
                  <div className="col-md-4 mb-3">
                    <label>Category</label>
                    <select
                      className="form-control"
                      value={category}
                      onChange={(e) => setCategory(e.target.value)}
                    >
                      <option value="gift">Gift (Main)</option>
                      <option value="activity">Activity</option>
                      <option value="intimacy">Intimacy</option>
                      <option value="playful">Playful</option>
                    </select>
                  </div>
                  <div className="col-md-4 mb-3">
                    <label>Diamonds / Coins</label>
                    <input
                      type="number"
                      className="form-control"
                      placeholder="e.g. 500"
                      value={coin}
                      onChange={(e) => {
                        setCoin(e.target.value);
                        setError({ ...errors, coin: "" });
                      }}
                    />
                    {errors.coin && <span className="text-danger">{errors.coin}</span>}
                  </div>
                  <div className="col-md-4 mb-3">
                    <label>Platform</label>
                    <select
                      className="form-control"
                      value={platFormType}
                      onChange={(e) => setPlatFormType(e.target.value)}
                    >
                      <option value="2">Both</option>
                      <option value="0">Android</option>
                      <option value="1">iOS</option>
                    </select>
                  </div>
                  <div className="col-md-4 mb-3">
                    <label>Animation Effect</label>
                    <select
                      className="form-control"
                      value={animationStyle}
                      onChange={(e) => setAnimationStyle(e.target.value)}
                    >
                      <option value="pulse_aura">Pulse Aura</option>
                      <option value="confetti_burst">Confetti Burst</option>
                      <option value="fireworks">Fireworks</option>
                      <option value="heart_shower">Heart Shower</option>
                      <option value="rocket_launch">Rocket Launch</option>
                      <option value="golden_glow">Golden Glow</option>
                    </select>
                  </div>
                </div>

                <div className="row mt-3">
                  <div className="col-md-6">
                    <label>Select Gift Image / Icon</label>
                    <ReactDropzone onDrop={onPreviewDrop} accept={{ "image/*": [] }} multiple={true}>
                      {({ getRootProps, getInputProps }) => (
                        <section className="mt-2">
                          <div {...getRootProps()}>
                            <input {...getInputProps()} />
                            <div className="select_image">
                              <i className="fas fa-plus" style={{ paddingTop: 30, fontSize: 70, color: "#808080" }} />
                            </div>
                          </div>
                        </section>
                      )}
                    </ReactDropzone>
                    {errors.image && <span className="text-danger">{errors.image}</span>}
                    <div className="mt-3 d-flex flex-wrap gap-2">
                      {images.map((file, index) => (
                        <div key={index} style={{ position: "relative" }}>
                          <img
                            height="64"
                            width="64"
                            alt="preview"
                            src={file.preview}
                            style={{ borderRadius: 10, objectFit: "cover", border: "1px solid #ccc" }}
                          />
                          <button
                            type="button"
                            className="btn btn-sm btn-danger"
                            onClick={() => removeImage(file)}
                            style={{ position: "absolute", top: -6, right: -6, padding: "0 5px" }}
                          >
                            ×
                          </button>
                        </div>
                      ))}
                    </div>
                  </div>
                  <div className="col-md-6">
                    <label>Animation File (Optional: GIF / WebP / Lottie JSON / MP4)</label>
                    <input
                      type="file"
                      accept="image/gif,image/webp,image/png,video/*,.json,application/json"
                      className="form-control mt-2"
                      onChange={(e) => setAnimFile(e.target.files?.[0] || null)}
                    />
                  </div>
                </div>

                <div className="mt-4 d-flex justify-content-end">
                  <button type="submit" className="btn btn-primary me-2">
                    Insert
                  </button>
                  <button type="button" className="btn btn-secondary" onClick={() => history.push("/admin/gift")}>
                    Close
                  </button>
                </div>
              </form>
            </div>
          </div>
        </div>
      </div>
    </>
  );
};

export default connect(null, { createGift })(AddGift);
