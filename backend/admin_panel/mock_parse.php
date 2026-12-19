<?php
/**
 * Mock Parse API Server
 * Bypasses remote Parse Server dependency and serves realistic mock data locally.
 */

header('Content-Type: application/json');

// Get request method and path info
$method = $_SERVER['REQUEST_METHOD'];
$path = isset($_SERVER['PATH_INFO']) ? $_SERVER['PATH_INFO'] : '';

if (empty($path)) {
    $requestUri = $_SERVER['REQUEST_URI'];
    $scriptName = $_SERVER['SCRIPT_NAME'];
    if (strpos($requestUri, $scriptName) === 0) {
        $path = substr($requestUri, strlen($scriptName));
    }
}
$path = rtrim($path, '/');

// Helpers for mock dates
$mockDate = "2026-05-25T00:00:00.000Z";

// Mock User Object
$adminUser = [
    "objectId" => "mockAdminId",
    "username" => "admin",
    "name" => "LiveStreaming Admin",
    "role" => "admin",
    "gender" => "MAL",
    "emailVerified" => true,
    "isViewer" => false,
    "sessionToken" => "mockSessionToken123456",
    "createdAt" => $mockDate,
    "updatedAt" => $mockDate
];

$normalUsers = [
    [
        "objectId" => "user1",
        "username" => "jane_doe",
        "name" => "Jane Doe",
        "email" => "jane@example.com",
        "role" => "user",
        "gender" => "FML",
        "emailVerified" => true,
        "isViewer" => true,
        "createdAt" => $mockDate,
        "updatedAt" => $mockDate
    ],
    [
        "objectId" => "user2",
        "username" => "alex_smith",
        "name" => "Alex Smith",
        "email" => "alex@example.com",
        "role" => "user",
        "gender" => "MAL",
        "emailVerified" => false,
        "isViewer" => false,
        "createdAt" => $mockDate,
        "updatedAt" => $mockDate
    ]
];

// Combine for user queries
$allUsers = array_merge([$adminUser], $normalUsers);

// Handle Routing
if ($path === '/login') {
    // Return successful login for ANY username/password
    echo json_encode($adminUser);
    exit;
}

if ($path === '/users/me') {
    echo json_encode($adminUser);
    exit;
}

// Check if count query is requested (e.g. limit=0, count=1)
$isCountQuery = (isset($_GET['count']) && $_GET['count'] == 1);

// Route Classes
if (preg_match('#^/classes/([^/]+)$#', $path, $matches)) {
    $className = $matches[1];
    
    switch ($className) {
        case '_User':
            $results = $allUsers;
            break;
            
        case '_Installation':
            $results = [
                [
                    "objectId" => "inst1",
                    "deviceType" => "android",
                    "localeIdentifier" => "en_US",
                    "timeZone" => "America/New_York",
                    "pushType" => "gcm",
                    "appVersion" => "1.1.3",
                    "createdAt" => $mockDate
                ],
                [
                    "objectId" => "inst2",
                    "deviceType" => "ios",
                    "localeIdentifier" => "fr_FR",
                    "timeZone" => "Europe/Paris",
                    "pushType" => "apns",
                    "appVersion" => "1.1.3",
                    "createdAt" => $mockDate
                ]
            ];
            break;
            
        case 'Category':
            $results = [
                [
                    "objectId" => "cat1",
                    "name" => "Dance & Music",
                    "createdAt" => $mockDate
                ],
                [
                    "objectId" => "cat2",
                    "name" => "Gaming Stream",
                    "createdAt" => $mockDate
                ],
                [
                    "objectId" => "cat3",
                    "name" => "Chit Chat",
                    "createdAt" => $mockDate
                ]
            ];
            break;
            
        case 'Payments':
            $results = [
                [
                    "objectId" => "pay1",
                    "amount" => 49.99,
                    "currency" => "USD",
                    "method" => "Stripe",
                    "name" => "Jane Doe",
                    "createdAt" => $mockDate
                ],
                [
                    "objectId" => "pay2",
                    "amount" => 19.99,
                    "currency" => "USD",
                    "method" => "PayPal",
                    "name" => "Alex Smith",
                    "createdAt" => $mockDate
                ]
            ];
            break;
            
        case 'Withdrawal':
            $results = [
                [
                    "objectId" => "with1",
                    "amount" => 100.00,
                    "method" => "PayPal",
                    "status" => "pending",
                    "name" => "Jane Doe",
                    "createdAt" => $mockDate
                ]
            ];
            break;
            
        case 'Report':
            $results = [
                [
                    "objectId" => "rep1",
                    "reason" => "Spamming in chat",
                    "reporter" => "Alex Smith",
                    "reportedUser" => "Jane Doe",
                    "status" => "pending",
                    "createdAt" => $mockDate
                ]
            ];
            break;

        case 'Follow':
        case 'Message':
        case 'Video':
        case 'Streaming':
        case 'Challenge':
        case 'Stories':
        case 'Picture':
        default:
            $results = [];
            break;
    }
    
    if ($isCountQuery) {
        echo json_encode([
            "results" => [],
            "count" => count($results)
        ]);
    } else {
        echo json_encode(["results" => $results]);
    }
    exit;
}

// Catch-all response for creations or updates
if ($method === 'POST') {
    echo json_encode([
        "objectId" => "mockObject" . rand(1000, 9999),
        "createdAt" => $mockDate
    ]);
    exit;
}

if ($method === 'PUT') {
    echo json_encode([
        "updatedAt" => $mockDate
    ]);
    exit;
}

if ($method === 'DELETE') {
    echo json_encode([]);
    exit;
}

// Default Fallback
echo json_encode(["results" => []]);
