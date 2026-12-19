import axios from "axios";
import * as ActionType from "./verification.type";
import { setToast } from "../../util/toast";

export const getVerificationRequests = () => (dispatch) => {
    axios
        .get("/verification")
        .then((res) => {
            if (res.data.status) {
                dispatch({
                    type: ActionType.GET_VERIFICATION_REQUESTS,
                    payload: res.data.requests,
                });
            }
        })
        .catch((err) => {
            console.log(err);
        });
};

export const updateVerificationStatus = (requestId, status) => (dispatch) => {
    axios
        .patch(`/verification?requestId=${requestId}`, { status })
        .then((res) => {
            if (res.data.status) {
                dispatch({
                    type: ActionType.UPDATE_VERIFICATION_STATUS,
                    payload: res.data.request,
                });
                setToast("success", res.data.message);
            } else {
                setToast("error", res.data.message);
            }
        })
        .catch((err) => {
            console.log(err);
            setToast("error", "Internal Server Error");
        });
};

export const deleteVerificationRequest = (requestId) => (dispatch) => {
    axios
        .delete(`/verification?requestId=${requestId}`)
        .then((res) => {
            if (res.data.status) {
                dispatch({
                    type: ActionType.DELETE_VERIFICATION_REQUEST,
                    payload: requestId,
                });
                setToast("success", res.data.message);
            } else {
                setToast("error", res.data.message);
            }
        })
        .catch((err) => {
            console.log(err);
            setToast("error", "Internal Server Error");
        });
};
