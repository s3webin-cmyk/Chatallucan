import axios from "axios";
import { setToast } from "../../util/toast";
import * as ActionType from "./CoinPlan.Type";
import { apiInstanceFetch } from "../../util/api";

// Get plan list
export const getStarPlan = () => (dispatch) => {
  apiInstanceFetch
    .get("starPlan")
    .then((res) => {
      
      dispatch({ type: ActionType.GET_COIN_PLAN, payload: res.starPlan });
    })
    .catch((error) => console.log("error", error));
};

// create Coin PLan

export const createNewStarPlan = (data) => (dispatch) => {
  axios
    .post(`starPlan`, data)
    .then((res) => {
     
      if (res.data.status) {
        dispatch({
          type: ActionType.CREATE_COIN_PLAN,
          payload: res.data.starPlan,
        });
        setToast("success", "StarPlan Create successfully");
      } else {
        setToast("error", res.data.message);
      }
    })
    .catch((error) => console.log("error", error.message));
};

// Update Coin PLan
export const updateStarPlan = (data, id) => (dispatch) => {
  axios
    .patch(`starPlan?planId=${id}`, data)
    .then((res) => {
     
      if (res.data.status) {
        dispatch({
          type: ActionType.EDIT_COIN_PLAN,
          payload: { data: res.data.starPlan, id },
        });
        setToast("success", "StarPlan update successfully");
      } else {
        setToast("error", res.data.message);
      }
    })
    .catch((error) => console.log("error", error.message));
};

// Update Coin PLan
export const deleteStarPlan = (id) => (dispatch) => {
  axios
    .delete(`starPlan?planId=${id}`)
    .then((res) => {
     
      if (res.data.status) {
        dispatch({
          type: ActionType.DELETE_COIN_PLAN,
          payload: id,
        });
        setToast("success", "StarPlan Delete successfully");
      } else {
        setToast("error", res.data.message);
      }
    })
    .catch((error) => console.log("error", error.message));
};

// isActive Coin PLan
export const isActiveStarPlan = (id) => (dispatch) => {
  axios
    .put(`starPlan?planId=${id}`)
    .then((res) => {
     
      if (res.data.status) {
        dispatch({
          type: ActionType.ACTIVE_SWITCH,
          payload: { data: res.data.starPlan, id },
        });
        setToast(
          "success",
          `${
            res.data.starPlan.isActive === true
              ? "StarPlan  Active SuccessFully!"
              : "StarPlan Disable SuccessFully!"
          }`
        );
      } else {
        setToast("error", res.data.message);
      }
    })
    .catch((error) => console.log("error", error.message));
};


// Purchase History

export const getPurchaseHistory = (startDate,endDate) => (dispatch) => {
  apiInstanceFetch
    .get(`starPlan/purchaseHistory?startDate=${startDate}&endDate=${endDate}`)
    .then((res) => {
     
      dispatch({ type: ActionType.PURCHASE_HISTORY, payload: res });
    })
    .catch((error) => console.log("error", error));
};