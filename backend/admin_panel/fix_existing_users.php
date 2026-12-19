<?php
require_once __DIR__ . '/Configs.php';
use Parse\ParseUser;
use Parse\ParseQuery;
use Parse\ParseException;

echo "<h1>Fixing Null Fields for Existing Users</h1>";

try {
    $query = ParseUser::query();
    $query->limit(1000);
    $users = $query->find(true); // useMasterKey = true

    foreach ($users as $user) {
        $username = $user->getUsername();
        $updated = false;
        
        if ($user->get('username') === null) {
            $user->set("points", 0);
            $updated = true;
        }
        if ($user->get('username') === null) {
            $user->set("pointsTotal", 0);
            $updated = true;
        }
        if ($user->get('username') === null) {
            $user->set("pointsAgency", 0);
            $updated = true;
        }
        if ($user->get('username') === null) {
            $user->set("pointsAgencyTotal", 0);
            $updated = true;
        }
        if ($user->get('username') === null) {
            $user->set("activationStatus", false);
            $updated = true;
        }
        if ($user->get('username') === null) {
            $user->set("accountDeleted", false);
            $updated = true;
        }

        if ($updated) {
            $user->save(true); // useMasterKey = true
            echo "Updated user: <b>$username</b> successfully.<br>";
        } else {
            echo "User: <b>$username</b> already has all fields set.<br>";
        }
    }
    echo "<h2>All users updated successfully!</h2>";
} catch (ParseException $e) {
    echo "Parse Exception occurred: " . $e->getMessage() . "<br>";
} catch (Exception $e) {
    echo "Exception occurred: " . $e->getMessage() . "<br>";
}
