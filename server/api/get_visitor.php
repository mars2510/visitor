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

$barcode = trim((string) ($_GET['barcode'] ?? ''));
if ($barcode === '') {
    http_response_code(400);
    echo json_encode(['status' => 'error', 'message' => 'Barcode kosong']);
    exit;
}

require_once __DIR__ . '/local_destination_helpers.php';

try {
    $connection = localDbConnection();
    $statement = $connection->prepare('SELECT * FROM visitors WHERE barcode = ? LIMIT 1');
    if (!$statement) {
        throw new RuntimeException('Gagal menyiapkan pencarian pengunjung.');
    }
    $statement->bind_param('s', $barcode);
    $statement->execute();
    $row = $statement->get_result()->fetch_assoc();
    $statement->close();

    if (!$row) {
        http_response_code(404);
        echo json_encode(['status' => 'error', 'message' => 'Pengunjung tidak ditemukan']);
    } else {
        echo json_encode([
            'status' => 'success',
            'data' => localVisitorPayload($connection, $row),
        ]);
    }
    $connection->close();
} catch (Throwable $error) {
    http_response_code(500);
    echo json_encode(['status' => 'error', 'message' => $error->getMessage()]);
}
