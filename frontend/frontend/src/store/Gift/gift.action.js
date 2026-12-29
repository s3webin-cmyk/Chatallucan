import axios from "axios";

import { setToast } from "../../util/toast";
import * as ActionType from "./gift.type";
import { apiInstanceFetch } from "../../util/api";

// get gifts (supports category, active/inactive status, search & animation filters)
export const getGift = (category = "all", opts = {}) => (dispatch) => {
  const { status = "all", search = "", hasAnimation = "" } = opts || {};
  const params = new URLSearchParams();
  if (status && status !== "all") {
    params.set("status", status);
  } else {
    params.set("status", "all");
    params.set("includeInactive", "true");
  }
  if (category && category !== "all") params.set("category", category);
  if (search && String(search).trim()) params.set("search", String(search).trim());
  if (hasAnimation !== "" && hasAnimation !== undefined && hasAnimation !== null) {
    params.set("hasAnimation", String(hasAnimation));
  }

  return apiInstanceFetch
    .get(`gift?${params.toString()}`)
    .then((res) => {
      dispatch({
        type: ActionType.GET_GIFT,
        payload: res.gift || [],
      });
      return res;
    })
    .catch((error) => setToast("error", error.message));
};

// seed / sync default app gifts into database
export const seedGifts = () => (dispatch) => {
  return axios
    .post("gift/seed")
    .then((res) => {
      if (res.data && res.data.status) {
        setToast("success", `App gifts synced (${res.data.inserted || 0} added)`);
        dispatch({
          type: ActionType.GET_GIFT,
          payload: res.data.gift || [],
        });
      } else {
        setToast("error", (res.data && res.data.message) || "Sync failed");
      }
      return res.data;
    })
    .catch((error) => setToast("error", error.message));
};

// create gift
export const createGift = (formData) => (dispatch) => {
  return axios
    .post("gift", formData)
    .then((res) => {
      if (res.data && res.data.status) {
        setToast("success", "Gift created successfully");
        const created = Array.isArray(res.data.gift) ? res.data.gift[0] : res.data.gift;
        if (created) {
          dispatch({ type: ActionType.CREATE_NEW_GIFT, payload: created });
        }
      } else {
        setToast("error", (res.data && res.data.message) || "Create failed");
      }
      return res.data;
    })
    .catch((error) => setToast("error", error.message));
};

// update gift
export const updateGift = (id, formData) => (dispatch) => {
  return axios
    .patch(`gift?giftId=${id}`, formData)
    .then((res) => {
      if (res.data && res.data.status) {
        setToast("success", "Gift updated successfully");
        dispatch({
          type: ActionType.EDIT_GIFT,
          payload: { data: res.data.gift, id },
        });
      } else {
        setToast("error", (res.data && res.data.message) || "Update failed");
      }
      return res.data;
    })
    .catch((error) => setToast("error", error.message));
};

// delete gift
export const deleteGift = (id) => (dispatch) => {
  return axios
    .delete(`gift?giftId=${id}`)
    .then((res) => {
      if (res.data && res.data.status) {
        setToast("success", "Gift deleted successfully");
        dispatch({
          type: ActionType.DELETE_GIFT,
          payload: id,
        });
      } else {
        setToast("error", (res.data && res.data.message) || "Delete failed");
      }
      return res.data;
    })
    .catch((error) => setToast("error", error.message));
};
