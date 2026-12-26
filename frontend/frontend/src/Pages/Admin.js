import React, { useEffect } from "react";
import { useDispatch } from "react-redux";
import { Route, Switch, useHistory, useRouteMatch } from "react-router-dom";
import axios from "axios";
import { LOGIN_ADMIN } from "../store/Admin/admin.type";
import Navbar from "../Components/navbar/Navbar";
import Sidebar from "../Components/navbar/Sidebar";
import UserTable from "../Components/table/UserTable";
import Dashboard from "./Dashboard";

//css
// import "../assets/js/bootstrap/css/bootstrap.min.css";
// import "../assets/css/plugins.css";
// import "../assets/css/structure.css";
import "../assets/css/tables/table-basic.css";
import "../assets/css/elements/search.css";
import "../assets/css/forms/switches.css";
import "../assets/css/elements/breadcrumb.css";
import "../assets/css/tables/table-basic.css";
import "../assets/css/newStyle.css";
//js
import "../assets/js/bootstrap/js/bootstrap.min.js";
import "../assets/js/bootstrap/js/popper.min.js";
import "../assets/js/app";

//component

import Gift from "./Gift";
import Emojis from "./Emojis";
import CoinPlanTable from "../Components/table/CoinPlanTable";
import CouponTable from "../Components/table/CouponTable";
import MonthlyCardTable from "../Components/table/MonthlyCardTable";

import AddGift from "../Components/Dialog/Gift/AddGift";
import PostReport from "../Components/table/PostReport";
import ProfileReport from "../Components/table/ProfileReport";
import UserProflie from "./UserProflie";
import Proflie from "./Proflie";
import UserHistory from "../Components/table/UserHistory";
import PaymentSetting from "./PaymentSetting";
import AppSetting from "./AppSetting";
import Error404 from "./Error404";
import RedeemPending from "../Components/table/RedeemPending";
import RedeemAccepted from "../Components/table/RedeemAccepted";
import RedeemDecline from "../Components/table/RedeemDecline";
import PurchaseHistory from "../Components/table/PurchaseHistory";
import Withdraw from "../Components/table/Withdraw";
import AgentWithdraw from "../Components/table/AgentWithdraw";
import FakeUser from "../Components/table/FakeUser";
import FakePostTable from "../Components/table/FakePostTable";
import VerificationTable from "../Components/table/VerificationTable";
import StoryTable from "../Components/table/StoryTable";
import MessageRequestTable from "../Components/table/MessageRequestTable";
import PKBattleTable from "../Components/table/PKBattleTable";
import ModerationQueue from "../Components/table/ModerationQueue";
import AdminManagementTable from "../Components/table/AdminManagementTable";
import PendingUserTable from "../Components/table/PendingUserTable";
import UserVideoTable from "../Components/table/UserVideoTable";
import LiveMonitoring from "./LiveMonitoring";

import SalaryTable from "../Components/table/SalaryTable";
import CoinSellAgent from "./CoinSellAgent";
import CoinSellAdmin from "./CoinSellAdmin";

import AppAdminTable from "../Components/table/AppAdminTable";
import AppAgentTable from "../Components/table/AppAgentTable";
import AppAdminLogsTable from "../Components/table/AppAdminLogsTable";
import VipBadgeTable from "../Components/table/VipBadgeTable";
import AppAssetsTable from "../Components/table/AppAssetsTable";
import DiamondRequestTable from "../Components/table/DiamondRequestTable";
import MusicTable from "../Components/table/MusicTable";
import VipPlanTable from "../Components/table/VipPlanTable";
import AllPostsTable from "../Components/table/AllPostsTable";
import RoomTaskTable from "../Components/table/RoomTaskTable";


import { getProfile } from "../store/Admin/admin.action";

const Admin = () => {
  const history = useHistory();
  const location = useRouteMatch();
  const dispatch = useDispatch();

  useEffect(() => {
    dispatch(getProfile());
    if (history.path === "/admin/dashboard") {
      history.push("/admin/dashboard");
    }

    // Silent keep-alive heartbeat every 5 minutes so admin session never times out
    const keepAlive = setInterval(() => {
      const currentToken = localStorage.getItem("token");
      if (!currentToken || currentToken === "null" || currentToken === "undefined") return;
      axios
        .get("admin/refreshToken")
        .then((res) => {
          if (res?.data?.status && res?.data?.token) {
            dispatch({ type: LOGIN_ADMIN, payload: res.data.token });
          }
        })
        .catch(() => {});
    }, 5 * 60 * 1000);

    return () => clearInterval(keepAlive);
  }, [dispatch]);
  return (
    <>
      <Navbar />

      <div
        class="main-container"
        id="container"
        style={{ backgroundColor: "#fff" }}
      >
        {/* <div class="overlay"></div> */}
        <Sidebar />
        <div id="content" class="main-content">
          <div class="layout-px-spacing mt-4">
            <Switch>
              <Route
                path={`${location.path}/dashboard`}
                component={Dashboard}
              />
              <Route path={`${location.path}/profile`} component={Proflie} />

              <Route
                path={`${location.path}/user`}
                exact
                component={UserTable}
              />
              <Route
                path={`${location.path}/userVideo`}
                exact
                component={UserVideoTable}
              />
              <Route
                path={`${location.path}/pendingUsers`}
                exact
                component={PendingUserTable}
              />
              <Route
                path={`${location.path}/liveMonitoring`}
                exact
                component={LiveMonitoring}
              />
              <Route
                path={`${location.path}/fakeUser`}
                exact
                component={FakeUser}
              />
              <Route
                path={`${location.path}/user/history`}
                exact
                component={UserHistory}
              />
              <Route
                path={`${location.path}/user/userProfile`}
                component={UserProflie}
              />
              <Route
                path={`${location.path}/post`}
                exact
                component={FakePostTable}
              />

              <Route path={`${location.path}/gift`} exact component={Gift} />
              <Route
                exact
                path={`${location.path}/gift/giftAdd`}
                component={AddGift}
              />

              <Route
                exact
                path={`${location.path}/gift/dialog`}
                component={AddGift}
              />

              <Route
                path={`${location.path}/starPlan`}
                exact
                component={CoinPlanTable}
              />
              {/* <Route
                path={`${location.path}/banner`}
                exact
                component={Banner}
              /> */}

              <Route exact path={`${location.path}/gift`} component={Gift} />

              <Route
                path={`${location.path}/pendingRedeem`}
                exact
                component={RedeemPending}
              />
              <Route
                path={`${location.path}/acceptedRedeem`}
                exact
                component={RedeemAccepted}
              />
              <Route
                path={`${location.path}/declineRedeem`}
                exact
                component={RedeemDecline}
              />
              <Route
                path={`${location.path}/verification`}
                exact
                component={VerificationTable}
              />
              <Route
                path={`${location.path}/stories`}
                exact
                component={StoryTable}
              />
              <Route
                path={`${location.path}/messageRequests`}
                exact
                component={MessageRequestTable}
              />
              <Route
                path={`${location.path}/pkBattles`}
                exact
                component={PKBattleTable}
              />
              <Route
                path={`${location.path}/moderation`}
                exact
                component={ModerationQueue}
              />
              <Route
                path={`${location.path}/postReport`}
                exact
                component={PostReport}
              />
              <Route
                path={`${location.path}/withdraw`}
                exact
                component={Withdraw}
              />
              <Route
                path={`${location.path}/myWithdraw`}
                exact
                component={AgentWithdraw}
              />
              <Route
                path={`${location.path}/profileReport`}
                exact
                component={ProfileReport}
              />
              <Route
                path={`${location.path}/appSetting`}
                exact
                component={AppSetting}
              />
              <Route
                path={`${location.path}/paymentSetting`}
                exact
                component={PaymentSetting}
              />
              <Route
                path={`${location.path}/management`}
                exact
                component={AdminManagementTable}
              />
              <Route
                path={`${location.path}/appAdmins`}
                exact
                component={AppAdminTable}
              />
              <Route
                path={`${location.path}/appAgents`}
                exact
                component={AppAgentTable}
              />
              <Route
                path={`${location.path}/appAdminLogs`}
                exact
                component={AppAdminLogsTable}
              />
              <Route
                path={`${location.path}/vip-badges`}
                exact
                component={VipBadgeTable}
              />
              <Route
                path={`${location.path}/emojis`}
                exact
                component={Emojis}
              />
              <Route
                path={`${location.path}/app-assets`}
                exact
                component={AppAssetsTable}
              />
              <Route
                path={`${location.path}/salary`}
                exact
                component={SalaryTable}
              />
              <Route
                path={`${location.path}/sellCoins`}
                exact
                component={CoinSellAgent}
              />
              <Route
                path={`${location.path}/coinRequests`}
                exact
                component={CoinSellAdmin}
              />
              <Route
                path={`${location.path}/purchaseHistory`}
                exact
                component={PurchaseHistory}
              />
              <Route path={`${location.path}/diamond-request`} exact component={DiamondRequestTable} />
              <Route path={`${location.path}/music`} exact component={MusicTable} />
              <Route path={`${location.path}/vip-plans`} exact component={VipPlanTable} />
              <Route path={`${location.path}/all-posts`} exact component={AllPostsTable} />
              <Route path={`${location.path}/room-tasks`} exact component={RoomTaskTable} />
              <Route path={`${location.path}/coupons`} exact component={CouponTable} />
              <Route path={`${location.path}/monthlyCards`} exact component={MonthlyCardTable} />
              <Route path={`${location.path}/*`} exact component={Error404} />
            </Switch>
          </div>
        </div>
      </div>
    </>
  );
};

export default Admin;
