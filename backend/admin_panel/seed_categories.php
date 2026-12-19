<?php
ob_start();
error_reporting(E_ALL);
ini_set('display_errors', 1);

require_once __DIR__ . '/Configs.php';

use Parse\ParseObject;
use Parse\ParseQuery;
use Parse\ParseFile;
use Parse\ParseException;

echo "<h1>Parse Server Category Seeder</h1>";

$categories = [
    ["name" => "Dance", "code" => "DNC", "file" => "ic_cat_dance.svg"],
    ["name" => "Art", "code" => "ART", "file" => "ic_cat_art.svg"],
    ["name" => "Jokes", "code" => "JKS", "file" => "ic_cat_jokes.svg"],
    ["name" => "Sport", "code" => "SPT", "file" => "ic_cat_sport.svg"],
    ["name" => "Logic", "code" => "LGC", "file" => "ic_cat_logic.svg"],
    ["name" => "Fun", "code" => "FUN", "file" => "ic_cat_fun.svg"],
    ["name" => "Cook", "code" => "COK", "file" => "ic_cat_cook.svg"],
    ["name" => "Sing", "code" => "SNG", "file" => "ic_cat_sing.svg"],
    ["name" => "Inventive", "code" => "INV", "file" => "ic_cat_inventive.svg"],
    ["name" => "Family", "code" => "FAM", "file" => "ic_cat_family.svg"]
];

$svgDir = __DIR__ . '/../default_app_categories_files/';

try {
    foreach ($categories as $cat) {
        $query = new ParseQuery("Category");
        $query->equalTo("code", $cat["code"]);
        $count = $query->count(true);

        if ($count > 0) {
            echo "Category '{$cat['name']}' ({$cat['code']}) already exists in database.<br>";
            continue;
        }

        $filePath = realpath($svgDir . $cat["file"]);
        if (!$filePath || !file_exists($filePath)) {
            echo "Error: SVG file not found at $svgDir{$cat['file']}<br>";
            continue;
        }

        $newCategory = ParseObject::create("Category");
        $newCategory->set("name", $cat["name"]);
        $newCategory->set("code", $cat["code"]);
        
        // Upload the SVG file to Parse Server
        $parseFile = ParseFile::createFromFile($filePath, $cat["file"]);
        $newCategory->set("image", $parseFile);

        $newCategory->save(true); // useMasterKey = true
        echo "Successfully seeded category '{$cat['name']}' ({$cat['code']}).<br>";
    }
    echo "<h2>Seeding complete! All default categories are now in the Parse database.</h2>";
} catch (ParseException $e) {
    echo "Parse Exception occurred: " . $e->getMessage() . " (Code: " . $e->getCode() . ")<br>";
} catch (Exception $e) {
    echo "Exception occurred: " . $e->getMessage() . "<br>";
}
