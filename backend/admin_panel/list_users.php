<?php
ob_start();
error_reporting(E_ALL);
ini_set('display_errors', 1);

require_once __DIR__ . '/Configs.php';

use Parse\ParseUser;
use Parse\ParseQuery;
use Parse\ParseException;

echo "<h1>Parse Server Registered Users</h1>";

try {
    $query = ParseUser::query();
    $query->limit(100);
    $users = $query->find(true); // useMasterKey = true

    if (empty($users)) {
        echo "No users registered in the database yet.<br>";
    } else {
        echo "<table border='1' cellpadding='10'>";
        echo "<tr><th>ObjectID</th><th>Username</th><th>Email</th><th>Created At</th></tr>";
        foreach ($users as $user) {
            echo "<tr>";
            echo "<td>" . htmlspecialchars($user->getObjectId()) . "</td>";
            echo "<td>" . htmlspecialchars($user->getUsername()) . "</td>";
            echo "<td>" . htmlspecialchars($user->getEmail()) . "</td>";
            echo "<td>" . htmlspecialchars(date_format($user->getCreatedAt(), "Y-m-d H:i:s")) . "</td>";
            echo "</tr>";
        }
        echo "</table>";
    }
} catch (ParseException $e) {
    echo "Parse Exception occurred: " . $e->getMessage() . " (Code: " . $e->getCode() . ")<br>";
} catch (Exception $e) {
    echo "Exception occurred: " . $e->getMessage() . "<br>";
}
