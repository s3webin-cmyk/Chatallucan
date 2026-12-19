import axios from "axios";
import { baseURL, secretKey } from "../../util/config";

import { setToast } from "../../util/toast";
import * as ActionType from "./user.type";
import { apiInstanceFetch } from "../../util/api";

export const getUser = (start, limit, isApproved, verificationTier) => (dispatch) => {
  apiInstanceFetch
    .get(
      `user/userGet?start=${start}&limit=${limit}${
        isApproved !== undefined ? `&isApproved=${isApproved}` : ""
      }${verificationTier && verificationTier !== "all" ? `&verificationTier=${verificationTier}` : ""}`
    )
    .then((res) => {
      dispatch({
        type: ActionType.GET_USER,
        payload: res,
      });
    })
    .catch((err) => {
      console.log(err);
    });
};

// get profile

export const getUserProfile = (id) => (dispatch) => {
  apiInstanceFetch
    .get(`user/userGetProfile?userId=${id}`)
    .then((res) => {
      dispatch({
        type: ActionType.GET_USER_PROFILE,
        payload: res.user,
      });
    })
    .catch((error) => {
      console.log(error);
      setToast("error", error.message);
    });
};

export const blockUser = (user) => (dispatch) => {
  axios
    .put(`user/isBlock?userId=${user._id}`)
    .then((res) => {
      dispatch({
        type: ActionType.GET_USER_BLOCK,
        payload: { data: res.data.user, id: user._id },
      });
      setToast(
        "success",
        `${user.name} Is ${
          user.isBlock !== true ? "Blocked" : "Unblocked"
        } Successfully!`
      );
    })
    .catch((error) => {
      console.log(error);
      setToast("error", error.message);
    });
};
// get history

export const getUserHistory =
  (userId, startDate, endDate, page, size, type) => (dispatch) => {
    apiInstanceFetch
      .get(
        `history/historyForUser?userId=${userId}&type=${type}&start=${page}&limit=${size}&startDate=${startDate}&endDate=${endDate}`
      )
      .then((res) => {
        dispatch({
          type: ActionType.GET_USER_HISTORY,
          payload: res,
        });
      })
      .catch((err) => console.log(err));
  };

// user coin update
export const updateHostCoin = (val, ids) => (dispatch) => {
  axios
    .post(`user/addLessCoin`, { userId: ids, coin: val })
    .then((res) => {
      if (res.data.status) {
        dispatch({
          type: ActionType.UPDATE_USER_COIN,
          payload: { host: res.data.user },
        });
        setToast("success", "User Coins Updated Successfully");
      } else {
        setToast("error", res.data.message);
      }
    })
    .catch((error) => setToast("error", error));
};

// user diamond update
export const updateHostDiamond = (val, ids) => (dispatch) => {
  axios
    .post(`user/addLessCoin`, { userId: ids, diamond: val })
    .then((res) => {
      if (res.data.status) {
        dispatch({
          type: ActionType.UPDATE_USER_COIN,
          payload: { host: res.data.user },
        });
        setToast("success", "User Diamonds Updated Successfully");
      } else {
        setToast("error", res.data.message);
      }
    })
    .catch((error) => setToast("error", error));
};

// get user Followers

export const getUserFollowers = (id, type) => (dispatch) => {
  const request = {
    method: "GET",
    headers: { "Content-Type": "application/json", key: secretKey },
  };
  fetch(`${baseURL}follow/showList?userId=${id}&type=${type}`, request)
    .then((response) => response.json())
    .then((res) => {
      dispatch({
        type: ActionType.GET_USER_FOLLOWERS_LIST,
        payload: res.userFollow,
      });
    })
    .catch((error) => {
      console.log(error);
      setToast("error", error.message);
    });
};

// get post Details

export const getUserPostDetails = (id, type) => (dispatch) => {
  const request = {
    method: "GET",
    headers: { "Content-Type": "application/json", key: secretKey },
  };
  fetch(`${baseURL}user/postDetails?postId=${id}&type=${type}`, request)
    .then((response) => response.json())
    .then((res) => {
      dispatch({
        type: ActionType.GET_USER_POST_DETAILS,
        payload: res.posts,
      });
    })
    .catch((err) => console.log(err));
};

export const liveUser = (user) => (dispatch) => {
  axios
    .put(`userFake/isLive?userId=${user._id}`)
    .then((res) => {
      dispatch({
        type: ActionType.LIVE_SWITCH,
        payload: res.data.user,
      });
      setToast(
        "success",
        `${user.name} Is ${
          user.isLive !== true ? "IsLive Enable " : "IsLive Disable "
        } Successfully!`
      );
    })
    .catch((error) => {
      console.log(error);
      setToast("error", error.message);
    });
};

export const addUser = (formData) => (dispatch) => {
  axios
    .post(`user/add`, formData)
    .then((res) => {
      if (res.data.status) {
        dispatch({ type: ActionType.ADD_USER, payload: res.data.user });
        setToast("success", "User Added Successfully");
      } else {
        setToast("error", res.data.message);
      }
    })
    .catch((err) => console.log(err));
};

export const editUser = (formData, userId) => (dispatch) => {
  axios
    .patch(`user/update?userId=${userId}`, formData)
    .then((res) => {
      if (res.data.status) {
        dispatch({ type: ActionType.EDIT_USER, payload: { data: res.data.user, id: userId } });
        setToast("success", "User Updated Successfully");
      } else {
        setToast("error", res.data.message);
      }
    })
    .catch((err) => {
      console.log(err);
      setToast("error", err.response?.data?.message || err.message || "An error occurred during upload.");
    });
};

export const deleteUser = (userId) => (dispatch) => {
  apiInstanceFetch
    .delete(`user/delete?userId=${userId}`)
    .then((res) => {
      if (res.status) {
        dispatch({ type: ActionType.DELETE_USER, payload: userId });
        setToast("success", "User Deleted Successfully");
      } else {
        setToast("error", res.message);
      }
    })
    .catch((err) => console.log(err));
};

export const toggleUserApproval = (userId) => (dispatch) => {
  axios
    .put(`user/approve?userId=${userId}`)
    .then((res) => {
      if (res.data.status) {
        dispatch({ type: ActionType.APPROVE_USER, payload: { data: res.data.user, id: userId } });
        setToast("success", res.data.message);
      } else {
        setToast("error", res.data.message);
      }
    })
    .catch((error) => {
      console.log(error);
      setToast("error", error.message);
    });
};
export const deleteUserVideo = (userId) => (dispatch) => {
  axios
    .delete(`user/deleteUserVideo?userId=${userId}`)
    .then((res) => {
      if (res.data.status) {
        dispatch({ type: ActionType.EDIT_USER, payload: { data: res.data.user, id: userId } });
        setToast("success", "User Video Deleted Successfully");
      } else {
        setToast("error", res.data.message);
      }
    })
    .catch((error) => {
      console.log(error);
      setToast("error", error.message);
    });
};
export const resetUserLevel = (userId) => (dispatch) => {
  axios
    .post(`user/resetLevel?userId=${userId}`)
    .then((res) => {
      if (res.data.status) {
        dispatch({ type: ActionType.EDIT_USER, payload: { data: res.data.user, id: userId } });
        setToast("success", "User Level and Spending Reset Successfully");
      } else {
        setToast("error", res.data.message);
      }
    })
    .catch((error) => {
      console.log(error);
      setToast("error", error.message);
    });
};
