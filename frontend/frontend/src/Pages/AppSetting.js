import React from "react";
import { useState } from "react";
import { useEffect } from "react";
import { connect, useDispatch, useSelector } from "react-redux";
import { Link } from "react-router-dom";
import {
  getSetting,
  updateSetting,
  handleSwitch,
} from "../store/setting/setting.action";


const AppSetting = (props) => {
  const { setting } = useSelector((state) => state.setting);

  const dispatch = useDispatch();

  const [agoraKey, setAgoraKey] = useState("");
  const [agoraCertificate, setAgoraCertificate] = useState("");
  const [privacyPolicyLink, setPrivacyPolicyLink] = useState("");
  const [privacyPolicyText, setPrivacyPolicyText] = useState("");
  const [termAndCondition, setTermAndCondition] = useState("");
  const [isAppActive, setAppIsAppActive] = useState(false);
  const [isFake, setIsFake] = useState(false);
  // Feature Flags
  const [isStory, setIsStory] = useState(true);
  const [isQRCode, setIsQRCode] = useState(true);
  const [isVerification, setIsVerification] = useState(true);
  const [isHashtags, setIsHashtags] = useState(true);
  const [isVideoCall, setIsVideoCall] = useState(true);
  const [isLiveStreaming, setIsLiveStreaming] = useState(true);
  const [isMessageRequest, setIsMessageRequest] = useState(true);
  const [isPKBattle, setIsPKBattle] = useState(false);
  const [isAICaption, setIsAICaption] = useState(false);
  const [isWatermark, setIsWatermark] = useState(false);
  const [isAdActive, setIsAdActive] = useState(false);
  const [isContentFiltering, setIsContentFiltering] = useState(false);
  const [isMultiLive, setIsMultiLive] = useState(false);
  const [isAudioBoard, setIsAudioBoard] = useState(false);
  const [admobBannerId, setAdmobBannerId] = useState("");
  const [admobInterstitialId, setAdmobInterstitialId] = useState("");
  const [videoCallCharge, setVideoCallCharge] = useState(0);
  const [howToWithdraw, setHowToWithdraw] = useState("");
  const [contactSupport, setContactSupport] = useState("");
  const [coin, setCoin] = useState(0);
  const [adminCommission, setadminCommission] = useState(0);
  const [withdrawLimit, setWithdrawLimit] = useState(0);
  const [privateKey, setPrivateKey] = useState();
  const [pkGiftUnlockPoints, setPkGiftUnlockPoints] = useState([6000, 8000, 10000, 12000]);

  const [errors, setError] = useState({
    agoraKey: "",
    agoraCertificate: "",
    privacyPolicyLink: "",
    privacyPolicyText: "",
    contactSupport: "",

    howToWithdraw: "",
    termAndCondition: "",

    isAppActive: "",
    welcomeMessage: "",
    redirectMessage: "",
    redirectAppUrl: "",
    videoCallCharge: "",
    adminCommission: "",
    withdrawLimit: "",
    privateKey: "",
  });

  useEffect(() => {
    dispatch(getSetting()); // eslint-disable-next-line
  }, [dispatch]);

  useEffect(() => {
    setContactSupport(setting?.contactSupport);
    setHowToWithdraw(setting?.howToWithdraw);
    setAgoraKey(setting?.agoraKey);
    setAgoraCertificate(setting?.agoraCertificate);
    setPrivacyPolicyLink(setting?.privacyPolicyLink);
    setPrivacyPolicyText(setting?.privacyPolicyText);
    setTermAndCondition(setting?.termAndCondition);
    setAppIsAppActive(setting?.isAppActive);
    setIsFake(setting?.isFake);
    setIsStory(setting?.isStory ?? true);
    setIsQRCode(setting?.isQRCode ?? true);
    setIsVerification(setting?.isVerification ?? true);
    setIsHashtags(setting?.isHashtags ?? true);
    setIsVideoCall(setting?.isVideoCall ?? true);
    setIsLiveStreaming(setting?.isLiveStreaming ?? true);
    setIsMessageRequest(setting?.isMessageRequest ?? true);
    setIsPKBattle(setting?.isPKBattle ?? false);
    setIsAICaption(setting?.isAICaption ?? false);
    setIsWatermark(setting?.isWatermark ?? false);
    setIsAdActive(setting?.isAdActive ?? false);
    setIsContentFiltering(setting?.isContentFiltering ?? false);
    setIsMultiLive(setting?.isMultiLive ?? false);
    setIsAudioBoard(setting?.isAudioBoard ?? false);
    setAdmobBannerId(setting?.admobBannerId ?? "");
    setAdmobInterstitialId(setting?.admobInterstitialId ?? "");
    setVideoCallCharge(setting?.videoCallCharge);
    setCoin(setting?.coin);
    setadminCommission(0);
    setWithdrawLimit(100000);
    setPrivateKey(JSON.stringify(setting?.privateKey));
    setPkGiftUnlockPoints(setting?.pkGiftUnlockPoints?.length ? setting.pkGiftUnlockPoints : [6000, 8000, 10000, 12000]);
  }, [setting]);

  const handleSubmit = () => {
    if (
      !contactSupport ||
      !howToWithdraw ||
      !agoraKey ||
      !agoraCertificate ||
      !privacyPolicyLink ||
      !privacyPolicyText ||
      !termAndCondition ||
      videoCallCharge < 0 ||
      adminCommission < 0 ||
      coin < 0 ||
      withdrawLimit < 0
    ) {
      let error = {};
      if (!contactSupport) error.contactSupport = "Contact Support is Required";
      if (!howToWithdraw) error.howToWithdraw = "Withdraw is Required";
      if (!agoraKey) error.agoraKey = "Agora Key Is Required";
      if (!agoraCertificate)
        error.agoraCertificate = "Agora Certificate Is Required";
      if (!privacyPolicyLink)
        error.privacyPolicyLink = "Privacy Policy Link Required";
      if (!termAndCondition)
        error.termAndCondition = "Term and Condition Required";
      if (!privacyPolicyText)
        error.privacyPolicyText = "Privacy Policy Text Required";
      if (videoCallCharge < 0)
        error.videoCallCharge = "Video Call Charge Required";
      if (coin < 0) error.coin = "Coin Required";
      if (adminCommission < 0) error.adminCommission = "AdminCommission Required";
      if (withdrawLimit < 0) error.withdrawLimit = "Withdraw Limit Required";
      return setError({ ...error });
    } else {


      let settingData = {
        agoraKey,
        agoraCertificate,
        privacyPolicyLink,
        privacyPolicyText,
        termAndCondition,
        isAppActive,

        videoCallCharge,
        coin,
        adminCommission,
        withdrawLimit,
        contactSupport,
        howToWithdraw,
        privateKey,
        pkGiftUnlockPoints,
      };

      props.updateSetting(settingData);
    }
  };

  const handleSwitch_ = (type) => {
    props.handleSwitch(type);
  };

  return (
    <>
      <div className="row my-3">
        <div class="col-xl-6 col-md-6 col-sm-12 col-12">
          <h4>App Setting</h4>
        </div>

        <div class="col-xl-6 col-md-6 col-sm-12 col-12 ">
          <div class="breadcrumb-four float-right">
            <ul class="breadcrumb">
              <li>
                <Link to="/admin/dashboard">
                  <svg
                    xmlns="http://www.w3.org/2000/svg"
                    width="24"
                    height="24"
                    viewBox="0 0 24 24"
                    fill="none"
                    stroke="currentColor"
                    stroke-width="2"
                    stroke-linecap="round"
                    stroke-linejoin="round"
                    class="feather feather-home"
                  >
                    <path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"></path>
                    <polyline points="9 22 9 12 15 12 15 22"></polyline>
                  </svg>
                </Link>
              </li>
              <li class="active">
                <a href={() => false}>App Setting</a>
              </li>
            </ul>
          </div>
        </div>
      </div>

      <div className="row">
        <div class="col-md-6 col-12 ">
          <h5 className="my-3">App Setting</h5>
          <div class="card">
            <div class="card-body">
              <div class="row">
                <div className="col-8">
                  <h6 class="card-title d-flex justify-content-between mb-3">
                    Is App Active (use at the time of app maintenance)
                  </h6>
                </div>
                <div className="col-4">
                  <span class="slider round"></span>
                  <div
                    class={`toggle plan ${isAppActive && "on"}`}
                    id="toggle"
                    onClick={() => handleSwitch_("app")}
                    style={{ margin: "0px", marginLeft: "auto" }}
                  >
                    <div class="slide">
                      <span class="fa fa-circle-o"></span>
                    </div>
                  </div>
                </div>
              </div>

              <div class="row mt-3">
                <div className="col-8">
                  <h6 class="card-title d-flex justify-content-between mb-3">
                    Is Story Active (Enable/Disable 24h Stories)
                  </h6>
                </div>
                <div className="col-4">
                  <span class="slider round"></span>
                  <div
                    class={`toggle plan ${isStory && "on"}`}
                    id="toggle"
                    onClick={() => handleSwitch_("story")}
                    style={{ margin: "0px", marginLeft: "auto" }}
                  >
                    <div class="slide">
                      <span class="fa fa-circle-o"></span>
                    </div>
                  </div>
                </div>
              </div>
              <form>
                <div class=" mb-3 mt-4 row">
                  <div className="col-md-6 mb-3">
                    {/* <label for="policyLink" class="form-label">
                      Privacy Policy Link
                    </label> */}
                    <div className="form-floating">
                      <input
                        type="text"
                        class="form-control"
                        id="policyLink Link"
                        value={privacyPolicyLink}
                        onChange={(e) => {
                          setPrivacyPolicyLink(e.target.value);
                          if (!e.target.value) {
                            return setError({
                              ...errors,
                              privacyPolicyLink:
                                "privacy Policy Link is Required !",
                            });
                          } else {
                            return setError({
                              ...errors,
                              privacyPolicyLink: "",
                            });
                          }
                        }}
                      />
                      <label htmlFor="Link">Privacy Policy Link</label>
                    </div>
                    {errors.privacyPolicyLink && (
                      <div className="ml-2 mt-1">
                        {errors.privacyPolicyLink && (
                          <div className="pl-1 text__left">
                            <span className="text-danger">
                              {errors.privacyPolicyLink}
                            </span>
                          </div>
                        )}
                      </div>
                    )}
                  </div>

                  <div className="col-md-6">
                    {/* <label for="policyText" class="form-label">
                      Term And Condition Link
                    </label> */}
                    <div className="form-floating">
                      <input
                        type="text"
                        class="form-control"
                        id="policyText PocilyText"
                        value={termAndCondition}
                        onChange={(e) => {
                          setTermAndCondition(e.target.value);
                          if (!e.target.value) {
                            return setError({
                              ...errors,
                              termAndCondition:
                                "Term And Condition is Required !",
                            });
                          } else {
                            return setError({
                              ...errors,
                              termAndCondition: "",
                            });
                          }
                        }}
                      />
                      <label htmlFor="PolicyText">
                        Term And Condition Link
                      </label>
                    </div>
                    {errors.termAndCondition && (
                      <div className="ml-2 mt-1">
                        {errors.termAndCondition && (
                          <div className="pl-1 text__left">
                            <span className="text-danger">
                              {errors.termAndCondition}
                            </span>
                          </div>
                        )}
                      </div>
                    )}
                  </div>
                </div>
                <div class=" mb-3 mt-3 row">
                  <div className="col-md-12">
                    <div className="form-floating">
                      <textarea
                        type="text"
                        class="form-control"
                        id="policyText Text"
                        value={privacyPolicyText}
                        onChange={(e) => {
                          setPrivacyPolicyText(e.target.value);
                          if (!e.target.value) {
                            return setError({
                              ...errors,
                              privacyPolicyText:
                                "privacy PolicyText is Required !",
                            });
                          } else {
                            return setError({
                              ...errors,
                              privacyPolicyText: "",
                            });
                          }
                        }}
                      />
                      <label htmlFor="Text">Privacy Policy Text</label>
                    </div>
                    {errors.privacyPolicyText && (
                      <div className="ml-2 mt-1">
                        {errors.privacyPolicyText && (
                          <div className="pl-1 text__left">
                            <span className="text-danger">
                              {errors.privacyPolicyText}
                            </span>
                          </div>
                        )}
                      </div>
                    )}
                  </div>
                </div>
                <div className="d-flex justify-content-end">
                  <button
                    type="button"
                    class="btn text-white  btn-primary"
                    onClick={handleSubmit}
                  >
                    Submit
                  </button>
                </div>
              </form>
            </div>
          </div>
        </div>

        <div class="col-md-6 col-12">
          <h5 className="my-3">Charges</h5>
          <div class="card">
            <div class="card-body">
              <div class="row">
                <div className="col-12">
                  <h6 class="card-title  ">Charges</h6>
                </div>
              </div>
              <div className="col-12"></div>
              <form>
                <div className="mb-3 mt-3 row">
                  <div class="col-12">
                    <div className="form-floating">
                      <input
                        type="text"
                        readOnly
                        class="form-control"
                        id="referralBonus"
                        value={adminCommission}
                      />
                      <label for="referralBonus">AdminCommission(%)</label>
                    </div>
                    {errors.adminCommission && (
                      <div className="ml-2 mt-1">
                        {errors.adminCommission && (
                          <div className="pl-1 text__left">
                            <span className="text-danger">
                              {errors.adminCommission}
                            </span>
                          </div>
                        )}
                      </div>
                    )}
                  </div>
                </div>
                <div class="mt-3 mb-3 row">
                  <div class="col-md-6 mb-3">
                    <div className="form-floating">
                      <input
                        type="text"
                        class="form-control"
                        id="loginBonus"
                        value={videoCallCharge}
                        onChange={(e) => {
                          setVideoCallCharge(e.target.value);
                          if (!e.target.value) {
                            return setError({
                              ...errors,
                              videoCallCharge:
                                "Video Call Charge is Required !",
                            });
                          } else {
                            return setError({
                              ...errors,
                              videoCallCharge: "",
                            });
                          }
                        }}
                      />
                      <label for="loginBonus">
                        Video Call Charge (coin per min)
                      </label>
                    </div>

                    {errors.videoCallCharge && (
                      <div className="ml-2 mt-1">
                        {errors.videoCallCharge && (
                          <div className="pl-1 text__left">
                            <span className="text-danger">
                              {errors.videoCallCharge}
                            </span>
                          </div>
                        )}
                      </div>
                    )}
                  </div>
                  <div class="col-md-6">
                    <div className="form-floating">
                      <input
                        type="text"
                        readOnly
                        class="form-control"
                        id="loginBonus"
                        value={withdrawLimit}
                      />
                      <label for="loginBonus">
                        Withdraw Limit (max coin withdraw)
                      </label>
                    </div>

                    {errors.withdrawLimit && (
                      <div className="ml-2 mt-1">
                        {errors.withdrawLimit && (
                          <div className="pl-1 text__left">
                            <span className="text-danger">
                              {errors.withdrawLimit}
                            </span>
                          </div>
                        )}
                      </div>
                    )}
                  </div>
                </div>
                <div className="d-flex justify-content-end">
                  <button
                    type="button"
                    class="btn text-white  btn-primary"
                    onClick={handleSubmit}
                  >
                    Submit
                  </button>
                </div>
              </form>
            </div>
          </div>
        </div>

        <div class="col-md-6 col-12">
          <h5 className="my-3">Agora Setting</h5>
          <div class="card">
            <div class="card-body">
              <div class="row">
                <div className="col-12">
                  <h6 class="card-title ">Agora Setting</h6>
                </div>
              </div>

              <form>
                <div class="mb-3 mt-3 row">
                  <div class="col-md-12 mb-3">
                    {/* <label for="referralBonus" class="form-label">
                      Agora Key
                    </label> */}
                    <div className="form-floating">
                      <input
                        type="text"
                        class="form-control"
                        id="referralBonus Bonus"
                        value={agoraKey}
                        onChange={(e) => {
                          setAgoraKey(e.target.value);
                          if (!e.target.value) {
                            return setError({
                              ...errors,
                              agoraKey: "Agora Key is Required !",
                            });
                          } else {
                            return setError({
                              ...errors,
                              agoraKey: "",
                            });
                          }
                        }}
                      />
                      <label htmlFor="Bonus">Agora Key</label>
                    </div>
                    {errors.agoraKey && (
                      <div className="ml-2 mt-1">
                        {errors.agoraKey && (
                          <div className="pl-1 text__left">
                            <span className="text-danger">
                              {errors.agoraKey}
                            </span>
                          </div>
                        )}
                      </div>
                    )}
                  </div>
                </div>
                <div class="mb-3 row">
                  <div class="col-md-12">
                    <div className="form-floating">
                      <input
                        type="text"
                        class="form-control"
                        id="loginBonus"
                        value={agoraCertificate}
                        onChange={(e) => {
                          setAgoraCertificate(e.target.value);
                          if (!e.target.value) {
                            return setError({
                              ...errors,
                              agoraCertificate:
                                "Agora Certificate is Required !",
                            });
                          } else {
                            return setError({
                              ...errors,
                              agoraCertificate: "",
                            });
                          }
                        }}
                      />
                      <label for="loginBonus">Agora Certificate</label>
                    </div>
                    {errors.agoraCertificate && (
                      <div className="ml-2 mt-1">
                        {errors.agoraCertificate && (
                          <div className="pl-1 text__left">
                            <span className="text-danger">
                              {errors.agoraCertificate}
                            </span>
                          </div>
                        )}
                      </div>
                    )}
                  </div>
                </div>
                <div className="d-flex justify-content-end">
                  <button
                    type="button"
                    class="btn text-white  btn-primary"
                    onClick={handleSubmit}
                  >
                    Submit
                  </button>
                </div>
              </form>
            </div>
          </div>
        </div>

        <div class="col-md-6 col-12">
          <h5 className="my-3">Contact Setting</h5>
          <div class="card">
            <div class="card-body">
              <div class="row">
                <div className="col-12">
                  <h6 class="card-title">Contact Setting</h6>
                </div>
                <div className="col-6">
                  <h6 class="card-title">Fake Data</h6>
                </div>
                <div className="col-6">
                  <span class="slider round"></span>
                  <div
                    class={`toggle plan ${isFake && "on"}`}
                    id="toggle"
                    onClick={() => handleSwitch_("fake")}
                    style={{ margin: "0px", marginLeft: "auto" }}
                  >
                    <div class="slide">
                      <span class="fa fa-circle-o"></span>
                    </div>
                  </div>
                </div>
              </div>
              <form>
                <div class=" mb-3  mt-4 ">
                  {/* <label for="loginBonus" class="form-label">
                      Redirect Message
                    </label> */}
                  <div className="form-floating mb-4">
                    <input
                      type="text"
                      class="form-control"
                      id="contact Setting"
                      value={contactSupport}
                      onChange={(e) => {
                        setContactSupport(e.target.value);
                        if (!e.target.value) {
                          return setError({
                            ...errors,
                            contactSupport: "Contact Support is Required !",
                          });
                        } else {
                          return setError({
                            ...errors,
                            contactSupport: "",
                          });
                        }
                      }}
                    />
                    <label htmlFor="contact Setting">Contact Setting</label>
                  </div>
                  {errors.contactSupport && (
                    <div className="ml-2 mt-1">
                      {errors.contactSupport && (
                        <div className="pl-1 text__left">
                          <span className="text-danger">
                            {errors.contactSupport}
                          </span>
                        </div>
                      )}
                    </div>
                  )}

                  {/* <label for="Redirect App Agora Key" class="form-label">
                      Redirect App Url
                    </label> */}
                  <div className="form-floating ">
                    <input
                      type="text"
                      class="form-control"
                      id="how To Withdraw"
                      value={howToWithdraw}
                      onChange={(e) => {
                        setHowToWithdraw(e.target.value);
                        if (!e.target.value) {
                          return setError({
                            ...errors,
                            howToWithdraw: "Withdraw is Required !",
                          });
                        } else {
                          return setError({
                            ...errors,
                            howToWithdraw: "",
                          });
                        }
                      }}
                    />
                    <label htmlFor="how To Withdraw"> How To Withdraw</label>
                  </div>
                  {errors.howToWithdraw && (
                    <div className="ml-2 mt-1">
                      {errors.howToWithdraw && (
                        <div className="pl-1 text__left">
                          <span className="text-danger">
                            {errors.howToWithdraw}
                          </span>
                        </div>
                      )}
                    </div>
                  )}
                </div>

                <div className="d-flex justify-content-end">
                  <button
                    type="button"
                    class="btn text-white  btn-primary"
                    onClick={handleSubmit}
                  >
                    Submit
                  </button>
                </div>
              </form>
            </div>
          </div>
        </div>

        <div class="col-md-6 col-12">
          <h5 className="my-3">Firebase Notification Setting</h5>
          <div class="card">
            <div class="card-body">
              <div class="row">
                <div className="col-12">
                  <h6 class="card-title">Private Key JSON</h6>
                </div>
              </div>
              <form>
                <div class=" mb-3  mt-4 ">
                  {/* <label for="loginBonus" class="form-label">
                      Redirect Message
                    </label> */}
                  <div className=" mb-4">
                    <textarea
                      name=""
                      className="form-control"
                      id="privateKey"
                      rows={10}
                      value={privateKey}
                      onChange={(e) => {
                        const newValue = e.target.value;
                        try {
                          const newData = JSON.parse(newValue);
                          setPrivateKey(newValue);
                          setError("");
                        } catch (error) {
                          // Handle invalid JSON input
                          console.error("Invalid JSON input:", error);
                          setPrivateKey(newValue);
                          return setError({
                            ...error,
                            privateKey: "Invalid JSON input",
                          });
                        }
                      }}
                    ></textarea>
                  </div>
                  {errors.privateKey && (
                    <div className="ml-2 mt-1">
                      {errors.privateKey && (
                        <div className="pl-1 text__left">
                          <span className="text-danger">
                            {errors.privateKey}
                          </span>
                        </div>
                      )}
                    </div>
                  )}
                </div>

                <div className="d-flex justify-content-end">
                  <button
                    type="button"
                    class="btn text-white  btn-primary"
                    onClick={handleSubmit}
                  >
                    Submit
                  </button>
                </div>
              </form>
            </div>
          </div>
        </div>
      </div >

      {/* ===== Feature Flags ===== */}
      <div className="row mt-4">
        <div className="col-12">
          <h5 className="my-3">Feature Flags</h5>
          <div className="card">
            <div className="card-body">
              <p className="text-muted mb-3">Enable or disable features globally. Changes take effect on next app launch.</p>
              <div className="row">
                {[
                  { label: "24h Stories", key: "story", state: isStory },
                  { label: "QR Code Profile Share", key: "qrCode", state: isQRCode },
                  { label: "Blue Tick Verification", key: "verification", state: isVerification },
                  { label: "Hashtags & Mentions", key: "hashtags", state: isHashtags },
                  { label: "Video Calls", key: "videoCall", state: isVideoCall },
                  { label: "Live Streaming", key: "liveStreaming", state: isLiveStreaming },
                  { label: "Message Requests", key: "messageRequest", state: isMessageRequest },
                  { label: "PK Battle", key: "pkBattle", state: isPKBattle },
                  { label: "AI Captions", key: "aiCaption", state: isAICaption },
                  { label: "Video Watermark", key: "watermark", state: isWatermark },
                  { label: "Ads (AdMob)", key: "adActive", state: isAdActive },
                  { label: "Content Filtering", key: "contentFiltering", state: isContentFiltering },
                  { label: "Multi-Host Live (5 seats)", key: "multiLive", state: isMultiLive },
                  { label: "Audio Board (15 seats)", key: "audioBoard", state: isAudioBoard },
                ].map(({ label, key, state }) => (
                  <div className="col-md-6 col-12 mb-3" key={key}>
                    <div className="d-flex align-items-center justify-content-between p-2 border rounded">
                      <span style={{ fontWeight: 500 }}>{label}</span>
                      <div className="d-flex align-items-center gap-2">
                        <span className={`badge ${state ? "bg-success" : "bg-secondary"}`}>
                          {state ? "ON" : "OFF"}
                        </span>
                        <div
                          className={`toggle plan ${state && "on"}`}
                          onClick={() => handleSwitch_(key)}
                          style={{ margin: "0px" }}
                        >
                          <div className="slide">
                            <span className="fa fa-circle-o"></span>
                          </div>
                        </div>
                      </div>
                    </div>
                  </div>
                ))}
              </div>

              {/* AdMob IDs  */}
              {isAdActive && (
                <div className="mt-3">
                  <h6>AdMob Configuration</h6>
                  <div className="row">
                    <div className="col-md-6 mb-3">
                      <div className="form-floating">
                        <input type="text" className="form-control" id="admobBanner" value={admobBannerId}
                          onChange={(e) => setAdmobBannerId(e.target.value)} />
                        <label htmlFor="admobBanner">Banner Ad Unit ID</label>
                      </div>
                    </div>
                    <div className="col-md-6 mb-3">
                      <div className="form-floating">
                        <input type="text" className="form-control" id="admobInterstitial" value={admobInterstitialId}
                          onChange={(e) => setAdmobInterstitialId(e.target.value)} />
                        <label htmlFor="admobInterstitial">Interstitial Ad Unit ID</label>
                      </div>
                    </div>
                  </div>
                  <div className="d-flex justify-content-end">
                    <button type="button" className="btn btn-primary text-white"
                      onClick={() => props.updateSetting({ admobBannerId, admobInterstitialId })}>
                      Save AdMob IDs
                    </button>
                  </div>
                </div>
              )}
            </div>
          </div>
        </div>

        {/* ===== PK Battle Settings ===== */}
        <div class="col-md-6 col-12">
          <h5 className="my-3">PK Battle Settings</h5>
          <div class="card">
            <div class="card-body">
              <div class="row">
                <div className="col-12">
                  <h6 class="card-title">PK Gift Unlock Points</h6>
                  <p className="text-muted mb-3">Set the points required to unlock each of the 4 PK special gifts.</p>
                </div>
              </div>
              <form>
                <div className="row">
                  {pkGiftUnlockPoints.map((points, index) => (
                    <div className="col-md-6 mb-3" key={index}>
                      <div className="form-floating">
                        <input
                          type="number"
                          className="form-control"
                          id={`pkGiftUnlockPoints${index}`}
                          value={points}
                          onChange={(e) => {
                            const newPoints = [...pkGiftUnlockPoints];
                            newPoints[index] = Number(e.target.value);
                            setPkGiftUnlockPoints(newPoints);
                          }}
                        />
                        <label htmlFor={`pkGiftUnlockPoints${index}`}>Gift {index + 1} Unlock Points</label>
                      </div>
                    </div>
                  ))}
                </div>
                <div className="d-flex justify-content-end">
                  <button
                    type="button"
                    class="btn text-white btn-primary"
                    onClick={handleSubmit}
                  >
                    Submit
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

export default connect(null, { getSetting, updateSetting, handleSwitch })(
  AppSetting
);
