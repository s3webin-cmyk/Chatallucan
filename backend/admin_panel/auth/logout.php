<?php
require_once '../vendor/autoload.php';
include_once '../Configs.php';

use Parse\ParseUser;

try {
    ParseUser::logOut();
} catch (\Throwable $e) {
    // Ignore and proceed to wipe session locally
}

// Clear PHP session fully to prevent redirect loops
if (session_status() === PHP_SESSION_NONE) {
    session_start();
}
$_SESSION = [];
if (ini_get("session.use_cookies")) {
    $params = session_get_cookie_params();
    setcookie(session_name(), '', time() - 42000,
        $params["path"], $params["domain"],
        $params["secure"], $params["httponly"]
    );
}
session_destroy();

header('Location: ../index.php');
exit;