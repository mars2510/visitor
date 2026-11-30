<?php
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    exit;
}
if ($_SERVER['REQUEST_METHOD'] !== 'GET') {
    http_response_code(405);
    echo json_encode(['status' => 'error', 'message' => 'Method tidak diizinkan']);
    exit;
}

$visitorId = filter_input(INPUT_GET, 'id', FILTER_VALIDATE_INT);
if (!$visitorId || $visitorId < 1) {
    http_response_code(400);
    echo json_encode(['status' => 'error', 'message' => 'ID visitor tidak valid']);
    exit;
}

require_once __DIR__ . '/local_destination_helpers.php';

try {
    $connection = localDbConnection();
    $destinations = localDestinationRows($connection, $visitorId);
    $connection->close();
    echo json_encode(['status' => 'success', 'data' => $destinations]);
} catch (Throwable $error) {
    http_response_code(500);
    echo json_encode(['status' => 'error', 'message' => $error->getMessage()]);
}
