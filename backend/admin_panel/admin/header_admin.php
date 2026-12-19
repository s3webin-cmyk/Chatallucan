<?php
include_once '../Configs.php';

use Parse\ParseException;
use Parse\ParseQuery;
use Parse\ParseUser;

if (session_status() === PHP_SESSION_NONE) {
    session_start();
}

$currUser = ParseUser::getCurrentUser();
$cuObjectID = $currUser ? $currUser->getObjectId() : null;
$name = $currUser ? $currUser->get('role') : '';

// Get avatar

try {
    
    $queryWidrawal = new ParseQuery('Withdrawal');
    $queryWidrawal->equalTo("status", "pending");
    $counter = $queryWidrawal->count(true);
    
    if($counter > 0){
        $msg = $counter > 1 ? 'There are new pedding payouts':'There is a new pedding payout'; 
        $content = '<li nav-item><a class="nav-link p-r-15 p-l-15" href="../dashboard/pending_withdrawals.php" style="color:#fff;margin-top:4px;">
            '.$msg.'</a></li>
            
            <li><a href="../dashboard/pending_withdrawals.php" class="p-r-15 p-l-15" style="text-align:center;"> View all </a></li>
            ';
    }else{
        $content = '<li><a href="#" class="p-t-25 p-b-25 p-r-15 p-l-15" style="text-align:center;"> No notifications for now</a></li>';
    }
    
    if($counter > 0){
        $badge = '<sup><span class="badge " style="font-size:12px;background:#5d0375;color:#fff;">'.$counter.'</span></sup>';
    }else{
        $badge = '';
    }
    
    $photosVal = $currUser ? $currUser->get('role') : null;
    if ($currUser && $photosVal !== null && (is_array($photosVal) || $photosVal instanceof \Countable) && count($photosVal) > 0) {

        $photos = $currUser->get('role');
        $name = $currUser->get('name');

        if ($photos !== null){
            $avatarURL = $photos->getURL();
        } else {
            $avatarURL = "../assets/dashboard/images/avatar_blank.png";
        }

    } else {
        $avatarURL = "../assets/dashboard/images/avatar_blank.png";
    }
} catch (Exception $e) {
}

?>

<?php

echo '
<div class="header" style="top:-3px">
    <nav class="navbar top-navbar navbar-expand-md navbar-light" style="border-top:1px solid #5d0375;">
        <!-- Logo -->
        <div class="navbar-header" style="background-color:#5d0375;border:2px solid #5d0375;z-index:999;">
            &nbsp;
            <!-- <a class="navbar-brand" href="../dashboard/panel.php">
                <!-- Logo icon
                <b><img src="../assets/dashboard/images/logo.png" alt="homepage" class="dark-logo" width="40" /></b>
                <!--End Logo icon 
                <!-- Logo text 
                <!--<span><img src="../assets/dashboard/images/logo_text.png" alt="homepage" class="dark-logo" width="140" /></span>
            </a> -->
        </div> 
        <!-- End Logo -->
        <div class="navbar-collapse">
            <!-- toggle and nav items -->
            <ul class="navbar-nav mr-auto mt-md-0">
                <!-- This is  -->
                <li class="nav-item"> <a class="nav-link nav-toggler hidden-md-up text-muted " href="javascript:void(0)"><i class="mdi mdi-menu" style="color:#fff;"></i></a> </li>
                <li class="nav-item m-l-10"> <a class="nav-link sidebartoggler hidden-sm-down text-muted" href="javascript:void(0)"><i class="ti-menu" style="color:#fff;"></i></a> </li>
            </ul>
            <!-- User profile and search -->
            <ul class="navbar-nav my-lg-0">

                <!-- Settings 
                <li nav-item><a class="nav-link" href="../dashboard/ads_settings.php" style="color:#fff;margin-top:4px;"><i class="fa fa-cog"></i> Settings</a></li>

                 Log out 
                <li nav-item><a class="nav-link" href="#" style="color:#fff;margin-top:4px;" onclick="logOut()"><i class="fa fa-sign-out"></i> Logout</a></li>-->
                
                <!-- Notifications -->
                
                <li class="nav-item dropdown p-t-8">
                <a class="nav-link dropdown-toggle text-white" href="#" data-toggle="dropdown" aria-haspopup="true" aria-expanded="false">
                    <span><i class="fa fa-bell h1"></i>'.$badge.'</span></a> 
                
                    <div class="dropdown-menu dropdown-menu-right p-t-0" style="background:#242526;color:#fff;box-shadow:0px 0px 1px #cecece">
                        <ul class="dropdown-user">
                        
                            '.$content.'
                        
                        </ul>
                    </div>
                </li>
                
                
                <!-- Profile  -->
                
                <li class="nav-item dropdown">
                <a class="nav-link dropdown-toggle text-muted  " href="#" data-toggle="dropdown" aria-haspopup="true" aria-expanded="false"><img src="' .$avatarURL.'" alt="user" class="profile-pic" /></a> 
                
                    <div class="dropdown-menu dropdown-menu-right  p-t-0" style="background:#242526;color:#fff;box-shadow:0px 0px 1px #cecece">
                        <ul class="dropdown-user">
                        
                            <!-- <li><a href="#" style="color:#fff;" onclick="logOut()"><i class="fa fa-sign-out"></i> Exit</a></li> -->
                            
                            <!-- Payouts 
                            <li nav-item><a class="nav-link" href="../dashboard/pending_withdrawals.php" style="color:#fff;margin-top:4px;">
                                <i class="fa fa-bell"></i>'.$badge.' &nbsp;&nbsp;&nbsp;Pending payouts</a></li> -->
                            
                            <!-- Settings 
                            <li nav-item><a class="nav-link" href="../dashboard/ads_settings.php" style="color:#fff;margin-top:4px;"><i class="fa fa-cog"></i> &nbsp;&nbsp;&nbsp;&nbsp;Settings</a></li>
                            -->
            
                            <!-- Profile -->
                            <li nav-item><a class="nav-link" href="../dashboard/edit_user.php?objectId='.$cuObjectID.'" style="color:#fff;margin-top:4px;"><i class="fa fa-user"></i> &nbsp;&nbsp;&nbsp;&nbsp;Edit profile</a></li>
            
                            <!-- Log out -->
                            <li nav-item><a class="nav-link" href="#" style="color:#fff;margin-top:4px;" onclick="logOut()"><i class="fa fa-sign-out"></i> &nbsp;&nbsp;&nbsp;&nbsp;Logout</a></li>
                    
                        </ul>
                    </div>
                </li>
                
                <!-- Profile Name 
                <li nav-item><a class="nav-link" href="#" style="color:#fff;margin-top:4px;" > '.$name.'</a></li> -->
                
            </ul>
        </div>
    </nav>
</div>

';

?>

<style>
/* Premium Dark Purple Theme Overrides */
.card {
    background-color: #242526 !important;
    color: #ffffff !important;
    border: 1px solid rgba(93, 3, 117, 0.2) !important;
    box-shadow: 0 4px 20px 0 rgba(0, 0, 0, 0.3) !important;
}

/* Sidebar priority to avoid overlapping issues */
.left-sidebar {
    z-index: 1050 !important; /* Always sits on top of the sticky header */
}

/* Tables and DataTables dark styling */
.table, table.dataTable, .dataTables_wrapper {
    background-color: #242526 !important;
    color: #ffffff !important;
}

.table th, .table td, table.dataTable th, table.dataTable td {
    color: #ffffff !important;
    border-color: rgba(93, 3, 117, 0.2) !important;
    background-color: #242526 !important;
}

/* DataTables elements and buttons */
.dataTables_info, .dataTables_length, .dataTables_filter, .dataTables_paginate {
    color: #ffffff !important;
}

.paginate_button {
    color: #ffffff !important;
    background: #5d0375 !important;
    border-color: #5d0375 !important;
}

.paginate_button.current, .paginate_button.current:hover {
    background: #ffffff !important;
    color: #5d0375 !important;
}

/* Category table and generic labels inside cards */
.card-title, .card-subtitle, .media-body h2, .media-body p, .text-muted {
    color: #ffffff !important;
}

/* Fixed positioning for header to stay neat */
.header {
    z-index: 1000 !important;
}
</style>

