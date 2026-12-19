<?php
require 'Configs.php';
use Parse\ParseObject;
try {
    $obj = ParseObject::create("Category");
    $obj->set("name", "TestCategory");
    $obj->set("code", "TST");
    $obj->save(true);
    echo "Saved successfully with ID: " . $obj->getObjectId() . "\n";
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
