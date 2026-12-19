<?php
include_once '../Configs.php';
// die("Panel page reached. Session: " . session_id() . " User: " . (\Parse\ParseUser::getCurrentUser() ? \Parse\ParseUser::getCurrentUser()->getObjectId() : 'Guest'));

use Parse\ParseObject;
use Parse\ParseQuery;
use Parse\ParseACL;
use Parse\ParsePush;
use Parse\ParseUser;
use Parse\ParseInstallation;
use Parse\ParseException;
use Parse\ParseAnalytics;
use Parse\ParseFile;
use Parse\ParseCloud;
use Parse\ParseClient;
use Parse\ParseSessionStorage;
use Parse\ParseGeoPoint;
// Configs.php already handles session and Parse initialization

$currUser = ParseUser::getCurrentUser();
if (!$currUser) {
    header("Location: ../index.php");
    exit;
} else {
    $role = strtolower((string)$currUser->get('role'));
    if ($role !== 'admin' && $role !== '') {
        header("Location: ../auth/logout.php");
        exit;
    }
}

?>

<head>
    <meta charset="utf-8">
    <meta http-equiv="X-UA-Compatible" content="IE=edge">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="description" content="">
    <meta name="author" content="">
    <link rel="icon" type="image/png" sizes="16x16" href="../assets/dashboard/images/favicon.png">
    <title>Challenge - Dashboard</title>
    <!-- Bootstrap Core CSS (CDN) -->
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@4.6.2/dist/css/bootstrap.min.css" rel="stylesheet">
    <!-- Font Awesome (CDN) -->
    <link href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/4.7.0/css/font-awesome.min.css" rel="stylesheet">
    <!-- Owl Carousel (CDN) -->
    <link href="https://cdnjs.cloudflare.com/ajax/libs/OwlCarousel2/2.3.4/assets/owl.carousel.min.css" rel="stylesheet">
    <link href="https://cdnjs.cloudflare.com/ajax/libs/OwlCarousel2/2.3.4/assets/owl.theme.default.min.css" rel="stylesheet">
    <!-- Local custom CSS (these files exist) -->
    <link href="../assets/dashboard/css/helper.css" rel="stylesheet">
    <link href="../assets/dashboard/css/style.css" rel="stylesheet">
    <link href="../assets/dashboard/css/aliki.css" rel="stylesheet">
    <link href="../assets/dashboard/css/modern-theme.css?v=2" rel="stylesheet">
    <link href="../assets/dashboard/css/animate.css" rel="stylesheet">
</head>

<body class="fix-header fix-sidebar">
    <!-- Preloader - style you can find in spinners.css -->
    <div class="preloader">
        <svg class="circular" viewBox="25 25 50 50">
			<circle class="path" cx="50" cy="50" r="20" fill="none" stroke-width="2" stroke-miterlimit="10" ></circle> </svg>
    </div>
    <script>
        // Bulletproof failsafe: Hide the preloader if it doesn't fade out within 1.5s
        setTimeout(function() {
            var loader = document.querySelector('.preloader');
            if (loader && loader.style.display !== 'none') {
                loader.style.transition = 'opacity 0.5s ease';
                loader.style.opacity = '0';
                setTimeout(function() {
                    loader.style.display = 'none';
                }, 500);
            }
        }, 1500);
    </script>
    <!-- Main wrapper  -->
    <div id="main-wrapper">

        <?php

        // Get current User
        $currUser = ParseUser::getCurrentUser();
        $cuObjectID = $currUser->getObjectId();

        include '../admin/header_admin.php';
        include '../admin/left_sidebar_admin.php'; 
        include '../admin/control_panel_admin.php';

        ?>

        <!-- footer -->
        <?php include 'footer.php' ?>
        <!-- End footer -->
    </div>
    <!-- End Wrapper -->
    
</body>