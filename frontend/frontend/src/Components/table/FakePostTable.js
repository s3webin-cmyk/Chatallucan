import React from "react";
import { connect, useDispatch, useSelector } from "react-redux";
import {
  getFakePost,
  deleteFakePost,
} from "../../store/fakePost/fakePost.action";
import { useEffect } from "react";
import { useState } from "react";
import { OPEN_FAKE_POST_DIALOG } from "../../store/fakePost/fakePost.type";
import { warning } from "../../util/Alert";
import { Link } from "react-router-dom";
import { baseURL } from "../../util/config";
import dayjs from "dayjs";
import TablePagination from '@mui/material/TablePagination';
import TablePaginationActions from "../../util/Pagination";
import { OPEN_DIALOGUE } from "../../store/dialog/dialog.type";
import FakePostDialogue from "../Dialog/FakePostDialogue";

const FakePostTable = (props) => {
  const { fakePost } = useSelector((state) => state.fakePost);
  const { fakeUser } = useSelector((state) => state.fakeUser) || { fakeUser: [] };

  const { dialog, type, dialogData } = useSelector(
    (state) => state.dialog
  );
  const dispatch = useDispatch();

  const [data, setData] = useState([]);
  const [page, setPage] = useState(0);
  const [rowsPerPage, setRowsPerPage] = useState(10);
  const [filterUserId, setFilterUserId] = useState("");

  useEffect(() => {
    dispatch(getFakePost());
  }, [dispatch]);

  useEffect(() => {
    if (filterUserId) {
      setData(fakePost.filter(p => p?.userId?._id === filterUserId || p?.userId === filterUserId));
    } else {
      setData(fakePost);
    }
  }, [fakePost, filterUserId]);

  const handleSearch = (e) => {
    const value = e.target.value.toUpperCase();
    const pool = filterUserId ? fakePost.filter(p => p?.userId?._id === filterUserId) : fakePost;
    if (value) {
      const filtered = pool.filter((data) => {
        return data?.userId?.name.toUpperCase().indexOf(value) > -1 ||
          (data?.description || "").toUpperCase().indexOf(value) > -1;
      });
      setData(filtered);
    } else {
      setData(pool);
    }
  };

  // handle Edit plan


  // handle Delete planL
  const handleDelete = async (id) => {

    try {
      const data = await warning("Delete");
      const yes = data?.isConfirmed;
      console.log("yes", yes);
      if (yes) {
        props.deleteFakePost(id);
      }
    } catch (err) {
      console.log(err);
    }



  };

  // handle Create Dialog Open

  const handleOpen = () => {
    dispatch({ type: OPEN_FAKE_POST_DIALOG });
  };

  // // pagination
  const handleChangePage = (event, newPage) => {
    setPage(newPage);
  };

  const handleChangeRowsPerPage = (event) => {
    setRowsPerPage(parseInt(event.target.value, 10));
    setPage(0);
  };

  return (
    <>
      <div className="row py-2 align-items-center">
        <div class="col-xl-6 col-md-6 col-sm-12 col-12">
          <h4 className="table_title">Fake Post</h4>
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
                <a href={() => false}>Fake Post </a>
              </li>
            </ul>
          </div>
        </div>
      </div>
      <div class="row layout-top-spacing">
        <div id="tableDropdown" class="col-lg-12 col-12 layout-spacing">
          <div class="statbox widget">
            <div class="widget-content widget-content-area pt-0">
              <div class="row align-items-center mb-3">
                <div class="col-xl-4 col-md-4 col-sm-12 col-12 ">
                  <button class="btn-hover color-11" onClick={() => {
                    dispatch({
                      type: OPEN_DIALOGUE,
                      payload: { type: "fakePost" },
                    });
                  }}>
                    <i class="fa fa-plus pr-1" aria-hidden="true"></i> Add Post / Video
                  </button>
                </div>
                <div class="col-xl-4 col-md-4 col-sm-12 col-12">
                  <select
                    className="form-control"
                    value={filterUserId}
                    onChange={(e) => setFilterUserId(e.target.value)}
                  >
                    <option value="">🔍 Filter by Fake User</option>
                    {[...new Map((fakePost || []).filter(p => p?.userId?._id).map(p => [p.userId._id, p.userId])).values()].map(u => (
                      <option key={u._id} value={u._id}>{u.name}</option>
                    ))}
                  </select>
                </div>
                <div class="col-xl-4 col-md-4 float-right col-sm-12 col-12 filtered-list-search mb-0 ">
                  <form class="form-inline my-2 my-lg-0 justify-content-center">
                    <div class="w-100">
                      <input
                        type="text"
                        class="w-100 form-control product-search br-30"
                        id="input-search"
                        placeholder="Search Post..."
                        onChange={(e) => handleSearch(e)}
                      />
                    </div>
                  </form>
                </div>
              </div>
              <div class="table-responsive " style={{ maxHeight: "675px" }}>
                <table class="table table-striped ">
                  <thead className="sticky-top" style={{ top: "-1px" }}>
                    <tr className="text-center">
                      <th className="fw-bold">ID</th>
                      <th className="fw-bold">Image</th>
                      <th className="fw-bold">Video</th>
                      <th className="fw-bold">User Name</th>
                      <th className="fw-bold">Description</th>

                      <th className="fw-bold">Created At</th>

                      <th className="fw-bold">Edit</th>
                      <th className="fw-bold">Delete</th>
                    </tr>
                  </thead>

                  <tbody>
                    {data?.length > 0 ? (
                      (rowsPerPage > 0
                        ? data?.slice(
                          page * rowsPerPage,
                          page * rowsPerPage + rowsPerPage
                        )
                        : data
                      ).map((data, i) => {
                        return (
                          <>
                            <tr className="text-center">
                              <td> {i + 1}</td>
                      <td>
                                {data?.postImage ? (
                                  <img
                                    id="image"
                                    src={data?.postImage?.startsWith("http") ? data?.postImage : baseURL + data?.postImage}
                                    draggable="false"
                                    className="mx-auto"
                                    alt=""
                                    style={{ width: "70px", height: "70px", borderRadius: "8px", objectFit: "cover" }}
                                  />
                                ) : (
                                  <span className="text-muted" style={{ fontSize: "12px" }}>No image</span>
                                )}
                              </td>
                              <td>
                                {data?.video ? (
                                  <div style={{ textAlign: "center" }}>
                                    <video
                                      src={data?.video?.startsWith("http") ? data?.video : baseURL + data?.video}
                                      controls
                                      muted
                                      style={{ width: "140px", height: "100px", borderRadius: "8px", objectFit: "cover", border: "2px solid #e74c3c" }}
                                    />
                                    <div style={{ fontSize: "10px", color: "#e74c3c", marginTop: "4px", fontWeight: "bold" }}>📹 Video Post</div>
                                  </div>
                                ) : (
                                  <span className="badge bg-secondary">Image only</span>
                                )}
                              </td>
                              <td className="text-capitalize">
                                {" "}
                                {data?.userId?.name}
                              </td>
                              <td>
                                {data?.description === null
                                  ? "-"
                                  : data?.description}
                              </td>

                              <td>
                                {dayjs(data?.createdAt).format("DD MMM YYYY")}
                              </td>

                              <td>
                                <a
                                  href={() => false}
                                  onClick={() => {
                                    dispatch({
                                      type: OPEN_DIALOGUE,
                                      payload: { data: data, type: "fakePost" },
                                    });
                                  }}
                                >
                                  <i class="fa fa-edit text-dark infoButton"></i>
                                </a>
                              </td>
                              <td>
                                <a
                                  href={() => false}
                                  onClick={() => handleDelete(data._id)}
                                >
                                  <i class="fa-solid fa-trash-can text-dark infoButton"></i>
                                </a>
                              </td>
                            </tr>
                          </>
                        );
                      })
                    ) : (
                      <tr>
                        <td colSpan="13" className="text-center ">
                          No Data Found !
                        </td>
                      </tr>
                    )}
                  </tbody>
                </table>
                <div className="p-0 " style={{
                  position: "sticky",
                  bottom: "0",
                  backgroundColor: "#fff",
                }}>
                  <TablePagination
                    rowsPerPageOptions={[
                      5,
                      10,
                      25,
                      50,
                      100,
                      { label: "All", value: data?.length },
                    ]}
                    component="div"
                    count={data?.length}
                    page={page}
                    onPageChange={handleChangePage}
                    rowsPerPage={rowsPerPage}
                    onRowsPerPageChange={handleChangeRowsPerPage}
                    ActionsComponent={TablePaginationActions}
                  />
                </div>
              </div>
            </div>
          </div>
        </div>

        {dialog && type === "fakePost" && (
          <FakePostDialogue />
        )}
      </div>
    </>
  );
};

export default connect(null, { getFakePost, deleteFakePost })(FakePostTable);
