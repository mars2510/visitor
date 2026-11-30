<?php

function localDbConnection(): mysqli
{
    $connection = new mysqli(
        getenv('VISITOR_DB_HOST') ?: 'localhost',
        getenv('VISITOR_DB_USER') ?: 'root',
        getenv('VISITOR_DB_PASS') ?: '',
        getenv('VISITOR_DB_NAME') ?: 'visitor_db'
    );
    if ($connection->connect_error) {
        throw new RuntimeException('Koneksi database lokal gagal.');
    }
    $connection->set_charset('utf8mb4');
    return $connection;
}

function localDestinationRows(mysqli $connection, int $visitorId): array
{
    $statement = $connection->prepare(
        'SELECT progress.id AS destination_id, progress.pos_id, pos.kode_pos AS pos_code,
                progress.pos, progress.bertemu, progress.bagian, progress.keperluan,
                progress.status, progress.checked_in_at, progress.completed_at
         FROM visitor_destination_progress AS progress
         LEFT JOIN pos_tujuan AS pos ON pos.id = progress.pos_id
         WHERE progress.visitor_id = ?
         ORDER BY progress.destination_index, progress.id'
    );
    if (!$statement) {
        throw new RuntimeException('Gagal menyiapkan query tujuan: ' . $connection->error);
    }

    $statement->bind_param('i', $visitorId);
    if (!$statement->execute()) {
        throw new RuntimeException('Gagal membaca progres tujuan: ' . $statement->error);
    }

    $result = $statement->get_result();
    $destinations = [];
    while ($row = $result->fetch_assoc()) {
        $destinations[] = [
            'id' => (int) $row['destination_id'],
            'pos_id' => $row['pos_id'] !== null ? (int) $row['pos_id'] : null,
            'pos_code' => $row['pos_code'],
            'pos' => $row['pos'] ?? '',
            'bertemu_dengan' => $row['bertemu'],
            'bagian' => $row['bagian'],
            'keperluan' => $row['keperluan'],
            'status' => $row['status'],
            'checked_in_at' => $row['checked_in_at'],
            'completed_at' => $row['completed_at'],
        ];
    }
    $statement->close();

    return $destinations;
}

function localPosId(mysqli $connection, string $value): ?int
{
    $value = trim($value);
    if ($value === '') {
        return null;
    }

    if (ctype_digit($value)) {
        $statement = $connection->prepare('SELECT id FROM pos_tujuan WHERE id = ?');
        $id = (int) $value;
        $statement->bind_param('i', $id);
    } elseif (preg_match('/^[A-Za-z]$/', $value)) {
        $statement = $connection->prepare(
            'SELECT id FROM pos_tujuan WHERE kode_pos = ? OR id = ? LIMIT 1'
        );
        $code = strtoupper($value);
        $id = ord($code) - ord('A') + 1;
        $statement->bind_param('si', $code, $id);
    } else {
        $statement = $connection->prepare(
            'SELECT id FROM pos_tujuan WHERE kode_pos = ? OR nama_pos = ? LIMIT 1'
        );
        $statement->bind_param('ss', $value, $value);
    }

    if (!$statement || !$statement->execute()) {
        if ($statement) {
            $statement->close();
        }
        return null;
    }

    $statement->bind_result($posId);
    $found = $statement->fetch();
    $statement->close();
    return $found ? (int) $posId : null;
}

function localVisitorPayload(mysqli $connection, array $row): array
{
    $destinations = localDestinationRows($connection, (int) $row['id']);
    $completionReason = null;
    $completionStatement = $connection->prepare(
        'SELECT reason FROM visitor_main_completion WHERE visitor_id = ? LIMIT 1'
    );
    if (!$completionStatement) {
        throw new RuntimeException('Gagal menyiapkan alasan penyelesaian kunjungan.');
    }
    $visitorId = (int) $row['id'];
    $completionStatement->bind_param('i', $visitorId);
    if (!$completionStatement->execute()) {
        throw new RuntimeException('Gagal membaca alasan penyelesaian kunjungan.');
    }
    $completionStatement->bind_result($completionReason);
    $completionStatement->fetch();
    $completionStatement->close();
    $legacyGoals = [];
    if ($destinations) {
        $legacyGoals = array_map(
            static fn(array $destination): string => $destination['pos'],
            $destinations
        );
    } elseif (!empty($row['tujuan'])) {
        $decoded = json_decode((string) $row['tujuan'], true);
        $legacyGoals = is_array($decoded) ? $decoded : [(string) $row['tujuan']];
    }

    return [
        'id' => (int) $row['id'],
        'nama' => $row['nama'] ?? '',
        'nama_lainnya' => $row['nama_lainnya'] ?? null,
        'telepon' => $row['nomor_telepon'] ?? null,
        'nomor_telepon' => $row['nomor_telepon'] ?? null,
        'status_kunjungan' => $row['status_kunjungan'] ?? 'Tamu Umum',
        'status' => $row['status'] ?? 'masuk',
        'barcode' => $row['barcode'] ?? '',
        'waktu_masuk' => $row['waktu_masuk'] ?? null,
        'waktu_keluar' => $row['waktu_keluar'] ?? null,
        'jenis_kendaraan' => $row['jenis_kendaraan'] ?? null,
        'nomor_kendaraan' => $row['nomor_kendaraan'] ?? null,
        'alamat_pt' => $row['alamat_pt'] ?? null,
        'jumlah_pengunjung' => (int) ($row['jumlah_pengunjung'] ?? 1),
        'keterangan' => $row['keterangan'] ?? null,
        'alasan_selesai' => $completionReason,
        'tujuan' => $legacyGoals,
        'destinations' => $destinations,
    ];
}
