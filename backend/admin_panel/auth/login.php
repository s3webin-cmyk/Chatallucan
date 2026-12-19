<?php
include_once '../Configs.php';

use Parse\ParseUser;
use Parse\ParseException;

$success = false;
$currUser = ParseUser::getCurrentUser();
if ($currUser) {
    try {
        $role = strtolower((string)$currUser->get('role'));
        // Allow access if role is 'admin' (case-insensitive) or not yet set
        if ($role === 'admin' || $role === '') {
            header('Location: ../dashboard/panel.php');
            exit;
        } else {
            header('Location: ../auth/logout.php');
            exit;
        }
    } catch (Exception $e) {
    }
}


// LOGIN ------------------------------------------
if(isset($_POST['username']) && isset($_POST['password'])) {

    $username = $_POST['username'];
    $password = $_POST['password'];


    try {
        $user = ParseUser::logIn($username, $password);

        // Use $user directly — getCurrentUser() may not be set within same request
        $role = strtolower((string)($user ? $user->get('role') : ''));
        // Allow access if role is 'admin' (case-insensitive) or not explicitly set
        if ($role === 'admin' || $role === '') {
            header('Location: ../dashboard/panel.php');
            exit;
        } else {
            ParseUser::logOut();
            showSweetAlert("Access Denied", "You do not have admin privileges to access this dashboard.", "error");
        }

        $success = true;

        /*echo '
            <div class="text-center">
                <div class="alert alert-success">
                    You have successfully logged in. <br>
                    Please wait...
                </div>
            </div>
        ';*/
        

        // error
    } catch (ParseException $error) {

        $e = $error->getMessage();
        showSweetAlert("Login Error", $e, "error");

    } catch (Exception $ex) {
        showSweetAlert("Error", $ex->getMessage() ?: get_class($ex), "error");
    }
}

?>
<!-- header -->

<head>
    <title>Challenge Dashboard - Login</title>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <link rel="icon" type="image/png" sizes="16x16" href="../assets/dashboard/images/favicon.png">

    <!-- Bootstrap 4 CDN -->
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap@4.6.2/dist/css/bootstrap.min.css">
    <!-- Font Awesome (local) -->
    <link rel="stylesheet" type="text/css" href="../assets/login/fonts/font-awesome-4.7.0/css/font-awesome.min.css">
    <!-- Animate.css CDN -->
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/animate.css/4.1.1/animate.min.css">
    <!-- Hamburgers CDN -->
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/hamburgers/1.2.1/hamburgers.min.css">
    <!-- Select2 CDN -->
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/select2@4.1.0-rc.0/dist/css/select2.min.css">
    <!-- SweetAlert2 CDN -->
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/sweetalert2@11/dist/sweetalert2.min.css">
    <!-- Login page styles (local) -->
    <link rel="stylesheet" type="text/css" href="../assets/login/css/util.css">
    <link rel="stylesheet" type="text/css" href="../assets/login/css/main.css">
</head>

<body>

<div class="limiter">
    <div class="container-login100">
        <div class="wrap-login100">
            
            <form method="post" class="login100-form validate-form">
                <div class="login100-pic js-tilt" data-tilt>
                    <img src="../media/logo.png" alt="IMG">
                </div>
                
				<span class="login100-form-title">Welcome to dashboard</span>

                <div class="wrap-input100 validate-input" data-validate = "Email empty">
                    <input class="input100" type="text" name="username" placeholder="Admin username">
                    <span class="focus-input100"></span>
                    <span class="symbol-input100">
							<i class="fa fa-user" aria-hidden="true"></i>
						</span>
                </div>

                <div class="wrap-input100 validate-input" data-validate = "Password empty">
                    <input class="input100" type="password" name="password" placeholder="Admin Password">
                    <span class="focus-input100"></span>
                    <span class="symbol-input100">
							<i class="fa fa-lock" aria-hidden="true"></i>
						</span>
                </div>

                <div class="container-login100-form-btn">
                    <?php if($success){
                        echo '<button disabled class="login100-form-btn"><i class="fa fa-spin fa-spinner" style="color:#fff;"></i></button>';
                    }else {
                        echo '<button class="login100-form-btn">Login</button>';
                    }?>    
                </div>

                <div class="text-center p-t-12">
						<span class="txt1">Forgot</span>
                    <a class="txt2" href="recover.php">Username or password?</a>
                </div>

                <div class="text-center p-t-136">

                </div>
            </form>
        </div>
    </div>
</div>

<?php

function showSweetAlert($title, $explain, $type)
{
    echo '<script type="text/javascript">
    setTimeout(function () { swal("'.$title.'","'.$explain.'","'.$type.'");
    }, 1000);</script>';
}
?>

<!-- jQuery CDN -->
<script src="https://code.jquery.com/jquery-3.6.4.min.js"></script>
<!-- Popper + Bootstrap 4 CDN -->
<script src="https://cdn.jsdelivr.net/npm/popper.js@1.16.1/dist/umd/popper.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/bootstrap@4.6.2/dist/js/bootstrap.min.js"></script>
<!-- Select2 CDN -->
<script src="https://cdn.jsdelivr.net/npm/select2@4.1.0-rc.0/dist/js/select2.min.js"></script>
<!-- Tilt.js CDN -->
<script src="https://cdnjs.cloudflare.com/ajax/libs/tilt.js/1.2.1/tilt.jquery.min.js"></script>
<script>
    $('.js-tilt').tilt({ scale: 1.1 })
</script>
<!-- Login page JS (local) -->
<script src="../assets/login/js/main.js"></script>
<!-- SweetAlert CDN -->
<script src="https://cdn.jsdelivr.net/npm/sweetalert2@11/dist/sweetalert2.min.js"></script>
<script src="https://unpkg.com/sweetalert/dist/sweetalert.min.js"></script>

</body>
