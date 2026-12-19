<?php

require '../vendor/autoload.php';
include '../Configs.php';

use Parse\ParseQuery;
use Parse\ParseUser;

session_start();

$currUser = ParseUser::getCurrentUser();
if ($currUser){
    $_SESSION['token'] = $currUser -> getSessionToken();
} else {
    header("Refresh:0; url=../index.php");
}

if(isset($_GET['delete'])){
    $id = $_GET['delete'];
    $query = new ParseQuery("CoinsPackages");
    try {
        $package = $query->get($id);
        $package->destroy(true);
    } catch (Exception $e) { }
}

$query = new ParseQuery("CoinsPackages");
$query->descending("createdAt");
$packages = $query->find();

?>

<div class="page-wrapper">
    <div class="row page-titles">
        <div class="col">
            <ol class="breadcrumb">
                <li class="breadcrumb-item"><a href="javascript:void(0)">Dashboard</a></li>
                <li class="breadcrumb-item active">Diamond Packages </li>
            </ol>
        </div>
    </div>

    <div class="container-fluid">
        <div class="row">
            <div class="col-12">
                <div class="card">
                    <div class="card-body">
                        <h4 class="card-title">Diamond Packages</h4>
                        <div class="table-responsive m-t-40">
                            <table id="example23" class="display nowrap table table-hover table-striped table-bordered" cellspacing="0" width="100%">
                                <thead>
                                <tr>
                                    <th>Diamonds</th>
                                    <th>Price</th>
                                    <th>Discount</th>
                                    <th>Image</th>
                                    <th>Action</th>
                                </tr>
                                </thead>
                                <tbody>
                                <?php
                                foreach ($packages as $pkg) {
                                    $coins = $pkg->get('coins');
                                    $price = $pkg->get('price');
                                    $discount = $pkg->get('discount');
                                    
                                    $image = $pkg->get('image');
                                    $imgUrl = '';
                                    if ($image !== null){
                                        $imgUrl = $image->getURL();
                                    }
                                    
                                    echo "<tr>";
                                    echo "<td>$coins</td>";
                                    echo "<td>$price</td>";
                                    echo "<td>$discount</td>";
                                    echo "<td><img src='$imgUrl' width='50' /></td>";
                                    echo "<td><a href='?delete=".$pkg->getObjectId()."' class='btn btn-danger'>Delete</a></td>";
                                    echo "</tr>";
                                }
                                ?>
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>
</div>
