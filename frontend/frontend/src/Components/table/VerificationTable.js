import React, { useState, useEffect } from "react";
import dayjs from "dayjs";
import { connect, useDispatch, useSelector } from "react-redux";
import { Link } from "react-router-dom";
import { getVerificationRequests, updateVerificationStatus, deleteVerificationRequest } from "../../store/Verification/verification.action";
import TablePagination from '@mui/material/TablePagination';
import TablePaginationActions from "../../util/Pagination";
import { warning } from "../../util/Alert";

const VerificationTable = () => {
    const dispatch = useDispatch();
    const { requests } = useSelector((state) => state.verification);

    const [data, setData] = useState([]);
    const [page, setPage] = useState(0);
    const [rowsPerPage, setRowsPerPage] = useState(10);

    useEffect(() => {
        dispatch(getVerificationRequests());
    }, [dispatch]);

    useEffect(() => {
        setData(requests);
    }, [requests]);

    const handleChangePage = (event, newPage) => {
        setPage(newPage);
    };

    const handleChangeRowsPerPage = (event) => {
        setRowsPerPage(parseInt(event.target.value, 10));
        setPage(0);
    };

    const handleStatusUpdate = async (id, status) => {
        const title = status === 1 ? "Accept Verification" : "Decline Verification";
        const data = await warning(title);
        if (data.isConfirmed) {
            dispatch(updateVerificationStatus(id, status));
        }
    };

    const handleDelete = async (id) => {
        const data = await warning("Delete");
        if (data.isConfirmed) {
            dispatch(deleteVerificationRequest(id));
        }
    };

    const handleSearch = (e) => {
        const value = e.target.value.toLowerCase();
        if (value) {
            const filteredData = requests.filter((req) => {
                return (
                    req.name?.toLowerCase().includes(value) ||
                    req.userId?.name?.toLowerCase().includes(value) ||
                    req.userId?.uniqueId?.toLowerCase().includes(value)
                );
            });
            setData(filteredData);
        } else {
            setData(requests);
        }
    };

    return (
        <>
            <div className="row py-2">
                <div className="col-xl-6 col-md-6 col-sm-12 col-12">
                    <h4 className="table_title">Verification Requests</h4>
                </div>
                <div className="col-xl-6 col-md-6 col-sm-12 col-12">
                    <div className="breadcrumb-four float-right">
                        <ul className="breadcrumb">
                            <li>
                                <Link to="/admin/dashboard">
                                    <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" className="feather feather-home">
                                        <path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"></path>
                                        <polyline points="9 22 9 12 15 12 15 22"></polyline>
                                    </svg>
                                </Link>
                            </li>
                            <li className="active">
                                <a href={() => false}>Verification Requests</a>
                            </li>
                        </ul>
                    </div>
                </div>
            </div>

            <div className="row layout-top-spacing">
                <div id="tableDropdown" className="col-lg-12 col-12 layout-spacing">
                    <div className="statbox widget">
                        <div className="widget-content widget-content-area">
                            <div className="row">
                                <div className="col-xl-9 col-md-9 col-sm-12 col-12"></div>
                                <div className="col-xl-3 col-md-3 float-right col-sm-12 col-12 filtered-list-search">
                                    <form className="form-inline my-2 my-lg-0 justify-content-center">
                                        <div className="w-100">
                                            <input
                                                type="text"
                                                className="w-100 form-control product-search br-30"
                                                placeholder="Search Requests..."
                                                onChange={handleSearch}
                                            />
                                        </div>
                                    </form>
                                </div>
                            </div>

                            <div className="table-responsive">
                                <table className="table table-striped text-center">
                                    <thead>
                                        <tr>
                                            <th className="fw-bold">No</th>
                                            <th className="fw-bold">User</th>
                                            <th className="fw-bold">Full Name</th>
                                            <th className="fw-bold">Doc Image</th>
                                            <th className="fw-bold">Selfie</th>
                                            <th className="fw-bold">Status</th>
                                            <th className="fw-bold">Created At</th>
                                            <th className="fw-bold">Action</th>
                                        </tr>
                                    </thead>
                                    <tbody>
                                        {data.length > 0 ? (
                                            data.slice(page * rowsPerPage, page * rowsPerPage + rowsPerPage).map((req, index) => (
                                                <tr key={req._id}>
                                                    <td>{page * rowsPerPage + index + 1}</td>
                                                    <td>
                                                        <div className="d-flex align-items-center justify-content-center">
                                                            <img
                                                                src={req.userId?.profileImage}
                                                                alt="user"
                                                                style={{ width: "40px", height: "40px", borderRadius: "50%", marginRight: "10px" }}
                                                            />
                                                            <span>{req.userId?.name}<br /><small>({req.userId?.uniqueId})</small></span>
                                                        </div>
                                                    </td>
                                                    <td>{req.name}</td>
                                                    <td>
                                                        <a href={req.documentImage} target="_blank" rel="noreferrer">
                                                            <img src={req.documentImage} alt="Doc" style={{ width: "60px", height: "60px", borderRadius: "8px" }} />
                                                        </a>
                                                    </td>
                                                    <td>
                                                        <a href={req.selfieImage} target="_blank" rel="noreferrer">
                                                            <img src={req.selfieImage} alt="Selfie" style={{ width: "60px", height: "60px", borderRadius: "8px" }} />
                                                        </a>
                                                    </td>
                                                    <td>
                                                        {req.status === 0 ? (
                                                            <span className="badge badge-warning">Pending</span>
                                                        ) : req.status === 1 ? (
                                                            <span className="badge badge-success">Accepted</span>
                                                        ) : (
                                                            <span className="badge badge-danger">Declined</span>
                                                        )}
                                                    </td>
                                                    <td>{dayjs(req.createdAt).format("DD MMM YYYY")}</td>
                                                    <td>
                                                        <div className="d-flex justify-content-center">
                                                            {req.status === 0 ? (
                                                                <>
                                                                    <button
                                                                        className="btn btn-success btn-sm me-2 d-flex align-items-center justify-content-center"
                                                                        onClick={() => handleStatusUpdate(req._id, 1)}
                                                                        title="Accept"
                                                                        style={{ height: '32px', padding: '0 10px' }}
                                                                    >
                                                                        <svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="white" strokeWidth="3" strokeLinecap="round" strokeLinejoin="round">
                                                                            <polyline points="20 6 9 17 4 12"></polyline>
                                                                        </svg>
                                                                        <span className="ms-1 text-white fw-bold">Accept</span>
                                                                    </button>
                                                                    <button
                                                                        className="btn btn-danger btn-sm d-flex align-items-center justify-content-center"
                                                                        onClick={() => handleStatusUpdate(req._id, 2)}
                                                                        title="Decline"
                                                                        style={{ height: '32px', padding: '0 10px' }}
                                                                    >
                                                                        <svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="white" strokeWidth="3" strokeLinecap="round" strokeLinejoin="round">
                                                                            <line x1="18" y1="6" x2="6" y2="18"></line>
                                                                            <line x1="6" y1="6" x2="18" y2="18"></line>
                                                                        </svg>
                                                                        <span className="ms-1 text-white fw-bold">Decline</span>
                                                                    </button>
                                                                </>
                                                            ) : (
                                                                <button
                                                                    className="btn btn-danger btn-sm d-flex align-items-center justify-content-center"
                                                                    onClick={() => handleDelete(req._id)}
                                                                    title="Delete"
                                                                    style={{ height: '32px', padding: '0 10px' }}
                                                                >
                                                                    <svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="white" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                                                                        <polyline points="3 6 5 6 21 6"></polyline>
                                                                        <path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"></path>
                                                                        <line x1="10" y1="11" x2="10" y2="17"></line>
                                                                        <line x1="14" y1="11" x2="14" y2="17"></line>
                                                                    </svg>
                                                                    <span className="ms-1 text-white fw-bold">Delete</span>
                                                                </button>
                                                            )}
                                                        </div>
                                                    </td>
                                                </tr>
                                            ))
                                        ) : (
                                            <tr>
                                                <td colSpan="8">No requests found.</td>
                                            </tr>
                                        )}
                                    </tbody>
                                </table>
                            </div>

                            <TablePagination
                                rowsPerPageOptions={[5, 10, 25, 50]}
                                component="div"
                                count={data.length}
                                rowsPerPage={rowsPerPage}
                                page={page}
                                onPageChange={handleChangePage}
                                onRowsPerPageChange={handleChangeRowsPerPage}
                                ActionsComponent={TablePaginationActions}
                            />
                        </div>
                    </div>
                </div>
            </div>
        </>
    );
};

export default connect(null, { getVerificationRequests, updateVerificationStatus, deleteVerificationRequest })(VerificationTable);
