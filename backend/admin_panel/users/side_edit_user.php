<?php

require '../vendor/autoload.php';
include '../Configs.php';

use Parse\ParseQuery;
use Parse\ParseUser;
use Parse\ParseException;

session_start();

$currUser = ParseUser::getCurrentUser();
if ($currUser){

    // Store current user session token, to restore in case we create new user
    $_SESSION['token'] = $currUser -> getSessionToken();
} else {

    header("Refresh:0; url=../index.php");
}

// Update data ------------------------------------------------
if(/*isset($_POST['username']) &&*/ isset($_POST['fullname'])){
    // $username = $_POST['username'];
    $fullName = $_POST['fullname'];
    $isViwer = $_POST['mode'] == 1 ? true : false;
    $status = $_POST['status'];
    $account = $_POST['account'];
    $password = isset($_POST['password']) ? $_POST['password'] : null;




    $adObjID = $_GET['objectId'];

    $query = new ParseQuery("_User");
    try {
        $user = $query->get($adObjID, true);
        // The object was retrieved successfully.
    } catch (ParseException $ex) {
        // The object was not retrieved successfully.
        // error is a ParseException with an error code and message.
    }

    try {
        // $user->set("username", $username);
        $user->set("name", $fullName);

        $user->set("isViewer", $isViwer);
        $user->set("emailVerified", filter_var($status, FILTER_VALIDATE_BOOLEAN));
        $user->set("activationStatus", filter_var($account, FILTER_VALIDATE_BOOLEAN));

        if ($status === "true"){


        } else {

            $user->set("emailVerified", false);
        }

        if ($account === "true"){

            $user->set("activationStatus", true);
        } else {

            $user->set("activationStatus", false);
        }
        
        if (!empty($password)) {
            $user->set("password", $password);
        }
        
        if (isset($_FILES['avatar']) && $_FILES['avatar']['error'] === UPLOAD_ERR_OK) {
            $file = \Parse\ParseFile::createFromFile($_FILES['avatar']['tmp_name'], $_FILES['avatar']['name']);
            $user->set("avatar", $file);
        }
        
        $user->save(true);

    } catch (Exception $e) {
    }


}

if (isset($_POST['send_coins_amount'])) {
    $coinsToAdd = (int)$_POST['send_coins_amount'];
    $adObjID = $_GET['objectId'];
    $query = new ParseQuery("_User");
    try {
        $user = $query->get($adObjID, true);
        $currentCredits = $user->get('credit') ?? 0;
        $user->set('credit', $currentCredits + $coinsToAdd);
        $user->save(true);
        $successMsg = "Successfully added $coinsToAdd diamonds to user!";
    } catch (Exception $e) {
        $errorMsg = "Failed to add diamonds: " . $e->getMessage();
    }
}

?>

<?php
// Get current User
$adObjID = $_GET['objectId'];

$query = new ParseQuery("_User");
try {
    $currUser = $query->get($adObjID, true);
    // The object was retrieved successfully.
} catch (ParseException $ex) {
    // The object was not retrieved successfully.
    // error is a ParseException with an error code and message.
}

//$currUser = ParseUser::getCurrentUser();
$cuObjectID = $currUser->getObjectId();

//Get username
$username = $currUser->getUsername();

// Nome completo
$name = $currUser->get('name');

if ($name != null){

    $fullName = $name;
} else{

    $fullName = "N/A";
}

// genero
$genre = $currUser->get('gender');

if ($genre != null){

    $genero = $genre;

    if ($genero == "MAL"){

        $gen1 = "Male";
        $genT1 = "MAL";

        $gen2 = "Female";
        $genT2 = "FML";

        $gen3 = "Other";
        $genT3 = "OTR";
        
    } elseif ($genero == "FML"){

        $gen1 = "Female";
        $genT1 = "FML";

        $gen2 = "Male";
        $genT2 = "MAL";
        
        $gen3 = "Other";
        $genT3 = "OTR";
        
    } elseif ($genero == "OTR"){

        $gen3 = "Other";
        $genT3 = "OTR";
        
        $gen1 = "Female";
        $genT1 = "FML";

        $gen2 = "Male";
        $genT2 = "MAL";
        
    }
    
} else {

    $genero = "N/A";

    $gen1 = "Male";
    $genT1 = "MAL";

    $gen2 = "Female";
    $genT2 = "FML";
    
    $gen3 = "Other";
    $genT3 = "OTR";
}

// Data de nascimento
$aniv = $currUser->get('birthday');

$currHobby = $currUser->get('hobby');
$currFilm = $currUser->get('favoriteFilm');


if ($aniv != null){

    $anivDate = date_format($aniv,"Y-m-d");

} else{

    $anivDate = "N/A";
}

// Mode
$role = strtolower((string)$currUser->get('role'));
$viwer = $currUser->get('isViewer');

if ($role === 'admin') {
    $modeT1 = 2;
    $mode1 = "Admin";
    
    $modeT2 = 0;
    $mode2 = "Challenger";
} else if ($viwer){
    $modeT1 = 1;
    $mode1 = "Viewer";
    
    $modeT2 = 0;
    $mode2 = "Challenger";
    
}else{
    $modeT1 = 0;
    $mode1 = "Challenger";
    
    $modeT2 = 1;
    $mode2 = "Viewer";
}

// genero
$accountStatusDisabled = $currUser->get('activationStatus');

if ($accountStatusDisabled == true){

    $status1 = "Suspended";
    $statusDisabled1 = "true";

    $status2 = "Enabled";
    $statusDisabled2 = "false";

} else {

    $status1 = "Enabled";
    $statusDisabled1 = "false";

    $status2 = "Suspended";
    $statusDisabled2 = "true";

}

// status de processo

// genero
$emailVerified = $currUser->get('emailVerified');

if ($emailVerified == true){

    $email1 = "Verified";
    $emailVeri1 = "true";

    $email2 = "Unverified";
    $emailVeri2 = "false";

} else {

    $email1 = "Unverified";
    $emailVeri1 = "false";

    $email2 = "Verified";
    $emailVeri2 = "true";

}

// Show image
/*$sImage = $currUser->get('avatar');
if ($sImage != null) {
    $sImage = $currUser->get('avatar');
    $imageURL = $sImage->getURL();
}*/

$sImage = $currUser->get('avatar');
if ($sImage != null) {
    $sImage = $currUser->get('avatar');
    $imageURL = $sImage->getURL();
}

$_SESSION['name']   = $fullName;
$_SESSION['username']     = $username;
$_SESSION['gender'] = $gender;
$_SESSION['birthday']     = $birthday;
$_SESSION['mode']     = $isViwer;
// $_SESSION['emailVerified']     = $status;
// $_SESSION['activationStatus']     = $account;

if (isset($_POST['send_coins_amount'])) {
    $coinsToAdd = (int)$_POST['send_coins_amount'];
    $currentCredits = $currUser->get('credit') ?? 0;
    try {
        $currUser->set('credit', $currentCredits + $coinsToAdd);
        $currUser->save(true);
        $successMsg = "Successfully added $coinsToAdd diamonds to user!";
    } catch (Exception $e) {
        $errorMsg = "Failed to add diamonds: " . $e->getMessage();
    }
}

$currUserCredits = $currUser->get('credit') ?? 0;
?>

<div class="page-wrapper">
    <!-- Bread crumb -->
    <div class="row page-titles">
        <!-- <div class="col-md-5 align-self-center">
            <h3 class="text-white">Edit Users </h3> </div> -->
        <div class="col">
            <ol class="breadcrumb">
                <li class="breadcrumb-item"><a href="javascript:void(0)">Users</a></li>
                <li class="breadcrumb-item active">Edit user </li>
            </ol>
        </div>
    </div>

    <?php

    echo '
    
    <!-- Container fluid  -->
    <div class="container-fluid">
        <!-- Start Page Content -->
        ';
        if (isset($successMsg)) {
            echo '<div class="alert alert-success">'.$successMsg.'</div>';
        }
        if (isset($errorMsg)) {
            echo '<div class="alert alert-danger">'.$errorMsg.'</div>';
        }
        echo '
        <div class="row bg-white m-l-0 m-r-0 box-shadow ">
                 
            <a class="image-link" href="'.$imageURL.'"><img src="'.$imageURL.'" class="rounded img-fluid" width="100" height="100"></a>
        
        </div>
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
                            <label for="fullname" class="col-sm-4 col-form-label">Fullname <span class="text-danger">*</span> </label>
                            <div class="col-sm-8">
                                <input type="text" class="form-control" id="fullname" name="fullname" value="'.$name.'" placeholder="Por favor coloque o nome completo">
                            </div>
                        </div>
                        <div class="form-group row">
                            <label for="username" class="col-sm-4 col-form-label">Username <span class="text-danger">*</span> </label>
                            <div class="col-sm-8">
                                <input type="text" class="form-control" id="username" name="username" value="'.$username.'" placeholder="Por favor coloque o nome de utilizador" disabled>
                            </div>
                        </div>
                        <div class="form-group row">
                            <label for="password" class="col-sm-4 col-form-label">Password </label>
                            <div class="col-sm-8">
                                <input type="password" class="form-control" id="password" name="password" placeholder="Leave blank to keep unchanged">
                            </div>
                        </div>
                        
                            <div class="form-group row">
                                <label class="col-lg-4 col-form-label" for="mode">Mode <span class="text-danger">*</span></label>
                                <div class="col-sm-8">
                                    <select class="form-control" id="mode" name="mode">
                                        <option value="'.$modeT1.'">'.$mode1.'</option>
                                        <option value="'.$modeT2.'">'.$mode2.'</option>
                                    </select>
                                </div>
                            </div>
                            
                            <div class="form-group row">
                                <label class="col-lg-4 col-form-label" for="status">Status <span class="text-danger">*</span></label>
                                <div class="col-sm-8">
                                    <select class="form-control" id="status" name="status">
                                        <option value="'.$emailVeri1.'">'.$email1.'</option>
                                        <option value="'.$emailVeri2.'">'.$email2.'</option>
                                    </select>
                                </div>
                            </div>
                            ';
?>
                            <div class="form-group row">
                                <label class="col-lg-4 col-form-label" for="favoriteFilm">Favorite Film</label>
                                <div class="col-sm-8">
                                    <select class="form-control" id="favoriteFilm" name="favoriteFilm">
                                        <option value="" <?= empty($currUser->get('favoriteFilm')) ? 'selected' : '' ?>>Select...</option>
                                        <option value="ACT" <?= $currUser->get('favoriteFilm') == 'ACT' ? 'selected' : '' ?>>Action</option>
                                        <option value="ADV" <?= $currUser->get('favoriteFilm') == 'ADV' ? 'selected' : '' ?>>Adventure</option>
                                        <option value="ANI" <?= $currUser->get('favoriteFilm') == 'ANI' ? 'selected' : '' ?>>Animation</option>
                                        <option value="BIO" <?= $currUser->get('favoriteFilm') == 'BIO' ? 'selected' : '' ?>>Biography</option>
                                        <option value="CMD" <?= $currUser->get('favoriteFilm') == 'CMD' ? 'selected' : '' ?>>Comedy</option>
                                        <option value="CRM" <?= $currUser->get('favoriteFilm') == 'CRM' ? 'selected' : '' ?>>Crime</option>
                                        <option value="DOC" <?= $currUser->get('favoriteFilm') == 'DOC' ? 'selected' : '' ?>>Documentary</option>
                                        <option value="DRM" <?= $currUser->get('favoriteFilm') == 'DRM' ? 'selected' : '' ?>>Drama</option>
                                        <option value="FAM" <?= $currUser->get('favoriteFilm') == 'FAM' ? 'selected' : '' ?>>Family</option>
                                        <option value="FNT" <?= $currUser->get('favoriteFilm') == 'FNT' ? 'selected' : '' ?>>Fantasy</option>
                                        <option value="HIS" <?= $currUser->get('favoriteFilm') == 'HIS' ? 'selected' : '' ?>>History</option>
                                        <option value="HOR" <?= $currUser->get('favoriteFilm') == 'HOR' ? 'selected' : '' ?>>Horror</option>
                                        <option value="MSC" <?= $currUser->get('favoriteFilm') == 'MSC' ? 'selected' : '' ?>>Music</option>
                                        <option value="MSL" <?= $currUser->get('favoriteFilm') == 'MSL' ? 'selected' : '' ?>>Musical</option>
                                        <option value="MYS" <?= $currUser->get('favoriteFilm') == 'MYS' ? 'selected' : '' ?>>Mystery</option>
                                        <option value="ROM" <?= $currUser->get('favoriteFilm') == 'ROM' ? 'selected' : '' ?>>Romance</option>
                                        <option value="SCF" <?= $currUser->get('favoriteFilm') == 'SCF' ? 'selected' : '' ?>>Sci-Fi</option>
                                        <option value="SPO" <?= $currUser->get('favoriteFilm') == 'SPO' ? 'selected' : '' ?>>Sport</option>
                                        <option value="SHR" <?= $currUser->get('favoriteFilm') == 'SHR' ? 'selected' : '' ?>>Superhero</option>
                                        <option value="THR" <?= $currUser->get('favoriteFilm') == 'THR' ? 'selected' : '' ?>>Thriller</option>
                                        <option value="WAR" <?= $currUser->get('favoriteFilm') == 'WAR' ? 'selected' : '' ?>>War</option>
                                        <option value="WST" <?= $currUser->get('favoriteFilm') == 'WST' ? 'selected' : '' ?>>Western</option>
                                    </select>
                                </div>
                            </div>
                            <div class="form-group row">
                                <label class="col-lg-4 col-form-label" for="hobby">Hobby</label>
                                <div class="col-sm-8">
                                    <select class="form-control" id="hobby" name="hobby">
                                        <option value="" <?= empty($currUser->get('hobby')) ? 'selected' : '' ?>>Select...</option>
                                        <option value="ART" <?= $currUser->get('hobby') == 'ART' ? 'selected' : '' ?>>Art</option>
                                        <option value="COD" <?= $currUser->get('hobby') == 'COD' ? 'selected' : '' ?>>Coding</option>
                                        <option value="COK" <?= $currUser->get('hobby') == 'COK' ? 'selected' : '' ?>>Cooking</option>
                                        <option value="DNC" <?= $currUser->get('hobby') == 'DNC' ? 'selected' : '' ?>>Dancing</option>
                                        <option value="GAM" <?= $currUser->get('hobby') == 'GAM' ? 'selected' : '' ?>>Gaming</option>
                                        <option value="GAR" <?= $currUser->get('hobby') == 'GAR' ? 'selected' : '' ?>>Gardening</option>
                                        <option value="MUS" <?= $currUser->get('hobby') == 'MUS' ? 'selected' : '' ?>>Music</option>
                                        <option value="PHO" <?= $currUser->get('hobby') == 'PHO' ? 'selected' : '' ?>>Photography</option>
                                        <option value="REA" <?= $currUser->get('hobby') == 'REA' ? 'selected' : '' ?>>Reading</option>
                                        <option value="SPR" <?= $currUser->get('hobby') == 'SPR' ? 'selected' : '' ?>>Sports</option>
                                        <option value="TRA" <?= $currUser->get('hobby') == 'TRA' ? 'selected' : '' ?>>Traveling</option>
                                        <option value="WRI" <?= $currUser->get('hobby') == 'WRI' ? 'selected' : '' ?>>Writing</option>
                                    </select>
                                </div>
                            </div>
<?php
echo '
                            
                            <div class="form-group row">
                                <label class="col-lg-4 col-form-label" for="account">Account Status <span class="text-danger">*</span></label>
                                <div class="col-sm-8">
                                    <select class="form-control" id="account" name="account">
                                         <option value="'.$statusDisabled1.'">'.$status1.'</option>
                                         <option value="'.$statusDisabled2.'">'.$status2.'</option>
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
        
        <div class="row mt-4">
            <div class="col-12 col-md-10 col-xl-6" style="margin-left:auto; margin-right:auto;padding:10px 30px">
                <div class="card">
                    <div class="card-body">
                        <h4 class="card-title">Send Diamonds (Current: '.$currUserCredits.')</h4>
                        <form class="form-valide" action="" method="post">
                            <div class="form-group row">
                                <label for="send_coins_amount" class="col-sm-4 col-form-label">Amount</label>
                                <div class="col-sm-8">
                                    <input type="number" class="form-control" id="send_coins_amount" name="send_coins_amount" placeholder="e.g. 100" required>
                                </div>
                            </div>
                            <div class="form-group row">
                                <div class="col-sm-10">
                                    <button type="submit" class="btn text-white" style="background:#28a745;"> Send Diamonds </button>
                                </div>
                            </div>
                        </form>
                    </div>
                </div>
            </div>
        </div>
        
        </div>
        </div>
        <!-- End PAge Content -->
    </div>
    <!-- End Container fluid  -->
    
    ';
    ?>

</div>
