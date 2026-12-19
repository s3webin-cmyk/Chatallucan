<?php

require '../vendor/autoload.php';
include '../Configs.php';

use Parse\ParseFile;
use Parse\ParseObject;
use Parse\ParseUser;

session_start();

$currUser = ParseUser::getCurrentUser();
if ($currUser){
    // Store current user session token, to restore in case we create new user
    $_SESSION['token'] = $currUser -> getSessionToken();
} else {
    header("Refresh:0; url=../index.php");
}

if(isset($_POST['val-coins']) && isset($_POST['val-price']) && isset($_FILES['val-image'])){
    $coins = $_POST['val-coins'];
    $price = $_POST['val-price'];
    $discount = $_POST['val-discount'] ?? '';
    
    $filePath = realpath($_FILES["val-image"]["tmp_name"]);
    $fileName = $_FILES['val-image']['name'];

    $newPackage = ParseObject::create("CoinsPackages");

    $newPackage->set("coins", (int)$coins);
    $newPackage->set("price", $price);
    if (!empty($discount)) {
        $newPackage->set("discount", $discount);
    }
    $newPackage->set("isActive", true);
    
    if ($filePath) {
        $newPackage->set("image", ParseFile::createFromFile($filePath, $fileName));
    }

    $newPackage->save(true);
}

?>

<div class="page-wrapper">
    <div class="row page-titles">
        <div class="col">
            <ol class="breadcrumb">
                <li class="breadcrumb-item"><a href="javascript:void(0)">Dashboard</a></li>
                <li class="breadcrumb-item active">Add new diamond package </li>
            </ol>
        </div>
    </div>

    <div class="container-fluid">
        <div class="row bg-white m-l-0 m-r-0 box-shadow ">
        </div>
        <div class="row">
            <div class="col-12 col-md-10 col-xl-6" style="margin-left:auto; margin-right:auto;padding:10px 30px">
                <div class="card">
                    <div class="card-body">
                        <div class="needs-validation">
                        <form class="form-valide" enctype="multipart/form-data" action="" method="post" novalidate>
                        
                        <div class="form-group row">
                            <label for="val-coins" class="col-sm-4 col-form-label">Diamonds Amount<span class="text-danger">*</span></label>
                            <div class="col-sm-8">
                                <input type="number" class="form-control" id="val-coins" name="val-coins" placeholder="e.g. 500" required>
                                <div class="valid-feedback">Looks good!</div>
                            </div>
                        </div>

                        <div class="form-group row">
                            <label for="val-price" class="col-sm-4 col-form-label">Price<span class="text-danger">*</span></label>
                            <div class="col-sm-8">
                                <input type="text" class="form-control" id="val-price" name="val-price" placeholder="e.g. $4.99" required>
                                <div class="valid-feedback">Looks good!</div>
                            </div>
                        </div>

                        <div class="form-group row">
                            <label for="val-discount" class="col-sm-4 col-form-label">Discount String (optional)</label>
                            <div class="col-sm-8">
                                <input type="text" class="form-control" id="val-discount" name="val-discount" placeholder="e.g. Save 20%">
                                <div class="valid-feedback">Looks good!</div>
                            </div>
                        </div>

                        <div class="form-group row">
                            <label for="val-image" class="col-sm-4 col-form-label">Package Image<span class="text-danger">*</span></label>
                            <div class="col-sm-8">
                                <input id="val-image" name="val-image" type="file" accept="image/*" required />
                                <div class="invalid-feedback">Please choose an image for this package</div>
                                <div class="valid-feedback">Looks good!</div>
                            </div>
                        </div>

                        <div class="form-group row">
                            <div class="col-sm-10">
                                <button type="submit" class="btn text-white" style="background:#5d0375;"> Save</button>
                            </div>
                        </div>
                    </form>
                </div>
            </div>
                </div>
        </div>
        </div>
    </div>
</div>

<script>
    (function() {
        'use strict';
        window.addEventListener('load', function() {
            var forms = document.getElementsByClassName('form-valide');
            var validation = Array.prototype.filter.call(forms, function(form) {
                form.addEventListener('submit', function(event) {
                    if (form.checkValidity() === false) {
                        event.preventDefault();
                        event.stopPropagation();
                    }
                    form.classList.add('was-validated');
                }, false);
            });
        }, false);
    })();
</script>
