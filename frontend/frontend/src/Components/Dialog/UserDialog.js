import React, { useState, useEffect } from "react";
import { useDispatch, useSelector } from "react-redux";
import { addUser, editUser } from "../../store/user/user.action";
import { CLOSE_DIALOGUE } from "../../store/dialog/dialog.type";

const UserDialog = () => {
  const [name, setName] = useState("");
  const [age, setAge] = useState("");
  const [bio, setBio] = useState("");
  const [email, setEmail] = useState("");
  const [country, setCountry] = useState("");
  const [gender, setGender] = useState("");
  const [coin, setCoin] = useState(0);
  const [diamond, setDiamond] = useState(0);
  const [tags, setTags] = useState("");
  const [userLevel, setUserLevel] = useState("");
  const [wealthLevel, setWealthLevel] = useState("");
  const [vipLevel, setVipLevel] = useState(0);
  const [verificationTier, setVerificationTier] = useState("none");
  const [isAppAdmin, setIsAppAdmin] = useState(false);
  const [isAgent, setIsAgent] = useState(false);
  const [image, setImage] = useState(null);
  const [imagePath, setImagePath] = useState("");
  const [error, setError] = useState({});

  const { dialog: open, dialogData } = useSelector((state) => state.dialog);
  const dispatch = useDispatch();

  useEffect(() => {
    if (dialogData) {
      setName(dialogData.name || "");
      setEmail(dialogData.email || "");
      setBio(dialogData.bio || "");
      setGender(dialogData.gender || "");
      setAge(dialogData.age !== undefined && dialogData.age !== null ? dialogData.age : "");
      setCountry(dialogData.country || "");
      setCoin(dialogData.coin || 0);
      setDiamond(dialogData.diamond || 0);
      setTags(dialogData.tags ? dialogData.tags.join(', ') : "");
      setUserLevel(dialogData.level || "");
      setWealthLevel(dialogData.wealthLevel || "");
      setVipLevel(dialogData.vipLevel || 0);
      setVerificationTier(dialogData.verificationTier || "none");
      setIsAppAdmin(dialogData.isAppAdmin || false);
      setIsAgent(dialogData.isAgent || false);
      setImagePath(dialogData.profileImage || "");
    }
  }, [dialogData]);

  const handleKeyPress = (event) => {
    if (event.key === "Enter") {
      handleSubmit();
    }
  };

  const handleSubmit = () => {
    if (!name || !email || !gender || !country || age === "" || age === null || age === undefined) {
      let error = {};
      if (!name) error.name = "Name is required";
      if (age === "" || age === null || age === undefined) error.age = "Age is required";
      if (!email) error.email = "Email is required";
      if (!country) error.country = "Country is required";
      if (!gender) error.gender = "Gender is required";
      return setError({ ...error });
    } else {
      const formData = new FormData();
      formData.append("name", name);
      formData.append("email", email);
      formData.append("country", country);
      formData.append("gender", gender);
      formData.append("bio", bio);
      formData.append("age", age);
      formData.append("coin", coin);
      formData.append("diamond", diamond);
      if (tags !== "") formData.append("tags", tags);
      if (userLevel !== "") formData.append("userLevel", userLevel);
      if (wealthLevel !== "") formData.append("wealthLevel", wealthLevel);
      formData.append("vipLevel", vipLevel);
      formData.append("isVip", vipLevel > 0);
      formData.append("verificationTier", verificationTier);
      formData.append("isVerified", verificationTier !== "none");
      formData.append("isAppAdmin", isAppAdmin);
      formData.append("isAgent", isAgent);
      if (image) {
        formData.append("profileImage", image);
      }

      if (dialogData) {
        dispatch(editUser(formData, dialogData._id));
      } else {
        dispatch(addUser(formData));
      }
      dispatch({ type: CLOSE_DIALOGUE });
    }
  };

  const handleImage = (e) => {
    setImage(e.target.files[0]);
    setImagePath(URL.createObjectURL(e.target.files[0]));
  };

  if (!open) return null;

  return (
    <div className="dialog">
      <div className="w-100">
        <div className="row justify-content-center">
          <div className="col-xl-5 col-md-8 col-11">
            <div className="mainDiaogBox">
              <div className="d-flex justify-content-between align-items-center formHead">
                <div>
                  <h2 className="text-theme m0">{dialogData ? "Edit User" : "Add User"}</h2>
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
                <div className="col-12 col-md-6">
                  <div className="inputData text flex-row justify-content-start text-start">
                    <label htmlFor="name" className="ms-2 order-1">Name</label>
                    <input
                      type="text"
                      className="form-control"
                      value={name}
                      placeholder="Name"
                      onChange={(e) => setName(e.target.value)}
                      onKeyPress={handleKeyPress}
                    />
                    {error.name && <p className="errorMessage text-start">{error.name}</p>}
                  </div>
                </div>

                <div className="col-12 col-md-6">
                  <div className="inputData text flex-row justify-content-start text-start">
                    <label className="ms-2 order-1">Email</label>
                    <input
                      type="email"
                      className="form-control"
                      placeholder="Email"
                      value={email}
                      onChange={(e) => setEmail(e.target.value)}
                      onKeyPress={handleKeyPress}
                    />
                    {error.email && <p className="errorMessage text-start">{error.email}</p>}
                  </div>
                </div>

                <div className="col-12 col-md-6">
                  <div className="inputData text flex-row justify-content-start text-start">
                    <label className="ms-2 order-1">Bio</label>
                    <input
                      type="text"
                      className="form-control"
                      placeholder="Bio"
                      value={bio}
                      onChange={(e) => setBio(e.target.value)}
                    />
                  </div>
                </div>

                <div className="col-12 col-md-6">
                  <div className="inputData text flex-row justify-content-start text-start">
                    <label className="ms-2 order-1">Age</label>
                    <input
                      type="number"
                      className="form-control"
                      placeholder="Age"
                      value={age}
                      onChange={(e) => setAge(e.target.value)}
                    />
                    {error.age && <p className="errorMessage text-start">{error.age}</p>}
                  </div>
                </div>

                <div className="col-12 col-md-6">
                  <div className="inputData text flex-row justify-content-start text-start">
                    <label className="ms-2 order-1">Country</label>
                    <input
                      className="form-control"
                      placeholder="Country"
                      value={country}
                      onChange={(e) => setCountry(e.target.value)}
                    />
                    {error.country && <p className="errorMessage text-start">{error.country}</p>}
                  </div>
                </div>

                <div className="col-12 col-md-6">
                  <div className="inputData text flex-row justify-content-start text-start">
                    <label className="ms-2 order-1">🪙 Coins</label>
                    <input
                      type="number"
                      className="form-control"
                      placeholder="Coins"
                      value={coin}
                      onChange={(e) => setCoin(e.target.value)}
                    />
                  </div>
                </div>

                <div className="col-12 col-md-6">
                  <div className="inputData text flex-row justify-content-start text-start">
                    <label className="ms-2 order-1">💎 Diamonds</label>
                    <input
                      type="number"
                      className="form-control"
                      placeholder="Diamonds"
                      value={diamond}
                      onChange={(e) => setDiamond(e.target.value)}
                    />
                  </div>
                </div>

                <div className="col-12 col-md-6">
                  <div className="inputData text flex-row justify-content-start text-start">
                    <label className="ms-2 order-1">👑 VIP Level</label>
                    <select
                      className="form-control"
                      value={vipLevel}
                      onChange={(e) => setVipLevel(parseInt(e.target.value))}
                    >
                      <option value={0}>None (0)</option>
                      <option value={1}>VIP 1 (Knight)</option>
                      <option value={2}>VIP 2 (Baron)</option>
                      <option value={3}>VIP 3 (Viscount)</option>
                      <option value={4}>VIP 4 (Count)</option>
                      <option value={5}>VIP 5 (Duke)</option>
                      <option value={6}>VIP 6 (Prince)</option>
                      <option value={7}>VIP 7 (King)</option>
                      <option value={8}>VIP 8 (Emperor)</option>
                      <option value={9}>VIP 9 (Overlord)</option>
                      <option value={10}>VIP 10 (Sovereign)</option>
                      <option value={11}>VIP 11 (Legendary)</option>
                      <option value={12}>VIP 12 (Mythic)</option>
                      <option value={13}>VIP 13 (Ascendant)</option>
                      <option value={14}>VIP 14 (Immortal)</option>
                      <option value={15}>VIP 15 (Supreme)</option>
                      <option value={16}>VIP 16 (God)</option>
                    </select>
                  </div>
                </div>

                <div className="col-12 col-md-6">
                  <div className="inputData text flex-row justify-content-start text-start">
                    <label className="ms-2 order-1">✅ Verification Badge</label>
                    <select
                      className="form-control"
                      value={verificationTier}
                      onChange={(e) => setVerificationTier(e.target.value)}
                    >
                      <option value="none">None</option>
                      <option value="ash">Ash Tick (1k+ views)</option>
                      <option value="blue">Blue Tick (10k+ views)</option>
                      <option value="gold">Gold Tick (100k+ views)</option>
                    </select>
                  </div>
                </div>

                <div className="col-12 col-md-6">
                  <div className="inputData text flex-row justify-content-start text-start">
                    <label className="ms-2 order-1">🛡️ App Admin Rights</label>
                    <select
                      className="form-control"
                      value={isAppAdmin ? "true" : "false"}
                      onChange={(e) => setIsAppAdmin(e.target.value === "true")}
                    >
                      <option value="false">Standard User</option>
                      <option value="true">App Admin (In-App Dashboard Access)</option>
                    </select>
                  </div>
                </div>

                <div className="col-12 col-md-6">
                  <div className="inputData text flex-row justify-content-start text-start">
                    <label className="ms-2 order-1">🏢 App Agency / Agent Rights</label>
                    <select
                      className="form-control"
                      value={isAgent ? "true" : "false"}
                      onChange={(e) => setIsAgent(e.target.value === "true")}
                    >
                      <option value="false">Standard User</option>
                      <option value="true">App Agent (In-App Agency Access)</option>
                    </select>
                  </div>
                </div>

                <div className="col-12 col-md-6">
                  <div className="inputData text flex-row justify-content-start text-start">
                    <label className="ms-2 order-1">🏷️ Tags (comma separated)</label>
                    <input
                      type="text"
                      className="form-control"
                      placeholder="Admin, Official, VIP"
                      value={tags}
                      onChange={(e) => setTags(e.target.value)}
                    />
                  </div>
                </div>

                <div className="col-12 col-md-6">
                  <div className="inputData text flex-row justify-content-start text-start">
                    <label className="ms-2 order-1">User Level</label>
                    <input
                      type="number"
                      className="form-control"
                      placeholder="Level"
                      value={userLevel}
                      onChange={(e) => setUserLevel(e.target.value)}
                    />
                  </div>
                </div>

                <div className="col-12 col-md-6">
                  <div className="inputData text flex-row justify-content-start text-start">
                    <label className="ms-2 order-1">Wealth Level</label>
                    <input
                      type="number"
                      className="form-control"
                      placeholder="Wealth Level"
                      value={wealthLevel}
                      onChange={(e) => setWealthLevel(e.target.value)}
                    />
                  </div>
                </div>

                <div className="col-12">
                  <p className="form-label mt-3 mb-2">Gender</p>
                  <div className="d-flex">
                    <div className="form-check me-3">
                      <input
                        className="form-check-input"
                        type="radio"
                        name="gender"
                        id="male"
                        value="male"
                        checked={gender === "male"}
                        onChange={(e) => setGender(e.target.value)}
                      />
                      <label className="form-check-label" htmlFor="male">Male</label>
                    </div>
                    <div className="form-check">
                      <input
                        className="form-check-input"
                        type="radio"
                        name="gender"
                        id="female"
                        value="female"
                        checked={gender === "female"}
                        onChange={(e) => setGender(e.target.value)}
                      />
                      <label className="form-check-label" htmlFor="female">Female</label>
                    </div>
                  </div>
                  {error.gender && <p className="errorMessage">{error.gender}</p>}
                </div>

                <div className="col-12 mt-3">
                  <label className="form-label">Profile Image</label>
                  <div className="d-flex align-items-center">
                    <div className="select_image" style={{ position: "relative", width: "100px", height: "100px", border: "1px dashed #ccc", display: "flex", justifyContent: "center", alignItems: "center" }}>
                      <i className="fa-solid fa-plus" style={{ fontSize: "2rem", color: "#ccc" }}></i>
                      <input
                        type="file"
                        accept="image/*"
                        className="form-control"
                        style={{ position: "absolute", top: 0, left: 0, width: "100%", height: "100%", opacity: 0, cursor: "pointer" }}
                        onChange={handleImage}
                      />
                    </div>
                    {imagePath && (
                      <img
                        src={imagePath}
                        alt="Profile"
                        className="ms-3"
                        width="100"
                        height="100"
                        style={{ borderRadius: "8px", objectFit: "cover" }}
                      />
                    )}
                  </div>
                </div>

                <div className="col-12 mt-4 d-flex justify-content-end">
                  <button type="button" className="btn btn-secondary me-2" onClick={() => dispatch({ type: CLOSE_DIALOGUE })}>Close</button>
                  <button type="button" className="btn btn-primary" onClick={handleSubmit}>Submit</button>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};

export default UserDialog;
