<?php
require 'Configs.php';
use Parse\ParseQuery;
try {
    $q = new ParseQuery("Category");
    $res = $q->find(true);
    foreach($res as $r) {
        echo "Found: " . $r->get("name") . "\n";
    }
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
