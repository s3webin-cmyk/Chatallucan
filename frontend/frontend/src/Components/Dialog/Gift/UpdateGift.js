import React, { useEffect, useState } from "react";
import { useDispatch, useSelector } from "react-redux";
import { updateGift } from "../../../store/Gift/gift.action";
import { baseURL } from "../../../util/config";
import { CLOSE_DIALOGUE } from "../../../store/dialog/dialog.type";

function UpdateGift() {
  const [mongoId, setMongoId] = useState("");
  const [name, setName] = useState("");
  const [badge, setBadge] = useState("");
  const [category, setCategory] = useState("gift");
  const [coin, setCoin] = useState("");
  const [platFormType, setPlatFormType] = useState("2");
  const [animationStyle, setAnimationStyle] = useState("pulse_aura");
  const [imageData, setImageData] = useState(null);
  const [imagePath, setImagePath] = useState("");
  const [animData, setAnimData] = useState(null);
  const [errors, setError] = useState({});
  const { dialogData } = useSelector((state) => state.dialog);
  const dispatch = useDispatch();

  useEffect(() => {
    if (dialogData) {
      setMongoId(dialogData?._id || "");
      setName(dialogData?.name || "");
      setBadge(dialogData?.badge || "");
      setCategory(dialogData?.category || "gift");
      setCoin(dialogData?.coin !== undefined ? String(dialogData.coin) : "");
      setPlatFormType(dialogData?.platFormType !== undefined ? String(dialogData.platFormType) : "2");
      setAnimationStyle(dialogData?.animationStyle || "pulse_aura");
      setImagePath(dialogData?.image ? baseURL + String(dialogData.image).replace(/^\/+/, "") : "");
    }
  }, [dialogData]);

  const handleSubmit = (e) => {
    if (e) e.preventDefault();
    if (!coin || !/^\d+$/.test(String(coin))) {
      return setError({ coin: "Valid Coin price is required!" });
    }
    const formData = new FormData();
    if (imageData) formData.append("image", imageData);
    if (animData) formData.append("animation", animData);
    formData.append("name", name.trim() || "Gift");
    formData.append("badge", badge.trim().toUpperCase());
    formData.append("category", category);
    formData.append("coin", String(coin));
    formData.append("platFormType", String(platFormType));
    formData.append("animationStyle", animationStyle);
    dispatch(updateGift(mongoId, formData));
    dispatch({ type: CLOSE_DIALOGUE });
  };

  return (
    <div className="dialog">
      <div className="w-100">
        <div className="row justify-content-center">
          <div className="col-xl-5 col-md-8 col-11">
            <div className="mainDiaogBox">
              <div className="d-flex justify-content-between align-items-center formHead">
                <h2 className="text-theme m0">Edit Gift</h2>
                <div className="closeBtn boxCenter" onClick={() => dispatch({ type: CLOSE_DIALOGUE })}>
                  <i className="fa-solid fa-xmark"></i>
                </div>
              </div>
              <div className="row align-items-start formBody">
                <div className="col-md-6 mb-2">
                  <label>Name</label>
                  <input type="text" className="form-control" value={name} onChange={(e) => setName(e.target.value)} />
                </div>
                <div className="col-md-6 mb-2">
                  <label>Badge</label>
                  <input type="text" className="form-control" value={badge} onChange={(e) => setBadge(e.target.value)} />
                </div>
                <div className="col-md-4 mb-2">
                  <label>Coin / Diamonds</label>
                  <input type="number" className="form-control" value={coin} onChange={(e) => setCoin(e.target.value)} />
                  {errors.coin && <p className="text-danger">{errors.coin}</p>}
                </div>
                <div className="col-md-4 mb-2">
                  <label>Category</label>
                  <select className="form-control" value={category} onChange={(e) => setCategory(e.target.value)}>
                    <option value="gift">Gift</option>
                    <option value="activity">Activity</option>
                    <option value="intimacy">Intimacy</option>
                    <option value="playful">Playful</option>
                  </select>
                </div>
                <div className="col-md-4 mb-2">
                  <label>Platform</label>
                  <select className="form-control" value={platFormType} onChange={(e) => setPlatFormType(e.target.value)}>
                    <option value="2">Both</option>
                    <option value="0">Android</option>
                    <option value="1">iOS</option>
                  </select>
                </div>
                <div className="col-md-12 mb-2">
                  <label>Animation Effect</label>
                  <select className="form-control" value={animationStyle} onChange={(e) => setAnimationStyle(e.target.value)}>
                    <option value="pulse_aura">Pulse Aura</option>
                    <option value="confetti_burst">Confetti Burst</option>
                    <option value="fireworks">Fireworks</option>
                    <option value="heart_shower">Heart Shower</option>
                    <option value="rocket_launch">Rocket Launch</option>
                    <option value="golden_glow">Golden Glow</option>
                  </select>
                </div>
                <div className="col-md-12 my-2">
                  <label>Gift Image</label>
                  <div className="d-flex align-items-center">
                    <input
                      type="file"
                      accept="image/*"
                      className="form-control"
                      onChange={(e) => {
                        const f = e.target.files?.[0];
                        if (f) {
                          setImageData(f);
                          setImagePath(URL.createObjectURL(f));
                        }
                      }}
                    />
                    {imagePath && <img src={imagePath} alt="" width="56" height="56" className="ms-2" style={{ borderRadius: 8 }} />}
                  </div>
                </div>
                <div className="col-md-12 my-2">
                  <label>Animation File (GIF / WebP / Lottie .json / MP4)</label>
                  <input
                    type="file"
                    accept="image/gif,image/webp,image/png,video/*,.json,application/json"
                    className="form-control"
                    onChange={(e) => setAnimData(e.target.files?.[0] || null)}
                  />
                </div>
                <div className="mt-3 d-flex justify-content-end">
                  <button type="button" className="btn btn-primary me-2" onClick={handleSubmit}>
                    Save
                  </button>
                  <button type="button" className="btn btn-secondary" onClick={() => dispatch({ type: CLOSE_DIALOGUE })}>
                    Close
                  </button>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

export default UpdateGift;
