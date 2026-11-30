<?php
// Helper to check current status values in DB
header("Content-Type: application/json; charset=utf-8");

$dbHost = "localhost";
$dbUser = "root";
$dbPass = "";
$dbName = "visitor_db";

$conn = new mysqli($dbHost, $dbUser, $dbPass, $dbName);
if ($conn->connect_error) {
    echo json_encode(["error" => "Koneksi database gagal: " . $conn->connect_error]);
    exit;
}

// Get unique status values
$result = $conn->query("SELECT DISTINCT status, COUNT(*) as count FROM visitors GROUP BY status ORDER BY count DESC");
$statuses = [];
while ($row = $result->fetch_assoc()) {
    $statuses[] = $row;
}

echo json_encode(["success" => true, "statuses" => $statuses]);
$conn->close();
