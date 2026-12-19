<?php

require '../vendor/autoload.php';
include '../Configs.php';

use Parse\ParseQuery;
use Parse\ParseUser;
use Parse\ParseObject;
use Parse\ParseException;

session_start();

$currUser = ParseUser::getCurrentUser();
if ($currUser){
    $_SESSION['token'] = $currUser -> getSessionToken();
} else {
    header("Refresh:0; url=../index.php");
}

if(isset($_POST['username']) && isset($_POST['password']) && isset($_POST['email'])){
    $username = $_POST['username'];
    $email = $_POST['email'];
    $password = $_POST['password'];
    $fullName = $_POST['fullname'];
    $roleMode = $_POST['mode'];


    try {
        $newUser = ParseObject::create("_User");
        $newUser->set("username", $username);
        $newUser->set("email", $email);
        $newUser->set("password", $password);
        $newUser->set("name", $fullName);
        $newUser->set("emailVerified", true);

        if ($roleMode == 2) {
            $newUser->set("role", "admin");
            $newUser->set("isViewer", false);
        } else if ($roleMode == 1) {
            $newUser->set("isViewer", true);
            $newUser->set("role", "user");
        } else {
            $newUser->set("isViewer", false);
            $newUser->set("role", "user");
        }

        if (isset($_FILES['avatar']) && $_FILES['avatar']['error'] === UPLOAD_ERR_OK) {
            $file = \Parse\ParseFile::createFromFile($_FILES['avatar']['tmp_name'], $_FILES['avatar']['name']);
            $newUser->set("avatar", $file);
        }

        $newUser->save(true);
        echo "<script>alert('User created successfully');</script>";
    } catch (ParseException $e) {
        echo "<script>alert('Error creating user: " . addslashes($e->getMessage()) . "');</script>";
    }
}
?>

<div class="page-wrapper">
    <div class="row page-titles">
        <div class="col">
            <ol class="breadcrumb">
                <li class="breadcrumb-item"><a href="javascript:void(0)">Users</a></li>
                <li class="breadcrumb-item active">Add User</li>
            </ol>
        </div>
    </div>
    <div class="container-fluid">
        <div class="row bg-white m-l-0 m-r-0 box-shadow "></div>
        <div class="row">
            <div class="col-12 col-md-10 col-xl-6" style="margin-left:auto; margin-right:auto;padding:10px 30px">
                <div class="card">
                    <div class="card-body">
                        <div class="form-validation">
                            <form class="form-valide" action="" method="post" enctype="multipart/form-data">
                                <div class="form-group row">
                                    <label for="avatar" class="col-sm-4 col-form-label">Profile Picture </label>
                                    <div class="col-sm-8">
                                        <input type="file" class="form-control" id="avatar" name="avatar" accept="image/*">
                                    </div>
                                </div>
                                <div class="form-group row">
                                    <label for="fullname" class="col-sm-4 col-form-label">Fullname <span class="text-danger">*</span></label>
                                    <div class="col-sm-8">
                                        <input type="text" class="form-control" id="fullname" name="fullname" placeholder="Full name" required>
                                    </div>
                                </div>
                                <div class="form-group row">
                                    <label for="username" class="col-sm-4 col-form-label">Username <span class="text-danger">*</span></label>
                                    <div class="col-sm-8">
                                        <input type="text" class="form-control" id="username" name="username" placeholder="Username" required>
                                    </div>
                                </div>
                                <div class="form-group row">
                                    <label for="email" class="col-sm-4 col-form-label">Email <span class="text-danger">*</span></label>
                                    <div class="col-sm-8">
                                        <input type="email" class="form-control" id="email" name="email" placeholder="Email Address" required>
                                    </div>
                                </div>
                                <div class="form-group row">
                                    <label for="password" class="col-sm-4 col-form-label">Password <span class="text-danger">*</span></label>
                                    <div class="col-sm-8">
                                        <input type="password" class="form-control" id="password" name="password" placeholder="Password" required>
                                    </div>
                                </div>
                                <div class="form-group row">
                                    <label class="col-lg-4 col-form-label" for="gender">Gender <span class="text-danger">*</span></label>
                                    <div class="col-sm-8">
                                        <select class="form-control" id="gender" name="gender">
                                            <option value="MAL">Male</option>
                                            <option value="FML">Female</option>
                                            <option value="OTR">Other</option>
                                        </select>
                                    </div>
                                </div>
                                <div class="form-group row">
                                    <label class="col-lg-4 col-form-label" for="birthday">Birthday</label>
                                    <div class="col-sm-8">
                                        <input type="date" class="form-control" id="birthday" name="birthday">
                                    </div>
                                </div>
                                <div class="form-group row">
                                    <label for="nationality" class="col-sm-4 col-form-label">Nationality</label>
                                    <div class="col-sm-8">
                                        <input type="text" class="form-control" id="nationality" name="nationality" placeholder="e.g. American">
                                    </div>
                                </div>
                                <div class="form-group row">
                                    <label for="city" class="col-sm-4 col-form-label">Address (City)</label>
                                    <div class="col-sm-8">
                                        <input type="text" class="form-control" id="city" name="city" placeholder="e.g. New York">
                                    </div>
                                </div>
                                <div class="form-group row">
                                    <label class="col-lg-4 col-form-label" for="categories">Categories</label>
                                    <div class="col-sm-8">
                                        <select multiple class="form-control" id="categories" name="categories[]" style="height: 150px;">
                                            <?php
                                            try {
                                                $catQuery = new ParseQuery("Category");
                                                $catQuery->ascending("name");
                                                $allCats = $catQuery->find(true);
                                                foreach ($allCats as $cat) {
                                                    echo '<option value="' . $cat->getObjectId() . '">' . htmlspecialchars($cat->get("name")) . '</option>';
                                                }
                                            } catch (Exception $e) {}
                                            ?>
                                        </select>
                                        <small>Hold Ctrl (Windows) or Cmd (Mac) to select multiple categories.</small>
                                    </div>
                                </div>
                                <div class="form-group row">
                                    <label class="col-lg-4 col-form-label" for="favoriteFilm">Favorite Film</label>
                                    <div class="col-sm-8">
                                        <select class="form-control" id="favoriteFilm" name="favoriteFilm">
                                            <option value="">Select...</option>
                                            <option value="ACT">Action</option>
                                            <option value="ADV">Adventure</option>
                                            <option value="ANI">Animation</option>
                                            <option value="BIO">Biography</option>
                                            <option value="CMD">Comedy</option>
                                            <option value="CRM">Crime</option>
                                            <option value="DOC">Documentary</option>
                                            <option value="DRM">Drama</option>
                                            <option value="FAM">Family</option>
                                            <option value="FNT">Fantasy</option>
                                            <option value="HIS">History</option>
                                            <option value="HOR">Horror</option>
                                            <option value="MSC">Music</option>
                                            <option value="MSL">Musical</option>
                                            <option value="MYS">Mystery</option>
                                            <option value="ROM">Romance</option>
                                            <option value="SCF">Sci-Fi</option>
                                            <option value="SPO">Sport</option>
                                            <option value="SHR">Superhero</option>
                                            <option value="THR">Thriller</option>
                                            <option value="WAR">War</option>
                                            <option value="WST">Western</option>
                                        </select>
                                    </div>
                                </div>
                                <div class="form-group row">
                                    <label class="col-lg-4 col-form-label" for="hobby">Hobby</label>
                                    <div class="col-sm-8">
                                        <select class="form-control" id="hobby" name="hobby">
                                            <option value="">Select...</option>
                                            <option value="ART">Art</option>
                                            <option value="COD">Coding</option>
                                            <option value="COK">Cooking</option>
                                            <option value="DNC">Dancing</option>
                                            <option value="GAM">Gaming</option>
                                            <option value="GAR">Gardening</option>
                                            <option value="MUS">Music</option>
                                            <option value="PHO">Photography</option>
                                            <option value="REA">Reading</option>
                                            <option value="SPR">Sports</option>
                                            <option value="TRA">Traveling</option>
                                            <option value="WRI">Writing</option>
                                        </select>
                                    </div>
                                </div>
                                <div class="form-group row">
                                    <label class="col-lg-4 col-form-label" for="mode">Mode <span class="text-danger">*</span></label>
                                    <div class="col-sm-8">
                                        <select class="form-control" id="mode" name="mode">
                                            <option value="0">Challenger</option>
                                            <option value="1">Viewer</option>
                                            <option value="2">Admin</option>
                                        </select>
                                    </div>
                                </div>
                                <div class="form-group row">
                                    <div class="col-sm-10">
                                        <button type="submit" class="btn text-white" style="background:#5d0375;"> Save </button>
                                        <a class="btn btn-inverse" href="../dashboard/all_users.php"> Back </a>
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
