<?php
/**
 * =============================================================================
 * GET_POS_LIST.PHP - API untuk mengambil daftar semua pos tujuan
 * =============================================================================
 * 
 * LOKASI FILE: C:\xampp\htdocs\visitor\api\get_pos_list.php
 * 
 * FUNGSI:
 * - Mengambil semua data dari tabel pos_tujuan
 * - Digunakan untuk mapping dinamis pos di Flutter app
 * - Dipanggil sekali saat login untuk disimpan di SharedPreferences
 * 
 * METHOD: GET
 * 
 * RESPONSE FORMAT:
 * {
 *   "status": "success",
 *   "data": [
 *     {"id": 1, "kode": "A", "nama": "POS 1 - Utama"},
 *     {"id": 2, "kode": "B", "nama": "POS 2 - PT. Panata Jaya Mandiri"},
 *     ...
 *   ]
 * }
 * 
 * [GANTI UNTUK POSTGRESQL]
 * - Ubah mysqli ke psycopg2 (Python) atau PDO PostgreSQL (PHP)
 * 
 * =============================================================================
 */

header("Content-Type: application/json; charset=utf-8");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET");

$dbHost = "localhost";
$dbUser = "root";
$dbPass = "";
$dbName = "visitor_db";

$conn = new mysqli($dbHost, $dbUser, $dbPass, $dbName);
if ($conn->connect_error) {
    echo json_encode(["status" => "error", "message" => "Koneksi database gagal"]);
    exit;
}

// Query ambil semua pos, urutkan berdasarkan id
$result = $conn->query(
    "SELECT id, COALESCE(kode_pos, CHAR(64 + id)) AS kode, nama_pos
     FROM pos_tujuan WHERE status = 'aktif' ORDER BY id ASC"
);

$posList = [];
while ($row = $result->fetch_assoc()) {
    // Mapping: id 1 = A, id 2 = B, dst
    $posList[] = [
        "id" => (int)$row['id'],
        "kode" => $row['kode'],
        "nama" => $row['nama_pos']
    ];
}

echo json_encode([
    "status" => "success",
    "data" => $posList
]);

$conn->close();
