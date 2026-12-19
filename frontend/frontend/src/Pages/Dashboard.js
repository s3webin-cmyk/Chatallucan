import React, { useState } from "react";
import { useEffect } from "react";
import { connect, useDispatch, useSelector } from "react-redux";
import { Link } from "react-router-dom";
import "../assets/css/custom.css";
import Chart from "react-apexcharts";
import {
  getDashboard,
  getChartAnalcite,
} from "../store/dashboard/dashboard.action";
import { Line, Doughnut } from "react-chartjs-2";
import { Chart as ChartJS } from "chart.js/auto";
import DateRangePicker from "react-bootstrap-daterangepicker";
import "bootstrap-daterangepicker/daterangepicker.css";
import dayjs from "dayjs";
import DashboardBox from "../Components/Dialog/DashboardBox";
import { projectName } from "../util/config";
import InviteGuestDialog from "../Components/Dialog/InviteGuestDialog";

const Dashboard = (props) => {
  const { dashboard, analytic } = useSelector((state) => state.dashboard);
  const { admin } = useSelector((state) => state.admin);
  const dispatch = useDispatch();

  const [isInviteOpen, setIsInviteOpen] = useState(false);

  let label = [];
  let dataUser = [];
  const [startDate, setStartDate] = useState("");
  const [endDate, setEndDate] = useState("");
  const [date, setDate] = useState("week");

  const today = new Date();

  const prevWeekStart = new Date(
    today.getFullYear(),
    today.getMonth(),
    today.getDate() - 6
  );

  const prevWeekEnd = new Date(
    today.getFullYear(),
    today.getMonth(),
    today.getDate() + 1
  );

  // Format the dates as strings (in YYYY-MM-DD format)
  const prevWeekStartStr = prevWeekStart.toISOString().slice(0, 10);
  const prevWeekEndStr = prevWeekEnd.toISOString().slice(0, 10);

  useEffect(() => {
    dispatch(getDashboard()); // eslint-disable-next-line
    dispatch(getChartAnalcite("USER", date, prevWeekStartStr, prevWeekEndStr));
  }, [dispatch]);

  useEffect(() => {
    dispatch(getChartAnalcite("USER", date, startDate, endDate));
  }, [dispatch, date]);

  var state = {
    options: {
      chart: {
        width: "100%",
        height: 350,
        type: "area",
        stroke: {
          curve: "smooth",
          width: 3,
        },
        dataLabels: {
          enabled: false,
        },
        zoom: {
          type: "x",
          enabled: false,
          autoScaleYaxis: false,
        },
        toolbar: {
          autoSelected: "zoom",
        },
        fill: {
          type: "gradient",
          gradient: {
            shadeIntensity: 1,
            inverseColors: false,
            opacityFrom: 0.45,
            opacityTo: 0.05,
            stops: [100, 100, 100],
          },
        },
        dropShadow: {
          enabled: true,
          enabledOnSeries: undefined,
          top: 1,
          left: 2,
          blur: 3,
          color: "#fff",
          opacity: 0.35,
        },
      },

      colors: ["#e91e63"],
      xaxis: {
        categories: label,
      },
    },
    series: [
      {
        name: "User",
        data: dataUser,
      },
    ],
  };

  const chartData = {
    labels: label,
    datasets: [
      {
        label: "user",
        data: dataUser,
        fill: true,
        fillOpacity: 1,
        backgroundColor: "#EDE7F6 ",
        borderColor: "#673ab7",
        lineTension: 0.5,
      },
    ],
  };

  if (analytic && analytic.length > 0) {
    analytic.map((data_) => {
      const newDate = data_._id;
      const date = newDate.split("T");
      label.push(date[0]);
      dataUser.push(data_.count);
    });
  }

  //Apply button function for analytic
  const handleApply = (event, picker) => {
    const start = dayjs(picker.startDate).format("YYYY-MM-DD");

    const end = dayjs(picker.endDate).format("YYYY-MM-DD");

    setStartDate(start);
    setEndDate(end);
    setDate("");
    dispatch(getChartAnalcite("USER", "", start, end));
  };

  //Cancel button function for analytic
  const handleCancel = (event, picker) => {
    picker?.element.val("");
    setStartDate("");
    setEndDate("");
    setDate("");
    dispatch(getChartAnalcite("USER", "week", startDate, endDate));
  };
  return (
    <>
      <InviteGuestDialog isOpen={isInviteOpen} onClose={() => setIsInviteOpen(false)} />
      <div className="row my-2  align-items-center ">
        <div class="col-xl-6 col-md-6 col-sm-12 col-12 py-3">
          <h4 className="mb-0 fw-bold">Hi, Welcome back!</h4>
          <p style={{ color: "#87CEEB" }} className="fw-medium">
            {projectName} app monitoring dashboard.
          </p>
        </div>
        <div class="col-xl-6 col-md-6 col-sm-12 col-12 ">
          <div class="breadcrumb-four float-right">
            <ul class="breadcrumb">
              <li className="active">
                <Link to="/admin/dashboard">
                  <i class="bi bi-house-door-fill fs-5"></i>
                </Link>
              </li>
            </ul>
          </div>
        </div>
      </div>

      <div class="row row-sm mt-3">
        {/* Total Users */}
        <DashboardBox
          boxColor={`#EE0072`}
          url={`/admin/user`}
          icon={`fa-solid fa-users`}
          title={`Total Users`}
          value={dashboard?.totalUser ? dashboard?.totalUser : 0}
        />

        {/* Online Users */}
        <DashboardBox
          boxColor={`#713FFF`}
          url={`/admin/user`}
          icon={`fa-solid fa-earth-europe`}
          title={`Online Users`}
          value={dashboard?.activeUser ? dashboard?.activeUser : 0}
        />

        {/* Pending Approvals */}
        <DashboardBox
          boxColor={`#FFC107`}
          url={`/admin/pendingUsers`}
          icon={`fa-solid fa-user-clock`}
          title={`Pending Approvals`}
          value={dashboard?.pendingUser ? dashboard?.pendingUser : 0}
        />

        {/* Total Diamonds */}
        <DashboardBox
          boxColor={`#0ea5e9`}
          url={`/admin/diamond-request`}
          icon={`fa-solid fa-gem`}
          title={`Total Diamonds`}
          value={dashboard?.totalDiamond ? dashboard?.totalDiamond : 0}
        />

        {/* Total Coins */}
        <DashboardBox
          boxColor={`#f59e0b`}
          url={`/admin/user`}
          icon={`fa-solid fa-coins`}
          title={`Total Coins`}
          value={dashboard?.totalCoin ? dashboard?.totalCoin : 0}
        />

        {/* Pending Diamond Requests */}
        <DashboardBox
          boxColor={`#8b5cf6`}
          url={`/admin/diamond-request`}
          icon={`fa-solid fa-hand-holding-dollar`}
          title={`Diamond Requests`}
          value={dashboard?.pendingDiamondRequests ? dashboard?.pendingDiamondRequests : 0}
        />

        {/* Live Streams */}
        <DashboardBox
          boxColor={`#0088EB`}
          url={`/admin/liveMonitoring`}
          icon={`fa-solid fa-tower-broadcast`}
          title={`Live Streams`}
          value={dashboard?.liveUser ? dashboard?.liveUser : 0}
        />

        {/* PK Battles */}
        <DashboardBox
          boxColor={`#e11d48`}
          url={`/admin/pkBattles`}
          icon={`fa-solid fa-trophy`}
          title={`PK Battles`}
          value={dashboard?.totalPkBattles ? dashboard?.totalPkBattles : 0}
        />

        {/* Room Tasks */}
        <DashboardBox
          boxColor={`#059669`}
          url={`/admin/room-tasks`}
          icon={`fa-solid fa-list-check`}
          title={`Room Tasks`}
          value={dashboard?.totalRoomTasks ? dashboard?.totalRoomTasks : 0}
        />

        {/* VIP Badges */}
        <DashboardBox
          boxColor={`#6366f1`}
          url={`/admin/vip-badges`}
          icon={`bi bi-shield-fill-check`}
          title={`VIP Badges`}
          value={dashboard?.totalVipBadges ? dashboard?.totalVipBadges : 0}
        />

        {/* Total Gifts */}
        <DashboardBox
          boxColor={`#A600E0`}
          url={`/admin/gift`}
          icon={`fa-solid fa-gift`}
          title={`Total Gifts`}
          value={dashboard?.totalGift ? dashboard?.totalGift : 0}
        />

        {/* Pending Redeem */}
        {admin?.role !== 2 && (
          <DashboardBox
            boxColor={`#dc2626`}
            url={`/admin/pendingRedeem`}
            icon={`fa-solid fa-clock-rotate-left`}
            title={`Pending Redeem`}
            value={dashboard?.pendingRedeem ? dashboard?.pendingRedeem : 0}
          />
        )}

        {/* Total Revenue */}
        <DashboardBox
          boxColor={`#2074ff`}
          url={`/admin/purchaseHistory`}
          icon={`fa-solid fa-dollar-sign`}
          title={`Total Revenue ($)`}
          value={dashboard?.totalEarn ? dashboard?.totalEarn : 0}
        />

        {/* Wallet Balance */}
        <DashboardBox
          boxColor={`#FF5722`}
          url={`/admin/profile`}
          icon={`fa-solid fa-wallet`}
          title={`Wallet Balance ($)`}
          value={admin?.wallet || 0}
        />

        {admin?.role === 2 && (
          <div className="col-xl-3 col-lg-6 col-md-6 col-sm-12 col-12 layout-spacing" onClick={() => setIsInviteOpen(true)} style={{ cursor: "pointer" }}>
            <div className="widget widget-one_hybrid widget-referral" style={{ backgroundColor: "#87CEEB", borderRadius: "10px", padding: "20px", color: "#fff", height: "100%" }}>
              <div className="widget-heading d-flex justify-content-between align-items-center">
                <div className="w-icon">
                  <i className="bi bi-person-plus-fill fs-1"></i>
                </div>
                <div>
                  <p className="w-value mb-0 fw-bold fs-4">Invite Guest</p>
                  <h5 className="text-white opacity-75 small">Join users to platform</h5>
                </div>
              </div>
            </div>
          </div>
        )}
      </div>

      {admin?.role !== 2 && (
        <>
          <div className="row mt-5 mb-3 justify-content-between">
            <div className="col-4 d-flex ">
              <div className="d-flex justify-content-start align-items-center">
                <DateRangePicker
                  initialSettings={{
                    autoUpdateInput: false,
                    locale: {
                      cancelLabel: "Clear",
                    },
                    maxDate: new Date(),
                    buttonClasses: ["btn btn-dark"],
                  }}
                  onApply={handleApply}
                  onCancel={handleCancel}
                  readonly={true}
                >
                  <input
                    type="text"
                    class="daterange form-control text-center mr-4 "
                    value="Select Date"
                    readOnly
                    style={{
                      width: 120,
                      cursor: "pointer",
                    }}
                  />
                </DateRangePicker>
                {startDate === "" || endDate === "" ? (
                  <div className=" mt-2 fw-bold"></div>
                ) : (
                  <div
                    className="dateShow fw-bold me-3"
                    style={{ fontSize: "15px" }}
                  >
                    <span className="mr-2">{startDate}</span>
                    <span className="mr-2"> To </span>
                    <span>{endDate}</span>
                  </div>
                )}
              </div>
            </div>
            <div
              className="col-4  d-none d-md-block
             text-center"
            >
              <h3 className="fw-bold">User Chart</h3>
            </div>
            <div
              className="col-4  d-flex justify-content-end"
              style={{ cursor: "pointer" }}
            >
              <button
                className="dropdown-toggle dash-drop text-capitalize"
                data-bs-toggle="dropdown"
              >
                <span className="me-2">{date ? date : "today"}</span>
                <span>
                  <i class="fa-solid fa-chevron-down"></i>
                </span>
              </button>
              <ul
                class="dropdown-menu dashDrop my-1 dropdown-chart"
                role="menu"
                style={{ cursor: "pointer" }}
              >
                <li
                  className=""
                  onClick={() => {
                    setDate("week");
                  }}
                >
                  Week
                </li>

                <li
                  className=""
                  onClick={() => {
                    setDate("month");
                  }}
                >
                  Month
                </li>
                <li
                  className=""
                  onClick={() => {
                    setDate("year");
                  }}
                >
                  Year
                </li>
              </ul>
            </div>
          </div>
          <Chart
            options={state.options}
            series={state.series}
            type="area"
            height={350}
          />
        </>
      )}
    </>
  );
};

export default connect(null, { getDashboard, getChartAnalcite })(Dashboard);
