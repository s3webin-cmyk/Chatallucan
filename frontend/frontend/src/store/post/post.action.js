import axios from "axios";
import * as ActionType from "./post.type";
import { setToast } from "../../util/toast";
import { apiInstanceFetch } from "../../util/api";

export const getPost = (loginUserId, userId) => (dispatch) => {
  axios
    .get(`post?loginUser=${loginUserId}${userId ? `&userId=${userId}` : ""}`)
    .then((res) => {
      if (res.data.status) {
        dispatch({
          type: ActionType.GET_POST,
          payload: res.data.userPost,
        });
      } else {
        setToast("error", res.data.message);
      }
    })
    .catch((error) => console.log("error", error));
};

export const getAdminUserPosts = (userId) => (dispatch) => {
  apiInstanceFetch
    .get(`post/admin/userPosts?userId=${userId}`)
    .then((res) => {
      if (res.status) {
        dispatch({
          type: ActionType.GET_POST,
          payload: res.posts,
        });
      } else {
        setToast("error", res.message || "Failed to load posts");
      }
    })
    .catch((error) => {
      console.log("error", error);
      setToast("error", "Failed to load videos");
    });
};

export const deletePost = (productId) => (dispatch) => {
  axios
    .delete(`post?postId=${productId}`)
    .then((res) => {
      if (res.data.status) {
        dispatch({ type: ActionType.DELETE_POST, payload: productId });
        setToast("success", "Post Delete Successfully");
      } else {
        setToast("error", res.data.message);
      }
    })
    .catch((error) => console.log("error", error));
};
export const addPost = (formData) => (dispatch) => {
  axios
    .post(`post`, formData)
    .then((res) => {
      if (res.data.status) {
        setToast("success", "Post Uploaded Successfully");
      } else {
        setToast("error", res.data.message);
      }
    })
    .catch((error) => console.log("error", error));
};
export const updatePost = (postId, data) => (dispatch) => {
  axios
    .patch(`post?postId=${postId}`, data)
    .then((res) => {
      if (res.data.status) {
        dispatch({ type: ActionType.UPDATE_POST, payload: { id: postId, data: res.data.post } });
        setToast("success", "Post Updated Successfully");
      } else {
        setToast("error", res.data.message);
      }
    })
    .catch((error) => console.log("error", error));
};
