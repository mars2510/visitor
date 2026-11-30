<?php
// init_status.php - JALANKAN SEKALI UNTUK SET SEMUA STATUS KOSONG KE 'masuk'
header("Content-Type: application/json; charset=utf-8");

$dbHost = "localhost";
$dbUser = "root";
$dbPass = "";
$dbName = "visitor_db";

$conn = new mysqli($dbHost, $dbUser, $dbPass, $dbName);
if ($conn->connect_error) {
    echo json_encode(["status" => "error", "message" => "Koneksi database gagal"]);
    exit;
}

// Update semua status NULL atau kosong ke 'masuk'
$query = "UPDATE visitors SET status = 'masuk' WHERE status IS NULL OR status = ''";
if ($conn->query($query)) {
    $affected = $conn->affected_rows;
    echo json_encode(["status" => "success", "message" => "Updated $affected rows to status='masuk'"]);
} else {
    echo json_encode(["status" => "error", "message" => $conn->error]);
}

$conn->close();
