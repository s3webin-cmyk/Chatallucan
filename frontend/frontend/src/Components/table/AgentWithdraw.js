import TablePagination from '@mui/material/TablePagination';
import dayjs from "dayjs";
import React, { useEffect, useState } from "react";
import { connect, useDispatch, useSelector } from "react-redux";
import { Link } from "react-router-dom";
import TablePaginationActions from "../../util/Pagination";
import { getAdminRedeem } from "../../store/Redeem/RedeemAction";
import AgentWithdrawDialog from "../Dialog/AgentWithdrawDialog";
import { OPEN_DIALOGUE } from "../../store/dialog/dialog.type";

const AgentWithdraw = (props) => {
  const { redeem } = useSelector((state) => state.redeem);
  const { admin } = useSelector((state) => state.admin);
  const [data, setData] = useState([]);
  const [page, setPage] = useState(0);
  const dispatch = useDispatch();
  const [rowsPerPage, setRowsPerPage] = useState(10);

  useEffect(() => {
    dispatch(getAdminRedeem());
  }, [dispatch]);

  useEffect(() => {
    setData(redeem);
  }, [redeem]);

  const handleChangePage = (event, newPage) => {
    setPage(newPage);
  };

  const handleChangeRowsPerPage = (event) => {
    setRowsPerPage(parseInt(event.target.value, 10));
    setPage(0);
  };

  const handleOpenDialog = () => {
    dispatch({ type: OPEN_DIALOGUE, payload: { data: {} } });
  };

  return (
    <>
      <div className="row py-2">
        <div class="col-xl-6 col-md-6 col-sm-12 col-12">
          <h4 className="table_title">My Withdrawal Requests</h4>
        </div>
        <div class="col-xl-6 col-md-6 col-sm-12 col-12 ">
          <div class="breadcrumb-four float-right">
            <ul class="breadcrumb">
              <li>
                <Link to="/admin/dashboard">
                   <i className="fa-solid fa-house"></i>
                </Link>
              </li>
              <li class="active">
                <a href={() => false}> Withdrawals</a>
              </li>
            </ul>
          </div>
        </div>
      </div>

      <div className="row mt-4">
        <div className="col-12">
            <div className="card shadow-sm p-3 mb-4" style={{ borderRadius: "15px", border: "none", backgroundColor: "#f8f9fa" }}>
                <div className="d-flex align-items-center justify-content-between">
                    <div>
                        <h5 className="mb-0 text-dark">Total Wallet Balance</h5>
                        <h2 className="text-primary mt-2 mb-0">${admin?.wallet || 0}</h2>
                    </div>
                    <button className="btn btn-primary" onClick={handleOpenDialog}>
                        <i className="fa-solid fa-plus me-1"></i> New Request
                    </button>
                </div>
            </div>
        </div>
      </div>

      <div class="row layout-top-spacing">
        <div id="tableDropdown" class="col-lg-12 col-12 layout-spacing">
          <div class="statbox widget  ">
            <div class="widget-content widget-content-area">
              <div class="table-responsive table-height">
                <table class="table text-center  mb-4 table-striped">
                  <thead>
                    <tr className="text-center">
                      <th className="fw-bold">ID</th>
                      <th>Payment Gateway</th>
                      <th>Description</th>
                      <th>Amount ($)</th>
                      <th>Status</th>
                      <th>Date</th>
                    </tr>
                  </thead>
                  <tbody>
                    {data.length > 0 ? (
                      (rowsPerPage > 0
                        ? data.slice(
                            page * rowsPerPage,
                            page * rowsPerPage + rowsPerPage
                          )
                        : data
                      ).map((item, i) => {
                        return (
                          <tr className="text-center" key={item._id}>
                            <td> {i + 1}</td>
                            <td>{item?.paymentGateway}</td>
                            <td style={{ textAlign: "start" }}>
                              {item?.details?.split(",").map((d, index) => <li key={index}>{d}</li>)}
                            </td>
                            <td>{item?.diamond}</td>
                            <td>
                              {item.status === 0 ? (
                                <span className="badge badge-warning">Pending</span>
                              ) : item.status === 1 ? (
                                <span className="badge badge-success">Approved</span>
                              ) : (
                                <span className="badge badge-danger">Declined</span>
                              )}
                            </td>
                            <td>
                              {dayjs(item?.createdAt).format("DD MMM, YYYY")}
                            </td>
                          </tr>
                        );
                      })
                    ) : (
                      <tr>
                        <td colSpan="6" className="text-center">
                          No Data Found !
                        </td>
                      </tr>
                    )}
                  </tbody>
                  <tfoot>
                      <tr>
                        <td colSpan="6" className="p-0">
                            <TablePagination
                                rowsPerPageOptions={[5, 10, 25]}
                                component="div"
                                count={data?.length}
                                page={page}
                                onPageChange={handleChangePage}
                                rowsPerPage={rowsPerPage}
                                onRowsPerPageChange={handleChangeRowsPerPage}
                                ActionsComponent={TablePaginationActions}
                            />
                        </td>
                      </tr>
                  </tfoot>
                </table>
              </div>
            </div>
          </div>
        </div>
      </div>
      <AgentWithdrawDialog />
    </>
  );
};

export default connect(null, { getAdminRedeem })(AgentWithdraw);
