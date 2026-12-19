import React, { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import dayjs from "dayjs";
import { apiInstanceFetch } from "../util/api";
import { baseURL } from "../util/config";
import male from "../assets/img/male.png";

const LiveMonitoring = () => {
  const [liveData, setLiveData] = useState([]);
  const [audienceList, setAudienceList] = useState([]);
  const [showAudienceModal, setShowAudienceModal] = useState(false);
  const [selectedHost, setSelectedHost] = useState("");

  const fetchLiveMonitoring = async () => {
    try {
      const res = await apiInstanceFetch.get("/liveUSer/admin/live");
      if (res.status) {
        setLiveData(res.liveMonitoring);
      }
    } catch (error) {
      console.error("Error fetching live monitoring data:", error);
    }
  };

  useEffect(() => {
    fetchLiveMonitoring();
    const interval = setInterval(fetchLiveMonitoring, 10000); // refresh every 10 seconds
    return () => clearInterval(interval);
  }, []);

  const handleShowAudience = (audience, hostName) => {
    setAudienceList(audience);
    setSelectedHost(hostName);
    setShowAudienceModal(true);
  };

  return (
    <>
      <div className="row py-2 align-items-center">
        <div className="col-xl-6 col-md-6 col-sm-12 col-12">
          <h4 className="table_title">Live Monitoring</h4>
        </div>
        <div className="col-xl-6 col-md-6 col-sm-12 col-12">
          <div className="breadcrumb-four float-right">
            <ul className="breadcrumb">
              <li>
                <Link to="/admin/dashboard">
                  <svg
                    xmlns="http://www.w3.org/2000/svg"
                    width="24"
                    height="24"
                    viewBox="0 0 24 24"
                    fill="none"
                    stroke="currentColor"
                    strokeWidth="2"
                    strokeLinecap="round"
                    strokeLinejoin="round"
                    className="feather feather-home"
                  >
                    <path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"></path>
                    <polyline points="9 22 9 12 15 12 15 22"></polyline>
                  </svg>
                </Link>
              </li>
              <li className="active">
                <a href={() => false}>Live Monitoring</a>
              </li>
            </ul>
          </div>
        </div>
      </div>

      <div className="row layout-top-spacing">
        <div className="col-lg-12 col-12 layout-spacing">
          <div className="statbox widget">
            <div className="widget-content widget-content-area pt-0">
              <div className="table-responsive" style={{ maxHeight: "700px" }}>
                <table className="table table-striped">
                  <thead className="sticky-top" style={{ top: "-1px", background: "#f1f2f3" }}>
                    <tr className="text-center">
                      <th>Host</th>
                      <th>Type</th>
                      <th>Room ID / Channel</th>
                      <th>Audience</th>
                      <th>Status</th>
                      <th>Started At</th>
                      <th>Action</th>
                    </tr>
                  </thead>
                  <tbody className="text-capitalize text-center">
                    {liveData.length > 0 ? (
                      liveData.map((live, index) => (
                        <tr key={index}>
                          <td className="text-left">
                            <div className="d-flex align-items-center">
                              <img
                                src={live.hostImage || male}
                                alt=""
                                style={{
                                  width: "40px",
                                  height: "40px",
                                  borderRadius: "50%",
                                  objectFit: "cover",
                                  marginRight: "10px",
                                  border: "2px solid #e74c3c"
                                }}
                                onError={(e) => { e.target.src = male; }}
                              />
                              <div>
                                <div style={{ fontWeight: "600" }}>{live.hostName}</div>
                                <div style={{ fontSize: "11px", color: "#888" }}>@{live.hostUsername}</div>
                              </div>
                            </div>
                          </td>
                          <td>
                            <span className={`badge ${
                              live.type === "Audio Board" ? "badge-info" : 
                              live.type === "Multi-Guest" ? "badge-warning" : "badge-success"
                            }`}>
                              {live.type}
                            </span>
                          </td>
                          <td>
                            <code style={{ fontSize: "12px" }}>{live.channel}</code>
                          </td>
                          <td>
                            <div style={{ fontWeight: "bold", fontSize: "16px" }}>
                              <i className="bi bi-people-fill text-primary mr-2"></i>
                              {live.audienceCount}
                            </div>
                          </td>
                          <td>
                            <span className="badge badge-danger" style={{ padding: "2px 8px", borderRadius: "4px" }}>
                              ● LIVE
                            </span>
                          </td>
                          <td style={{ fontSize: "12px" }}>
                            {dayjs(live.startTime).format("DD MMM, HH:mm")}
                            <div style={{ fontSize: "10px", color: "#888" }}>{dayjs(live.startTime).fromNow()}</div>
                          </td>
                          <td>
                            <button
                              className="btn btn-sm btn-primary"
                              onClick={() => handleShowAudience(live.audience, live.hostName)}
                            >
                              View Audience
                            </button>
                          </td>
                        </tr>
                      ))
                    ) : (
                      <tr>
                        <td colSpan="7" className="text-center py-5">
                          <div className="py-4">
                            <i className="bi bi-broadcast text-muted" style={{ fontSize: "48px" }}></i>
                            <p className="mt-2 text-muted">No active live streams at the moment.</p>
                          </div>
                        </td>
                      </tr>
                    )}
                  </tbody>
                </table>
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* Audience Modal */}
      {showAudienceModal && (
        <div className="modal fade show" style={{ display: "block", backgroundColor: "rgba(0,0,0,0.5)" }}>
          <div className="modal-dialog modal-dialog-centered">
            <div className="modal-content" style={{ borderRadius: "15px", border: "none" }}>
              <div className="modal-header" style={{ borderBottom: "1px solid #eee" }}>
                <h5 className="modal-title" style={{ fontWeight: "600" }}>
                  Audience List - {selectedHost}'s Room
                </h5>
                <button
                  type="button"
                  className="close"
                  onClick={() => setShowAudienceModal(false)}
                >
                  <span>&times;</span>
                </button>
              </div>
              <div className="modal-body" style={{ maxHeight: "400px", overflowY: "auto", padding: "0" }}>
                {audienceList.length > 0 ? (
                  <ul className="list-group list-group-flush">
                    {audienceList.map((user, idx) => (
                      <li key={idx} className="list-group-item d-flex align-items-center">
                        <img
                          src={user.profileImage || male}
                          alt=""
                          style={{
                            width: "35px",
                            height: "35px",
                            borderRadius: "50%",
                            objectFit: "cover",
                            marginRight: "15px"
                          }}
                          onError={(e) => { e.target.src = male; }}
                        />
                        <div style={{ fontWeight: "500" }}>{user.name}</div>
                      </li>
                    ))}
                  </ul>
                ) : (
                  <div className="text-center py-5">
                    <p className="text-muted mb-0">No active audience members.</p>
                  </div>
                )}
              </div>
              <div className="modal-footer" style={{ borderTop: "1px solid #eee" }}>
                <button
                  type="button"
                  className="btn btn-secondary"
                  onClick={() => setShowAudienceModal(false)}
                  style={{ borderRadius: "8px" }}
                >
                  Close
                </button>
              </div>
            </div>
          </div>
        </div>
      )}
    </>
  );
};

export default LiveMonitoring;
