<?php
// Migrate old status names to new 5-status format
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

// Mapping old → new status names
$migrations = [
    // Old format (CapitalCase) → new format (lowercase)
    'Selesai' => 'selesai',
    'Dalam Kunjungan' => 'dalam kunjungan',
    'Dalam Pos Tujuan' => 'dalam tujuan',
    'Ditolak' => 'data ditolak',
    'Tujuan Ditolak' => 'tujuan ditolak',
];

$results = [];
foreach ($migrations as $old => $new) {
    $query = "UPDATE visitors SET status = ? WHERE status = ?";
    $stmt = $conn->prepare($query);
    $stmt->bind_param("ss", $new, $old);
    $stmt->execute();
    $affected = $stmt->affected_rows;
    $results[] = ["from" => $old, "to" => $new, "affected_rows" => $affected];
    $stmt->close();
}

// Verify: show new status distribution
$result = $conn->query("SELECT DISTINCT status, COUNT(*) as count FROM visitors GROUP BY status ORDER BY count DESC");
$statuses = [];
while ($row = $result->fetch_assoc()) {
    $statuses[] = $row;
}

echo json_encode(["success" => true, "migrations" => $results, "final_statuses" => $statuses]);
$conn->close();
