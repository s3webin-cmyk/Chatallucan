<?php

require '../vendor/autoload.php';
include '../Configs.php';

use Parse\ParseException;
use Parse\ParseQuery;
use Parse\ParseUser;


session_start();

$currUser = ParseUser::getCurrentUser();
if ($currUser){

    // Store current user session token, to restore in case we create new user
    $_SESSION['token'] = $currUser -> getSessionToken();
} else {

    header("Refresh:0; url=../index.php");
}

if (isset($_POST['delete_category_id'])) {
    $delId = $_POST['delete_category_id'];
    try {
        $delQuery = new ParseQuery("Category");
        $delObj = $delQuery->get($delId, true);
        $delObj->destroy(true);
        header("Location: ../dashboard/category.php");
        exit;
    } catch (ParseException $e) {
        echo "<script>alert('Error deleting category: " . addslashes($e->getMessage()) . "');</script>";
    }
}
?>

<div class="page-wrapper">
    <!-- Bread crumb -->
    <div class="row page-titles">
        <!-- <div class="col-md-5 align-self-center">
            <h3 class="text-white">Categories</h3> </div> -->
        <div class="col">
            <ol class="breadcrumb">
                <li class="breadcrumb-item"><a href="javascript:void(0)">Features</a></li>
                <li class="breadcrumb-item active">Categories</li>
            </ol>
        </div>
    </div>

    <!-- Container fluid  -->
    <div class="container-fluid">
        <!-- Start Page Content -->
        <div class="row bg-white m-l-0 m-r-0 box-shadow ">

        </div>
        <div class="row">
            <div class="col-lg">

                <div class="card">

                    <?php

                    $query = new ParseQuery("Category");
                    $messagesCounter = $query->count(true);

                    echo ' <h2 class="card-title">'.$messagesCounter.' Categories in total</h2> ';

                    ?>

                    <div class="card-body">
                        <div class="table-responsive">
                            <!--<table class="table">-->
                            <table id="example23" class="display nowrap table table-hover table-striped table-bordered" cellspacing="0" width="100%">
                                <thead class="bg-light">
                                <tr>
                                    <th style="color:#242526;">ObjectId</th>
                                    <th style="color:#242526;">Date</th>
                                    <th style="color:#242526;">Name</th>
                                    <th style="color:#242526;">Image</th>
                                    <th style="color:#242526;">Action</th>
                                </tr>
                                </thead>
                                <tbody>

                                <?php
                                try {

                                    $currUser = ParseUser::getCurrentUser();
                                    $cuObjectID = $currUser->getObjectId();

                                    $query = new ParseQuery("Category");
                                    $query->ascending('createdAt');
                                    $catArray = $query->find(true);

                                    foreach ($catArray as $iValue) {
                                        // Get Parse Object
                                        $cObj = $iValue;

                                        $objectId = $cObj->getObjectId();
                                        $date= $cObj->getCreatedAt();
                                        $created = date_format($date,"d/m/Y");

                                        $name = $cObj->get('name');

                                        if ($cObj->get('avatar') !== null) {
                                            
                                            $image_url = $cObj->get('avatar')->getURL(); 
                                                
                                            $image = "<span><a href='#' onclick='showImage(\"$image_url\")' class=\"badge badge-info\" style=\"background:#5d0375;\">View</a></span>";
                                        }else{
                                            $image = "<span/><a class=\"text-warning font-weight-bold\">No Image</a></span>";
                                        }

                                        echo '
		            	
		            	        <tr>
                                    <td>'.$objectId.'</td>
                                    <td>'.$created.'</td>
                                    <td>'.$name.'</td>
                                    <td>'.$image.'</td>
                                    <td>
                                        <a href="../dashboard/edit_category.php?objectId='.$objectId.'" class="btn btn-sm btn-info" style="background:#5d0375; border:none; padding:5px 10px;"><i class="fa fa-edit"></i> Edit</a>
                                        <form method="POST" action="" style="display:inline;" onsubmit="return confirm(\'Are you sure you want to delete this category?\');">
                                            <input type="hidden" name="delete_category_id" value="'.$objectId.'">
                                            <button type="submit" class="btn btn-sm btn-danger" style="padding:5px 10px;"><i class="fa fa-trash"></i> Delete</button>
                                        </form>
                                    </td>
                                </tr>
                                
                                ';
                                    }
                                    // error in query
                                } catch (ParseException $e){ echo $e->getMessage(); }
                                ?>

                                </tbody>
                            </table>
                        </div>
                    </div>



                </div>
            </div>
        </div>

        <!-- End PAge Content -->
    </div>
    <!-- End Container fluid  -->
    <!-- footer -->

    <!-- End footer -->
</div>
