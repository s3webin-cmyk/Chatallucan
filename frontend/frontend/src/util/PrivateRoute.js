import React from "react";

//redux
import { useSelector } from "react-redux";
import { Redirect, Route } from "react-router-dom";

const PrivateRoute = ({ path, component: Component, ...rest }) => {
  const reduxAuth = useSelector((state) => state.admin.isAuth);
  const storedToken = localStorage.getItem("token");
  const isAuth = reduxAuth || Boolean(storedToken && storedToken !== "null" && storedToken !== "undefined");

  return isAuth ? (
    <Route path={path} component={Component} {...rest} />
  ) : (
    <Redirect to="/loginAdmin" />
  );
};

export default PrivateRoute;