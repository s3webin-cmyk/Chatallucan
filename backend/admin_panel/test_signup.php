<?php
ob_start();
error_reporting(E_ALL);
ini_set('display_errors', 1);

require_once __DIR__ . '/Configs.php';

use Parse\ParseUser;
use Parse\ParseException;

echo "<h1>Testing Parse User Registration</h1>";

try {
    $user = new ParseUser();
    $user->setUsername("john_doe_test");
    $user->setPassword("password12345");
    $user->setEmail("john_test@gmail.com");

    // Set custom fields similar to the mobile app
    $user->set("name", "John Doe");
    $user->set("first_name", "John");
    $user->set("last_name", "Doe");
    $user->set("gender", "MAL");
    $user->set("photo_verified", true);
    $user->set("isViewer", true);
    $user->set("role", "user");
    $user->set("points", 0);

    echo "Attempting to signUp()...<br>";
    $user->signUp();
    echo "<h2>Successfully registered user! Object ID: " . $user->getObjectId() . "</h2>";

    // Clean up test user
    $user->destroy(true);
    echo "Cleaned up test user successfully.";

} catch (ParseException $e) {
    echo "<h2>Parse Server Rejected Registration!</h2>";
    echo "<b>Error Code</b>: " . $e->getCode() . "<br>";
    echo "<b>Error Message</b>: " . $e->getMessage() . "<br>";
} catch (Exception $e) {
    echo "General Exception: " . $e->getMessage() . "<br>";
}
