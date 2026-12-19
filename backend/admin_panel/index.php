<?php
include_once 'Configs.php';
// die("Index page reached. Session: " . session_id() . " User: " . (\Parse\ParseUser::getCurrentUser() ? \Parse\ParseUser::getCurrentUser()->getObjectId() : 'Guest'));


use Parse\ParseUser;

// Open login.php in case current user is logged out
$currUser = ParseUser::getCurrentUser();
if ($currUser) {
    $role = strtolower((string)$currUser->get('role'));
    if ($role === 'admin' || $role === '') {
        header('Location: dashboard/panel.php');
        exit;
    } else {
        header('Location: auth/logout.php');
        exit;
    }
} else {
    header('Location: auth/login.php');
    exit;
}

