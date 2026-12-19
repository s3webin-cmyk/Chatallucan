<?php

use Parse\ParseServerInfo;

echo '

<!-- loading modal -->
<div id="loadingModal" class="modal" aria-labelledby="myModalLabel" aria-hidden="true">
    <div class="modal-dialog" style="width:100px">
        <div class="modal-content" style="background:#242526;color:#fff;">
            <div class="modal-body" style="background:#242526;color:#fff;">
                <div class="text-center" style="background:#242526;color:#fff;">
                    <h2><i class="fa fa-spin fa-spinner" style="color:#fff;"></i>
                        <!-- <p id="loadingText"> Loading...</p> -->
                    </h2>
                    </div>
                </div><!-- end modal body -->
            </div>
        </div>
    </div><!-- ./ loading modal -->

';
?>

 <head>
    <!-- Toastr CSS (local) -->
    <link href="../assets/dashboard/css/lib/toastr/toastr.min.css" rel="stylesheet">
    <!-- Bootstrap CSS (CDN) -->
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@4.6.2/dist/css/bootstrap.min.css" rel="stylesheet">
    <!-- SweetAlert CSS (local) -->
    <link href="../assets/dashboard/css/sweetalert2.css" rel="stylesheet">
    <link href="../assets/dashboard/css/sweetalert.css" rel="stylesheet">
</head> 

<!-- jQuery (CDN - primary) -->
<script src="https://ajax.googleapis.com/ajax/libs/jquery/1.11.1/jquery.min.js"></script>
<!-- Lightbox -->
<script src="https://cdnjs.cloudflare.com/ajax/libs/lightbox2/2.8.1/js/lightbox.min.js"></script>
<link href="https://cdnjs.cloudflare.com/ajax/libs/lightbox2/2.8.1/css/lightbox.min.css" rel="stylesheet">
<!-- Bootstrap JS + Popper (CDN) -->
<script src="https://cdn.jsdelivr.net/npm/popper.js@1.16.1/dist/umd/popper.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/bootstrap@4.6.2/dist/js/bootstrap.min.js"></script>
<!-- slimscrollbar scrollbar JavaScript -->
<script src="../assets/dashboard/js/jquery.slimscroll.js"></script>
<!--Menu sidebar -->
<script src="../assets/dashboard/js/sidebarmenu.js"></script>
<!--stickey kit -->
<script src="../assets/dashboard/js/lib/sticky-kit-master/dist/sticky-kit.min.js"></script>
<!--Custom JavaScript -->


<!-- Amchart -->
<script src="../assets/dashboard/js/lib/morris-chart/raphael-min.js"></script>
<script src="../assets/dashboard/js/lib/morris-chart/morris.js"></script>
<script src="../assets/dashboard/js/lib/morris-chart/dashboard1-init.js"></script>


<script src="../assets/dashboard/js/lib/calendar-2/moment.latest.min.js"></script>
<!-- scripit init-->
<script src="../assets/dashboard/js/lib/calendar-2/semantic.ui.min.js"></script>
<!-- scripit init-->
<script src="../assets/dashboard/js/lib/calendar-2/prism.min.js"></script>
<!-- scripit init-->
<script src="../assets/dashboard/js/lib/calendar-2/pignose.calendar.min.js"></script>
<!-- scripit init-->
<script src="../assets/dashboard/js/lib/calendar-2/pignose.init.js"></script>

<script src="../assets/dashboard/js/lib/owl-carousel/owl.carousel.min.js"></script>
<script src="../assets/dashboard/js/lib/owl-carousel/owl.carousel-init.js"></script>

<!-- scripit init-->

<script src="../assets/dashboard/js/scripts.js"></script>


<!--Datatables scriptes-->

<script src="../assets/dashboard/js/lib/datatables/datatables.min.js"></script>
<script src="../assets/dashboard/js/lib/datatables/cdn.datatables.net/buttons/1.2.2/js/dataTables.buttons.min.js"></script>
<script src="../assets/dashboard/js/lib/datatables/cdn.datatables.net/buttons/1.2.2/js/buttons.flash.min.js"></script>
<script src="../assets/dashboard/js/lib/datatables/cdnjs.cloudflare.com/ajax/libs/jszip/2.5.0/jszip.min.js"></script>
<script src="../assets/dashboard/js/lib/datatables/cdn.rawgit.com/bpampuch/pdfmake/0.1.18/build/pdfmake.min.js"></script>
<script src="../assets/dashboard/js/lib/datatables/cdn.rawgit.com/bpampuch/pdfmake/0.1.18/build/vfs_fonts.js"></script>
<script src="../assets/dashboard/js/lib/datatables/cdn.datatables.net/buttons/1.2.2/js/buttons.html5.min.js"></script>
<script src="../assets/dashboard/js/lib/datatables/cdn.datatables.net/buttons/1.2.2/js/buttons.print.min.js"></script>
<!--<script src="../assets/dashboard/js/lib/datatables/datatables-init.js"></script>-->
<script src="../assets/dashboard/js/custom/datatables-own-init.js"></script>

<!-- Form validation -->
<script src="../assets/dashboard/js/lib/form-validation/jquery.validate.min.js"></script>
<!--<script src="../assets/dashboard/js/lib/form-validation/jquery.validate-init.js"></script>-->
<script src="../assets/dashboard/js/custom/jquery.validate-own-init.js"></script>

<script src="../assets/dashboard/js/lib/sticky-kit-master/dist/sticky-kit.min.js"></script>

<script src="../assets/dashboard/js/lib/toastr/toastr.min.js"></script>
<!-- scripit init--> 
<script src="../assets/dashboard/js/lib/toastr/toastr.init.js"></script>

<script src="https://unpkg.com/sweetalert/dist/sweetalert.min.js"></script>

<!-- javascript functions -->
<script>
    // LOGOUT -----------------------------------
    function logOut() {
        // Show Loading modal
        // document.getElementById("loadingText").innerHTML = "Loging out...";
        // document.getElementById("loadingText").innerHTML = "";
        $('#loadingModal').modal('show');

        $.ajax({
            url:"../auth/logout.php",

            success:function(data) {
                var results = data;
                console.debug(results);

                window.location.href = "../index.php";

                // error
            }, error: function () {
                alert('Error!. Try again!');
            }
        });
    }

    function logIn() {
        // Show Loading modal
        // document.getElementById("loadingText").innerHTML = "Loging...";
        $('#loadingModal').modal('show');

        $.ajax({
            url:"../auth/logout.php",

            success:function(data) {
                var results = data;
                console.debug(results);

                window.location.href = "../index.php";

                // error
            }, error: function () {
                alert('Error!. Try again!');
            }
        });
    }

    // SHOW LOADING MODAL
    function showLoadingModal() {
        // Show loading modal
        document.getElementById("loadingText").innerHTML = "Please, wait...";
        $('#loadingModal').modal('show');
    }


    // SHOW LOADING MODAL (FOR EDIT PROFILE)
    function showLoadingForEditProfile() {
        // Show loading modal
        document.getElementById("loadingText").innerHTML = "Updating ...";
        $('#loadingModal').modal('show');


        setTimeout(function(){
            location.reload();
        }, 1000);
    }

    // SHOW LOADING MODAL (Add new School)
    function showLoadingForAddNewSchool() {
        // Show loading modal
        document.getElementById("loadingText").innerHTML = "Adding value ...";
        $('#loadingModal').modal('show');


        setTimeout(function(){
            location.reload();
        }, 3000);
    }

    function showToastTest() {
        toastr.success('This Is Success Message','Bottom Left',{
            "positionClass": "toast-bottom-left",
            timeOut: 5000,
            "closeButton": true,
            "debug": false,
            "newestOnTop": true,
            "progressBar": true,
            "preventDuplicates": true,
            "onclick": null,
            "showDuration": "300",
            "hideDuration": "1000",
            "extendedTimeOut": "1000",
            "showEasing": "swing",
            "hideEasing": "linear",
            "showMethod": "fadeIn",
            "hideMethod": "fadeOut",
            "tapToDismiss": false

        })
    }

</script>

<?php

try {
    $version = ParseServerInfo::getVersion();
} catch (Exception $e) {
    $version = 'N/A';
}

 echo '
    <div id="image-viewer">
      <span class="close">&times;</span>
      <center> 
        <img class="modal-content" id="full-image">
      </center>
    </div>
    
    
    <div id="video-player">
        <span class="close">&times;</span>
        <center> 
        <video height="600" controls autoplay loop id="video_ctrl">
            <source src="" type="video/mp4">
            Your browser does not support the video tag.
        </video>
      </center>
    </div>
 ';

?>

<script>
    function showImage(url) {
        document.querySelector("#full-image").setAttribute("src",url);
        document.querySelector('#image-viewer').style.display = "block";
    }
    
    function playVideo(url) {
        document.getElementById('video-player').style.display = "block";
        
        var video = document.getElementById('video_ctrl');
        video.src = url;
        video.play();
    }

    document.querySelector("#image-viewer .close").addEventListener("click", function(){
        document.querySelector('#image-viewer').style.display = "none";
    });
    
    document.querySelector("#video-player .close").addEventListener("click", function(){
        document.getElementById('video_ctrl').pause();
        document.querySelector('#video-player').style.display = "none"; 
    });

    // Global Preloader Failsafe
    setTimeout(function() {
        var loader = document.querySelector('.preloader');
        if (loader && loader.style.display !== 'none') {
            loader.style.transition = 'opacity 0.4s ease';
            loader.style.opacity = '0';
            setTimeout(function() {
                loader.style.display = 'none';
            }, 400);
        }
    }, 1200);
</script>












