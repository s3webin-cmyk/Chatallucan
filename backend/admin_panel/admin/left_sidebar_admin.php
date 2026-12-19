<?php

?>

<div class="left-sidebar">
    <!-- Sidebar scroll-->
    <div class="scroll-sidebar">
        <!-- Sidebar navigation-->
        <nav class="sidebar-nav">
            <ul id="sidebarnav">
                <!--<li class="nav-devider"></li>-->
                <li>
                    <a class="has-arrow  " href="../dashboard/panel.php" aria-expanded="false"><i class="fa fa-tachometer"></i><span class="hide-menu">Control panel </span></a>
                </li>
                <!--<li class="nav-label font-weight-bold" style="color:black;">General</li>-->

                <li>
                    <a class="has-arrow  " href="../dashboard/installations.php" aria-expanded="false"><i class="fa fa-tablet"></i><span class="hide-menu">Instalations</span></a>
                </li>

                <li>
                    <a class="has-arrow " href="../dashboard/all_users.php" aria-expanded="false"><i class="fa fa-user"></i><span class="hide-menu">Users</span></a>
                    <ul aria-expanded="false" class="collapse">
                        <li><a href="../dashboard/all_users.php">All users</a></li>
                        <li><a href="../dashboard/admin_users.php">Admin users</a></li>
                        <!--<li><a href="../dashboard/edit_user.php">Edit Profile</a></li> -->
                        <!--<li><a href="../dashboard/video_aproval.php">Video Approval</a></li> -->
                        <!--<li><a href="../dashboard/hangout_aproval.php">Hangout Approval</a></li>-->
                    </ul>
                </li>

                <!--<li class="nav-label font-weight-bold"  style="color:black;">Features</li>-->
                <!--<li>
                    <a class="has-arrow  " href="../dashboard/visits.php" aria-expanded="false"><i class="fa fa-comment-o"></i><span class="hide-menu">Connections</span></a>
                    <ul aria-expanded="false" class="collapse">
                        <li><a href="../dashboard/visits.php">Visits</a></li>
                        <li><a href="../dashboard/favorites.php">Favorites</a></li>
                        <li><a href="../dashboard/follow.php">Follow</a></li>
                    </ul>
                </li>-->
                <li>
                    <a class="has-arrow  " href="../dashboard/messages.php" aria-expanded="false"><i class="fa fa-comments-o"></i><span class="hide-menu">Messages</span></a>
                </li>
                <!--<li>
                    <a class="has-arrow  " href="../dashboard/posts.php" aria-expanded="false"><i class="fa fa-newspaper-o"></i><span class="hide-menu">Posts</span></a>
                </li>-->
                <li>
                    <a class="has-arrow  " href="../dashboard/comments.php" aria-expanded="false"><i class="fa fa-comments"></i><span class="hide-menu">Comments</span></a>
                </li>

                <!-- <li>
                    <a class="has-arrow " href="#" aria-expanded="false"><i class="fa fa-phone"></i><span class="hide-menu">Phone and Calls</span></a>
                    <ul aria-expanded="false" class="collapse">
                        <li><a href="../dashboard/calls.php">Calls</a></li>
                         <li><a href="../dashboard/clicks.php">Phone Clicks</a></li> 
                    </ul>
                </li> -->
                
                <li>
                    <a class="has-arrow  " href="../dashboard/video.php" aria-expanded="false"><i class="fa fa-play-circle-o"></i><span class="hide-menu">Videos</span></a>
                </li>

                <li>
                    <a class="has-arrow  " href="../dashboard/category.php" aria-expanded="false"><i class="fa fa-hashtag"></i><span class="hide-menu">Category</span></a>
                    <ul aria-expanded="false" class="collapse">
                        <li><a href="../dashboard/category.php">All categories</a></li>
                        <li><a href="../dashboard/add_category.php">Add new category</a></li>
                    </ul>
                </li>

                <li>
                    <a class="has-arrow  " href="../dashboard/challenge.php" aria-expanded="false"><i class="fa fa-hashtag"></i><span class="hide-menu">Challenge</span></a>
                </li>

                <li>
                    <a class="has-arrow  " href="../dashboard/streaming.php" aria-expanded="false"><i class="fa fa-video-camera"></i><span class="hide-menu">Live Streams</span></a>
                </li>

                <li>
                    <a class="has-arrow  " href="../dashboard/stories.php" aria-expanded="false"><i class="fa fa-history"></i><span class="hide-menu">Stories</span></a>
                </li>

                <li> <a class="has-arrow  " href="../dashboard/gift.php" aria-expanded="false"><i class="fa fa-gift"></i><span class="hide-menu">Gifts</span></a>
                    <ul aria-expanded="false" class="collapse">
                        <li><a href="../dashboard/add_gift.php">Add New</a></li>
                        <li><a href="../dashboard/gift.php">All Gifts</a></li>
                    </ul>
                </li>

                <li> <a class="has-arrow  " href="../dashboard/all_coin_packages.php" aria-expanded="false"><i class="fa fa-database"></i><span class="hide-menu">Diamond Packages</span></a>
                    <ul aria-expanded="false" class="collapse">
                        <li><a href="../dashboard/add_coin_package.php">Add New</a></li>
                        <li><a href="../dashboard/all_coin_packages.php">All Packages</a></li>
                    </ul>
                </li>

                <!--<li class="nav-label font-weight-bold"  style="color:black;">Accounting</li>-->
                <li>
                    <a class="has-arrow  " href="../dashboard/payments.php" aria-expanded="false"><i class="fa fa-money"></i><span class="hide-menu">Payments</span></a>
                </li>
                <!-- <li>
                    <a class="has-arrow  " href="../dashboard/payouts.php" aria-expanded="false"><i class="fa fa-credit-card-alt"></i><span class="hide-menu"></span></a>
                </li> -->
                <li>
                    <a class="has-arrow  " href="../dashboard/withdrawals.php" aria-expanded="false"><i class="fa fa-credit-card"></i><span class="hide-menu">Payouts</span></a>
                    <ul aria-expanded="false" class="collapse">
                        <li><a href="../dashboard/withdrawals.php">All payouts</a></li>
                        <li><a href="../dashboard/pending_withdrawals.php">Pending</a></li>
                        <li><a href="../dashboard/processing_withdrawals.php">Processing</a></li>
                    </ul>
                </li>

                <!--<li class="nav-label font-weight-bold"  style="color:black;">Security</li>-->
                <li>
                    <a class="has-arrow  " href="../dashboard/report.php" aria-expanded="false"><i class="fa fa-flag"></i><span class="hide-menu">Reports</span></a>
                </li>

                <!-- <li class="nav-label">Settings</li>
                <li>
                    <a class="has-arrow  " href="../dashboard/ads_settings.php" aria-expanded="false"><i class="fa fa-cog"></i><span class="hide-menu">Ads Settings</span></a>
                </li> -->

            </ul>
        </nav>
        <!-- End Sidebar navigation -->
    </div>
    <!-- End Sidebar scroll-->
</div>
