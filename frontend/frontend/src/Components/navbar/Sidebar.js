import React from "react";
import { Link, useHistory } from "react-router-dom";
import Tooltip from "@mui/material/Tooltip";
import { useDispatch, useSelector } from "react-redux";
import { LOGOUT_ADMIN } from "../../store/Admin/admin.type";
import { warning } from "../../util/Alert";
import $ from "jquery";
import InviteGuestDialog from "../Dialog/InviteGuestDialog";

import Logo from "../../assets/img/friends_forever_logo.png";
import LogoTxt from "../../assets/img/friends_forever_logo.png";

// Import CSS
import "../../assets/css/bootstrap.min.css";
import "../../assets/css/plugins.css";
import "../../assets/css/structure.css";

// JS
import "../../assets/js/bootstrap/js/bootstrap.min.js";
import "../../assets/js/bootstrap/js/popper.min.js";
import "../../assets/js/custom";
import "../../plugins/perfect-scrollbar/perfect-scrollbar.min.js";

import AgentSidebar from "./AgentSidebar";

const Sidebar = () => {
  const dispatch = useDispatch();
  const history = useHistory();
  const { admin } = useSelector((state) => state.admin);
  const role = admin?.role;
  const [isInviteOpen, setIsInviteOpen] = React.useState(false);

  if (role == 2) {
    return (
      <>
        <AgentSidebar onInviteClick={() => setIsInviteOpen(true)} />
        <InviteGuestDialog isOpen={isInviteOpen} onClose={() => setIsInviteOpen(false)} />
      </>
    );
  }

  const handleLogout = async () => {
    try {
      const data = await warning("Logout");
      const yes = data?.isConfirmed;
      if (yes) {
        dispatch({ type: LOGOUT_ADMIN });
        history.push("/");
      }
    } catch (err) {
      console.log(err);
    }
  };

  $(".dropdown-toggle").click(function () {
    $(".dropdown-toggle").removeClass("active");
    $(this).addClass("active");
    $(".dropdown-toggle").attr("aria-expanded", "false");
  });

  const handleToggle = () => {
    $(".collapse").removeClass("show");
  };

  return (
    <div className="sidebar-wrapper sidebar-theme">
      <nav id="sidebar">
        <div className="logoBar">
          <div className="mainLogo">
            <Link to={{ pathname: "/admin/dashboard" }}>
              <img src={Logo} alt="Chat All U Can" width={120} style={{ borderRadius: "16px" }} />
            </Link>
          </div>
        </div>
        <ul className="list-unstyled menu-categories ps" id="accordionExample">
          {/* DashBoard */}
          <Tooltip title="Dashboard" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link
                to={{ pathname: "/admin/dashboard" }}
                data-toggle="collapse"
                className="dropdown-toggle navLink"
              >
                <div className="">
                  <i className="fa-solid fa-house"></i>
                  <span>Dashboard</span>
                </div>
              </Link>
            </li>
          </Tooltip>


          {/* User */}
          <Tooltip title="User" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link
                data-toggle="collapse"
                to={{ pathname: "/admin/user" }}
                className="dropdown-toggle navLink"
              >
                <div className="">
                  <i className="bi bi-people"></i>
                  <span>User</span>
                </div>
              </Link>
            </li>
          </Tooltip>

          {/* Pending Approvals */}
          <Tooltip title="Pending Approvals" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link
                to={{ pathname: "/admin/pendingUsers" }}
                className="dropdown-toggle navLink"
              >
                <div className="">
                  <i className="bi bi-person-plus"></i>
                  <span>Pending Approvals</span>
                </div>
              </Link>
            </li>
          </Tooltip>

          <Tooltip title="Diamond Requests" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link
                data-toggle="collapse"
                to={{ pathname: "/admin/diamond-request" }}
                className="dropdown-toggle navLink"
              >
                <div className="">
                  <i className="bi bi-gem"></i>
                  <span>Diamond Requests</span>
                </div>
              </Link>
            </li>
          </Tooltip>


          {/* User Video */}
          <Tooltip title="User Posts" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link
                data-toggle="collapse"
                to={{ pathname: "/admin/userVideo" }}
                className="dropdown-toggle navLink"
              >
                <div className="">
                  <i className="bi bi-camera-video"></i>
                  <span>User Posts</span>
                </div>
              </Link>
            </li>
          </Tooltip>

          <Tooltip title="Global Posts" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link
                data-toggle="collapse"
                to={{ pathname: "/admin/all-posts" }}
                className="dropdown-toggle navLink"
              >
                <div className="">
                  <i className="bi bi-images"></i>
                  <span>Global Posts</span>
                </div>
              </Link>
            </li>
          </Tooltip>


          {/* Live Monitoring */}
          <Tooltip title="Live Monitoring" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link
                data-toggle="collapse"
                to={{ pathname: "/admin/liveMonitoring" }}
                className="dropdown-toggle navLink"
              >
                <div className="">
                  <i className="bi bi-broadcast"></i>
                  <span>Live Monitoring</span>
                </div>
              </Link>
            </li>
          </Tooltip>

          <Tooltip title="Live Music" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link
                data-toggle="collapse"
                to={{ pathname: "/admin/music" }}
                className="dropdown-toggle navLink"
              >
                <div className="">
                  <i className="bi bi-music-note-list"></i>
                  <span>Live Music</span>
                </div>
              </Link>
            </li>
          </Tooltip>

          <Tooltip title="Room Tasks" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link
                data-toggle="collapse"
                to={{ pathname: "/admin/room-tasks" }}
                className="dropdown-toggle navLink"
              >
                <div className="">
                  <i className="bi bi-list-check"></i>
                  <span>Room Tasks</span>
                </div>
              </Link>
            </li>
          </Tooltip>


          {/* Fake Users Group */}
          <li className="menu">
            <a href="#fakeUsers" data-toggle="collapse" className="dropdown-toggle">
              <div style={{ paddingRight: "10px" }}>
                <i className="bi bi-incognito"></i>
                <span>Fake Users</span>
              </div>
              <div>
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
                  className="feather feather-chevron-right"
                >
                  <polyline points="9 18 15 12 9 6"></polyline>
                </svg>
              </div>
            </a>
            <ul className="collapse submenu list-unstyled" id="fakeUsers" data-parent="#accordionExample">
              <Tooltip title="Manage Fake Users" placement="right">
                <li>
                  <Link
                    to="/admin/fakeUser"
                    className="dropdown-toggle navLink ms-3"
                    data-toggle="collapse"
                  >
                    Accounts
                  </Link>
                </li>
              </Tooltip>
              <Tooltip title="Fake User Posts" placement="right">
                <li>
                  <Link
                    to="/admin/post"
                    className="dropdown-toggle navLink ms-3"
                    data-toggle="collapse"
                  >
                    Posts
                  </Link>
                </li>
                  <li>
                    <Link
                      to="/admin/user/history"
                      className="navLink"
                      onClick={() => sessionStorage.setItem("Tab", "1")}
                    >
                      User History
                    </Link>
                  </li>
                  <li>
                    <Link
                      to="/admin/pendingUsers"
                      className="navLink"
                      onClick={() => sessionStorage.setItem("Tab", "1")}
                    >
                      Pending Users
                    </Link>
                  </li>

              </Tooltip>
            </ul>
          </li>

          {/* Admin Salary */}
          {role === 0 && (
            <Tooltip title="Admin Salary" placement="right">
              <li className="menu" onClick={handleToggle}>
                <Link
                  to="/admin/salary"
                  className="dropdown-toggle navLink"
                  data-toggle="collapse"
                >
                  <div className="">
                    <i className="bi bi-wallet2"></i>
                    <span>Admin Salary</span>
                  </div>
                </Link>
              </li>
            </Tooltip>
          )}

          {/* Admin/Agent Management */}
          {(role == 0 || role == 1) && (
            <Tooltip title="Management" placement="right">
              <li className="menu" onClick={handleToggle}>
                <Link
                  to="/admin/management"
                  className="dropdown-toggle navLink"
                  data-toggle="collapse"
                >
                  <div className="">
                    <i className="bi bi-person-gear"></i>
                    <span>{role == 1 ? "Agent Management" : "Management"}</span>
                  </div>
                </Link>
              </li>
            </Tooltip>
          )}

          {/* App Admins Group */}
          {role === 0 && (
          <li className="menu">
            <a href="#appAdmins" data-toggle="collapse" className="dropdown-toggle">
              <div style={{ paddingRight: "10px" }}>
                <i className="bi bi-person-badge-fill"></i>
                <span>App Admins</span>
              </div>
              <div>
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
                  className="feather feather-chevron-right"
                >
                  <polyline points="9 18 15 12 9 6"></polyline>
                </svg>
              </div>
            </a>
            <ul className="collapse submenu list-unstyled" id="appAdmins" data-parent="#accordionExample">
              <Tooltip title="Manage App Admins" placement="right">
                <li>
                  <Link
                    to="/admin/appAdmins"
                    className="dropdown-toggle navLink ms-3"
                    data-toggle="collapse"
                  >
                    Manage Admins
                  </Link>
                </li>
              </Tooltip>
              <Tooltip title="Manage App Agents" placement="right">
                <li>
                  <Link
                    to="/admin/appAgents"
                    className="dropdown-toggle navLink ms-3"
                    data-toggle="collapse"
                  >
                    Manage Agents
                  </Link>
                </li>
              </Tooltip>
              <Tooltip title="App Admin Logs" placement="right">
                <li>
                  <Link
                    to="/admin/appAdminLogs"
                    className="dropdown-toggle navLink ms-3"
                    data-toggle="collapse"
                  >
                    Logs
                  </Link>
                </li>
              </Tooltip>
            </ul>
          </li>
          )}

          {/* Coin Plans */}
          <li className="menu">
            <a href="#coinPlan" data-toggle="collapse" className="dropdown-toggle">
              <div style={{ paddingRight: "10px" }}>
                <i className="fa-solid fa-coins"></i>
                <span>Coin Plans</span>
              </div>
              <div>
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
                  className="feather feather-chevron-right"
                >
                  <polyline points="9 18 15 12 9 6"></polyline>
                </svg>
              </div>
            </a>
            <ul className="collapse submenu list-unstyled" id="coinPlan" data-parent="#accordionExample">
              <Tooltip title="Coin Plans" placement="right">
                <li>
                  <Link
                    to="/admin/starPlan"
                    className="dropdown-toggle navLink ms-3"
                    data-toggle="collapse"
                  >
                    Coin Plans
                  </Link>
                </li>
              </Tooltip>
              <Tooltip title="VIP Plans" placement="right">
                <li>
                  <Link
                    to="/admin/vip-plans"
                    className="dropdown-toggle navLink ms-3"
                    onClick={() => sessionStorage.setItem("Tab", "1")}
                  >
                    VIP Plans
                  </Link>
                </li>
              </Tooltip>
              <Tooltip title="Purchase History" placement="right">
                <li>
                  <Link
                    to="/admin/purchaseHistory"
                    className="dropdown-toggle navLink ms-3"
                    data-toggle="collapse"
                  >
                    Purchase History
                  </Link>
                </li>
              </Tooltip>
            </ul>
          </li>

          {/* Agent Coin Sell Requests */}
          {role === 0 && (
            <Tooltip title="Agent Coin Requests" placement="right">
              <li className="menu" onClick={handleToggle}>
                <Link
                  to="/admin/coinRequests"
                  className="dropdown-toggle navLink"
                  data-toggle="collapse"
                >
                  <div className="">
                    <i className="bi bi-wallet-fill"></i>
                    <span>Agent Coin Requests</span>
                  </div>
                </Link>
              </li>
            </Tooltip>
          )}

          
          {/* Coupons */}
          {role === 0 && (
            <Tooltip title="Coupons" placement="right">
              <li className="menu" onClick={handleToggle}>
                <Link
                  to="/admin/coupons"
                  className="dropdown-toggle navLink"
                  data-toggle="collapse"
                >
                  <div className="">
                    <i className="bi bi-ticket-perforated"></i>
                    <span>Coupons</span>
                  </div>
                </Link>
              </li>
            </Tooltip>
          )}

          {/* Monthly Cards */}
          {role === 0 && (
            <Tooltip title="Monthly Cards" placement="right">
              <li className="menu" onClick={handleToggle}>
                <Link
                  to="/admin/monthlyCards"
                  className="dropdown-toggle navLink"
                  data-toggle="collapse"
                >
                  <div className="">
                    <i className="bi bi-credit-card-2-front"></i>
                    <span>Monthly Cards</span>
                  </div>
                </Link>
              </li>
            </Tooltip>
          )}

{/* Gift */}
          {role === 0 && (
            <Tooltip title="Gift" placement="right">
              <li className="menu" onClick={handleToggle}>
                <Link
                  to="/admin/gift"
                  className="dropdown-toggle navLink"
                  data-toggle="collapse"
                >
                  <div className="">
                    <i className="bi bi-gift"></i>
                    <span>Gift</span>
                  </div>
                </Link>
              </li>
            </Tooltip>
          )}
          {role === 0 && (
            <>
              <Tooltip title="Emojis" placement="right">
                <li className="menu" onClick={handleToggle}>
                  <Link
                    to="/admin/emojis"
                    className="dropdown-toggle navLink"
                    data-toggle="collapse"
                  >
                    <div className="">
                      <i className="bi bi-emoji-smile"></i>
                      <span>Emojis</span>
                    </div>
                  </Link>
                </li>
              </Tooltip>
              <Tooltip title="Banners" placement="right">
                <li className="menu">
                  <Link
                    to="/admin/banner"
                    aria-expanded="false"
                    className="dropdown-toggle navLink"
                  >
                    <div className="">
                      <i className="fa-solid fa-images"></i>
                      <span>Banners</span>
                    </div>
                  </Link>
                </li>
              </Tooltip>
              <Tooltip title="VIP Badges" placement="right">
                <li className="menu" onClick={handleToggle}>
                <Link
                  to="/admin/vip-badges"
                  className="dropdown-toggle navLink"
                  data-toggle="collapse"
                >
                  <div className="">
                    <i className="bi bi-shield-fill-check"></i>
                    <span>VIP Badges</span>
                  </div>
                </Link>
              </li>
            </Tooltip>
              <Tooltip title="App Assets" placement="right">
                <li className="menu" onClick={handleToggle}>
                  <Link
                    to="/admin/app-assets"
                    className="dropdown-toggle navLink"
                    data-toggle="collapse"
                  >
                    <div className="">
                      <i className="bi bi-images"></i>
                      <span>App Assets</span>
                    </div>
                  </Link>
                </li>
              </Tooltip>
            </>
          )}

          {/* Report */}
          <li className="menu">
            <a href="#elements" data-toggle="collapse" className="dropdown-toggle">
              <div style={{ paddingRight: "10px" }}>
                <i className="bi bi-receipt-cutoff"></i>
                <span>Report</span>
              </div>
              <div>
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
                  className="feather feather-chevron-right"
                >
                  <polyline points="9 18 15 12 9 6"></polyline>
                </svg>
              </div>
            </a>
            <ul className="collapse submenu list-unstyled" id="elements" data-parent="#accordionExample">
              <Tooltip title="Post Report" placement="right">
                <li>
                  <Link
                    to="/admin/postReport"
                    className="dropdown-toggle navLink ms-3"
                    data-toggle="collapse"
                  >
                    Post Report
                  </Link>
                </li>
              </Tooltip>
              <Tooltip title="Profile Report" placement="right">
                <li>
                  <Link
                    to="/admin/profileReport"
                    className="dropdown-toggle navLink ms-3"
                    data-toggle="collapse"
                  >
                    Profile Report
                  </Link>
                </li>
              </Tooltip>
            </ul>
          </li>

          {/* Verification */}
          <Tooltip title="Verification" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link
                to="/admin/verification"
                className="dropdown-toggle navLink"
                data-toggle="collapse"
              >
                <div className="">
                  <i className="bi bi-patch-check"></i>
                  <span>Verification</span>
                </div>
              </Link>
            </li>
          </Tooltip>

          {/* Stories */}
          <Tooltip title="Stories" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link
                to="/admin/stories"
                className="dropdown-toggle navLink"
                data-toggle="collapse"
              >
                <div className="">
                  <i className="bi bi-play-circle"></i>
                  <span>Stories</span>
                </div>
              </Link>
            </li>
          </Tooltip>

          {/* Message Requests */}
          <Tooltip title="Message Requests" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link
                to="/admin/messageRequests"
                className="dropdown-toggle navLink"
                data-toggle="collapse"
              >
                <div className="">
                  <i className="bi bi-chat-left-dots"></i>
                  <span>Message Requests</span>
                </div>
              </Link>
            </li>
          </Tooltip>

          {/* PK Battles */}
          <Tooltip title="PK Battles" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link
                to="/admin/pkBattles"
                className="dropdown-toggle navLink"
                data-toggle="collapse"
              >
                <div className="">
                  <i className="bi bi-trophy"></i>
                  <span>PK Battles</span>
                </div>
              </Link>
            </li>
          </Tooltip>

          {/* Moderation Queue */}
          <Tooltip title="Moderation Queue" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link
                to="/admin/moderation"
                className="dropdown-toggle navLink"
                data-toggle="collapse"
              >
                <div className="">
                  <i className="bi bi-shield-exclamation"></i>
                  <span>Moderation Queue</span>
                </div>
              </Link>
            </li>
          </Tooltip>

          {/* Redeem */}
          {(role === 0 || role === 1) && (
            <li className="menu">
            <a href="#dashboard" data-toggle="collapse" className="dropdown-toggle">
              <div style={{ paddingRight: "10px" }}>
                <i className="bi bi-credit-card-2-front"></i>
                <span>Redeem</span>
              </div>
              <div>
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
                  className="feather feather-chevron-right"
                >
                  <polyline points="9 18 15 12 9 6"></polyline>
                </svg>
              </div>
            </a>
            <ul className="collapse submenu list-unstyled" id="dashboard" data-parent="#accordionExample">
              <Tooltip title="Pending Redeem" placement="right">
                <li>
                  <Link
                    to="/admin/pendingRedeem"
                    className="dropdown-toggle navLink ms-3"
                    data-toggle="collapse"
                  >
                    Pending Redeem
                  </Link>
                </li>
              </Tooltip>
              <Tooltip title="Accepted Redeem" placement="right">
                <li>
                  <Link
                    to="/admin/acceptedRedeem"
                    className="dropdown-toggle navLink ms-3"
                    data-toggle="collapse"
                  >
                    Accepted Redeem
                  </Link>
                </li>
              </Tooltip>
              <Tooltip title="Decline Redeem" placement="right">
                <li>
                  <Link
                    to="/admin/declineRedeem"
                    className="dropdown-toggle navLink ms-3"
                    data-toggle="collapse"
                  >
                    Declined Redeem
                  </Link>
                </li>
              </Tooltip>
            </ul>
          </li>
          )}

          {/* Withdraw */}
          {role === 0 ? (
            <>
            <Tooltip title="Withdraw" placement="right">
              <li className="menu" onClick={handleToggle}>
                <Link
                  to="/admin/withdraw"
                  className="dropdown-toggle navLink"
                  data-toggle="collapse"
                >
                  <div className="">
                    <i className="bi bi-cash-coin"></i>
                    <span>Withdraw</span>
                  </div>
                </Link>
              </li>
            </Tooltip>
            <Tooltip title="Sell Coins" placement="right">
              <li className="menu" onClick={handleToggle}>
                <Link
                  to="/admin/sellCoins"
                  className="dropdown-toggle navLink"
                  data-toggle="collapse"
                >
                  <div className="">
                    <i className="fa-solid fa-coins"></i>
                    <span>Sell Coins</span>
                  </div>
                </Link>
              </li>
            </Tooltip>
            </>
          ) : (
            role === 1 && (
              <Tooltip title="My Withdrawals" placement="right">
                <li className="menu" onClick={handleToggle}>
                  <Link
                    to="/admin/myWithdraw"
                    className="dropdown-toggle navLink"
                    data-toggle="collapse"
                  >
                    <div className="">
                      <i className="bi bi-cash-coin"></i>
                      <span>My Withdrawals</span>
                    </div>
                  </Link>
                </li>
              </Tooltip>
            )
          )}

          {/* Profile */}
          <Tooltip title="Profile" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link to="/admin/profile" className="dropdown-toggle navLink">
                <div className="">
                  <i className="fa-solid fa-user"></i>
                  <span>Profile</span>
                </div>
              </Link>
            </li>
          </Tooltip>

          {/* Settings */}
          {role === 0 && (
            <li className="menu">
              <a href="#components" data-toggle="collapse" className="dropdown-toggle gift">
                <div style={{ paddingRight: "10px" }}>
                  <i className="fa-solid fa-gear"></i>
                  <span>Setting</span>
                </div>
                <div>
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
                    className="feather feather-chevron-right"
                  >
                    <polyline points="9 18 15 12 9 6"></polyline>
                  </svg>
                </div>
              </a>
              <ul className="collapse submenu list-unstyled" id="components" data-parent="#accordionExample">
                <Tooltip title="App Setting" placement="right">
                  <li>
                    <Link
                      to="/admin/appSetting"
                      data-toggle="collapse"
                      className="dropdown-toggle navLink ms-3"
                    >
                      App Setting
                    </Link>
                  </li>
                </Tooltip>
                <Tooltip title="Payment Setting" placement="right">
                  <li>
                    <Link
                      to="/admin/paymentSetting"
                      className="dropdown-toggle navLink ms-3"
                      data-toggle="collapse"
                    >
                      Payment Setting
                    </Link>
                  </li>
                </Tooltip>
              </ul>
            </li>
          )}

          {/* Logout */}
          <Tooltip title="Logout" placement="right">
            <li className="menu" onClick={handleLogout}>
              <a className="dropdown-toggle navLink" style={{ cursor: "pointer" }}>
                <div className="">
                  <i className="fa-solid fa-right-from-bracket"></i>
                  <span>Logout</span>
                </div>
              </a>
            </li>
          </Tooltip>

          {/* Spacer */}
          <li className="menu" style={{ height: "100px" }}></li>
        </ul>
      </nav>
    </div>
  );
};

export default Sidebar;
