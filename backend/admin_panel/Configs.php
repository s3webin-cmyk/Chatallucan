<?php
ob_start();
error_reporting(E_ALL & ~E_NOTICE & ~E_DEPRECATED & ~E_STRICT);
ini_set('display_errors', 0);

require_once __DIR__ . '/vendor/autoload.php';

if (session_status() === PHP_SESSION_NONE) {
    session_name('CHALLENGE_ADMIN_SESSION');
    ini_set('session.save_path', '/home/alivedream/tmp/sessions');
    ini_set('session.cookie_path', '/');
    ini_set('session.cookie_domain', '');
    ini_set('session.gc_maxlifetime', 14400); // 4 hours
    session_start();
}

// Check if session path is writable
if (!is_writable(session_save_path())) {
    error_log("Session save path is not writable: " . session_save_path());
}

use Parse\ParseClient;
use Parse\ParseSessionStorage;

// Set to false to use real Back4app Parse Server
$isOfflineMock = false;

if ($isOfflineMock) {
    // Build local mock URL dynamically based on current protocol, host, and script location
    $protocol = (isset($_SERVER['HTTPS']) && $_SERVER['HTTPS'] === 'on' ? "https" : "http");
    $host = isset($_SERVER['HTTP_HOST']) ? $_SERVER['HTTP_HOST'] : 'localhost';
    $websiteUrl = $protocol . "://" . $host;

    $scriptDir = dirname($_SERVER['SCRIPT_NAME']);
    if (strpos($scriptDir, '/dashboard') !== false ||
        strpos($scriptDir, '/users') !== false ||
        strpos($scriptDir, '/accounting') !== false ||
        strpos($scriptDir, '/features') !== false ||
        strpos($scriptDir, '/security') !== false) {
        $baseDir = dirname($scriptDir);
    } else {
        $baseDir = $scriptDir;
    }
    $baseDir = rtrim($baseDir, '/');

    ParseClient::setStorage(new ParseSessionStorage());
    ParseClient::initialize('mock_app_id', 'mock_rest_key', 'mock_master_key');
    ParseClient::setServerURL($websiteUrl . $baseDir . '/mock_parse.php', '/');
} else {
    ParseClient::setStorage(new ParseSessionStorage());
    ParseClient::initialize(
        'livestream-app-id',                   // Application ID
        'livestream-rest-api-key-2024',        // REST API Key (X-Parse-REST-API-Key)
        'livestream-master-key-secret-2024'    // Master Key
    );
    // Use direct internal URL to avoid HTTPS loopback through Nginx
    ParseClient::setServerURL('http://127.0.0.1:1337/parse', '/');
}

$health = ['status' => 200];

// Website root url
$GLOBALS['WEBSITE_PATH'] = $isOfflineMock
    ? ($websiteUrl . $baseDir . '/')
    : 'https://belkash.in/admin_panel/';

// Trace logic
$trace_log = __DIR__ . '/trace.log';
$current_page = $_SERVER['REQUEST_URI'];
$session_id = session_id();
$user_id = \Parse\ParseUser::getCurrentUser() ? \Parse\ParseUser::getCurrentUser()->getObjectId() : 'Guest';
file_put_contents($trace_log, date('Y-m-d H:i:s') . " | Page: $current_page | Session: $session_id | User: $user_id\n", FILE_APPEND);