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

require_once __DIR__ . '/local_destination_helpers.php';

try {
    $connection = localDbConnection();
    $today = (new DateTimeImmutable('now', new DateTimeZone('Asia/Jakarta')))
        ->format('Y-m-d');
    $statement = $connection->prepare(
        "SELECT * FROM visitors
         WHERE DATE(waktu_masuk) = ?
            OR DATE(waktu_keluar) = ?
            OR (status NOT IN ('selesai', 'data ditolak', 'tujuan ditolak')
                AND DATE(waktu_masuk) < ?)
         ORDER BY waktu_masuk DESC"
    );
    if (!$statement) {
        throw new RuntimeException('Gagal menyiapkan daftar pengunjung.');
    }
    $statement->bind_param('sss', $today, $today, $today);
    $statement->execute();
    $result = $statement->get_result();
    $visitors = [];
    while ($row = $result->fetch_assoc()) {
        $visitors[] = localVisitorPayload($connection, $row);
    }
    $statement->close();
    $connection->close();

    echo json_encode([
        'status' => 'success',
        'data' => $visitors,
        'total' => count($visitors),
        'tanggal' => $today,
    ]);
} catch (Throwable $error) {
    http_response_code(500);
    echo json_encode(['status' => 'error', 'message' => $error->getMessage()]);
}
