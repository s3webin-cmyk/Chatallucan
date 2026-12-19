import React from "react";
import { Link, useHistory } from "react-router-dom";
import Tooltip from "@mui/material/Tooltip";
import { useDispatch } from "react-redux";
import { LOGOUT_ADMIN } from "../../store/Admin/admin.type";
import { warning } from "../../util/Alert";
import $ from "jquery";

import Logo from "../../assets/img/friends_forever_logo.png";
import LogoTxt from "../../assets/img/friends_forever_logo.png";

const AgentSidebar = ({ onInviteClick }) => {
  const dispatch = useDispatch();
  const history = useHistory();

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

  const handleToggle = () => {
    $(".collapse").removeClass("show");
  };

  return (
    <div className="sidebar-wrapper sidebar-theme">
      <nav id="sidebar">
        <div className="logoBar">
          <div className="mainLogo">
            <Link to={{ pathname: "/admin/dashboard" }}>
              <img src={Logo} alt="Chat All U Can Agent Portal" width={120} style={{ borderRadius: "16px" }} />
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

          {/* Sell Coins */}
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

          {/* Diamond Requests */}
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

          {/* User */}
          <Tooltip title="My Users" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link
                data-toggle="collapse"
                to={{ pathname: "/admin/user" }}
                className="dropdown-toggle navLink"
              >
                <div className="">
                  <i className="bi bi-people"></i>
                  <span>My Users</span>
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

          {/* Profile */}
          <Tooltip title="Profile" placement="right">
            <li className="menu" onClick={handleToggle}>
              <Link to="/admin/profile" className="dropdown-toggle">
                <div className="">
                  <i className="fa-solid fa-user"></i>
                  <span>Profile</span>
                </div>
              </Link>
            </li>
          </Tooltip>

          {/* Withdraw */}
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

          {/* Invite Guest */}
          <Tooltip title="Invite User" placement="right">
            <li className="menu" onClick={() => { handleToggle(); onInviteClick(); }}>
              <a className="dropdown-toggle navLink" style={{ cursor: "pointer" }}>
                <div className="">
                  <i className="fa-solid fa-user-plus"></i>
                  <span>Invite User</span>
                </div>
              </a>
            </li>
          </Tooltip>

        </ul>
        {/* Logout */}
        <div className="sidebar-bottom">
          <ul className="list-unstyled menu-categories">
            <Tooltip title="Logout" placement="right">
              <li className="menu">
                <a onClick={handleLogout} className="dropdown-toggle" style={{ cursor: "pointer" }}>
                  <div className="">
                    <i className="fa-solid fa-right-from-bracket"></i>
                    <span>Logout</span>
                  </div>
                </a>
              </li>
            </Tooltip>
          </ul>
        </div>
      </nav>
    </div>
  );
};

export default AgentSidebar;
