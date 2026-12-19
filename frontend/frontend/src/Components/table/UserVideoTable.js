import dayjs from "dayjs";
import React, { useEffect, useState } from "react";
import { useDispatch, useSelector } from "react-redux";
import { Link } from "react-router-dom";
import { getUser } from "../../store/user/user.action";
import { OPEN_DIALOGUE } from "../../store/dialog/dialog.type";
import UserAllVideosDialog from "../Dialog/UserAllVideosDialog";
import ServerPagination from "../../Pages/ServerPagination";
import male from "../../assets/img/male.png";
import $ from "jquery";

const UserVideoTable = () => {
  const { user, total } = useSelector((state) => state.user);
  const dispatch = useDispatch();

  const [search, setSearch] = useState("");
  const [data, setData] = useState([]);
  const [page, setPage] = useState(1);
  const [size, setSize] = useState(10);

  useEffect(() => {
    dispatch(getUser(page, size));
  }, [dispatch, page, size]);

  useEffect(() => {
    setData(user);
  }, [user]);

  const handlePageChange = (pageNumber) => {
    setPage(pageNumber);
  };

  const handleRowsPerPage = (value) => {
    setPage(1);
    setSize(value);
  };

  const handleSearch = (e) => {
    const value = e.target.value?.toUpperCase();
    if (value) {
      const filtered = user.filter((item) => {
        return (
          item?.name?.toUpperCase()?.indexOf(value) > -1 ||
          item?.email?.toUpperCase()?.indexOf(value) > -1
        );
      });
      setData(filtered);
    } else {
      setData(user);
    }
  };

  const handleViewVideos = (user) => {
    dispatch({ type: OPEN_DIALOGUE, payload: { data: user, type: "userVideos" } });
  };

  $(document).ready(function () {
    $("img").bind("error", function () {
      $(this).attr("src", male);
    });
  });

  return (
    <>
      <div className="row py-2 align-items-center">
        <div className="col-xl-6 col-md-6 col-sm-12 col-12">
          <h4 className="table_title">User Posts & Videos</h4>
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
                <a href={() => false}> User Posts </a>
              </li>
            </ul>
          </div>
        </div>
      </div>

      <div className="row layout-top-spacing">
        <div id="tableDropdown" className="col-lg-12 col-12">
          <div className="widget-content widget-content-area">
            <div className="row">
              <div className="col-xl-9 col-md-9 col-sm-12 col-12"></div>
              <div className="col-xl-3 col-md-3 float-right col-sm-12 col-12 filtered-list-search">
                <form className="form-inline my-2 my-lg-0 justify-content-center">
                  <div className="w-100">
                    <input
                      type="text"
                      className="w-100 form-control product-search br-30"
                      id="input-search"
                      placeholder="Search User"
                      onChange={(e) => handleSearch(e)}
                    />
                    <button className="btn btn-primary" type="submit" onClick={(e) => e.preventDefault()}>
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
                        className="feather feather-search"
                      >
                        <circle cx="11" cy="11" r="8"></circle>
                        <line x1="21" y1="21" x2="16.65" y2="16.65"></line>
                      </svg>
                    </button>
                  </div>
                </form>
              </div>
            </div>
            <div className="table-responsive" style={{ maxHeight: "675px" }}>
              <table className="table table-striped">
                <thead className="sticky-top" style={{ top: "-1px" }}>
                  <tr className="text-center">
                    <th className="fw-bold">ID</th>
                    <th className="fw-bold">Image</th>
                    <th className="fw-bold">Name</th>
                    <th className="fw-bold">Type</th>
                    <th className="fw-bold">Country</th>
                    <th className="fw-bold">Joined</th>
                    <th className="fw-bold">Action</th>
                  </tr>
                </thead>

                <tbody className="text-capitalize">
                  {data?.length > 0 ? (
                    data.map((item, i) => {
                      return (
                        <tr className="text-center" key={item._id}>
                          <td>{(page - 1) * size + parseInt(i) + 1}</td>
                          <td>
                            <img
                              src={item?.profileImage}
                              draggable="false"
                              className="mx-auto table_image"
                              alt=""
                            />
                          </td>
                          <td>{item?.name}</td>
                          <td>
                            {item?.isFake ? (
                              <span className="badge badge-warning py-1 px-2">Fake User</span>
                            ) : (
                              <span className="badge badge-success py-1 px-2">Real User</span>
                            )}
                          </td>
                          <td>{item?.country || "-"}</td>
                          <td>{item?.date ? item.date.split(",")[0] : "-"}</td>
                          <td>
                            <button
                              className="btn btn-primary btn-sm"
                              onClick={() => handleViewVideos(item)}
                            >
                              <i className="bi bi-grid-3x3-gap me-1"></i> View Posts
                            </button>
                          </td>
                        </tr>
                      );
                    })
                  ) : (
                    <tr>
                      <td colSpan="7" className="text-center">
                        No Data Found !
                      </td>
                    </tr>
                  )}
                </tbody>
              </table>
              <div
                className="p-0"
                style={{
                  position: "sticky",
                  bottom: "0",
                  backgroundColor: "#fff",
                }}
              >
                <ServerPagination
                  activePage={page}
                  rowsPerPage={size}
                  userTotal={total}
                  handleRowsPerPage={handleRowsPerPage}
                  handlePageChange={handlePageChange}
                />
              </div>
            </div>
          </div>
        </div>
      </div>
      <UserAllVideosDialog />
    </>
  );
};

export default UserVideoTable;
