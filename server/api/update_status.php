<?php
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    exit;
}
if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    http_response_code(405);
    echo json_encode(['status' => 'error', 'message' => 'Method tidak diizinkan']);
    exit;
}

function localActionError(int $statusCode, string $message): void
{
    http_response_code($statusCode);
    echo json_encode(['status' => 'error', 'message' => $message]);
    exit;
}

$input = json_decode(file_get_contents('php://input'), true);
$barcode = trim((string) ($input['barcode'] ?? ''));
$action = trim((string) ($input['action'] ?? ''));
$posValue = trim((string) ($input['pos_id'] ?? ''));
$completionReason = trim((string) ($input['alasan_selesai'] ?? ''));
$destinationId = filter_var(
    $input['destination_id'] ?? null,
    FILTER_VALIDATE_INT,
    ['options' => ['min_range' => 1]]
);

$allowedActions = [
    'checkin_main',
    'tolak_main',
    'checkin_dest',
    'complete_dest',
    'checkout_main',
    'complete_main',
];
if ($barcode === '' || !in_array($action, $allowedActions, true)) {
    localActionError(400, 'Barcode atau action tidak valid');
}
if (in_array($action, ['checkin_dest', 'complete_dest'], true) &&
    (!$destinationId || $posValue === '')) {
    localActionError(400, 'destination_id dan pos_id wajib untuk aksi tujuan');
}
$reasonLength = function_exists('mb_strlen')
    ? mb_strlen($completionReason, 'UTF-8')
    : strlen($completionReason);
if ($action === 'complete_main' &&
    ($posValue === '' || $completionReason === '' || $reasonLength > 500)) {
    localActionError(400, 'pos_id dan alasan_selesai 1-500 karakter wajib diisi');
}

require_once __DIR__ . '/local_destination_helpers.php';

try {
    $connection = localDbConnection();
    $connection->begin_transaction();

    $statement = $connection->prepare(
        'SELECT id, status, barcode FROM visitors WHERE barcode = ? LIMIT 1 FOR UPDATE'
    );
    if (!$statement) {
        throw new RuntimeException('Gagal mencari kunjungan.');
    }
    $statement->bind_param('s', $barcode);
    $statement->execute();
    $visitor = $statement->get_result()->fetch_assoc();
    $statement->close();
    if (!$visitor) {
        throw new DomainException('Pengunjung tidak ditemukan');
    }

    $visitorId = (int) $visitor['id'];
    $currentStatus = strtolower(trim((string) $visitor['status']));
    if ($action === 'checkin_main' || $action === 'tolak_main') {
        if ($currentStatus !== 'masuk') {
            throw new DomainException('Status pengunjung tidak dapat diproses di Pos 1');
        }
        $newStatus = $action === 'checkin_main' ? 'dalam kunjungan' : 'data ditolak';
        if ($action === 'checkin_main') {
            $update = $connection->prepare(
                'UPDATE visitors SET status = ?, waktu_keluar = NULL WHERE id = ?'
            );
        } else {
            $update = $connection->prepare(
                'UPDATE visitors SET status = ? WHERE id = ?'
            );
        }
        $update->bind_param('si', $newStatus, $visitorId);
        $update->execute();
        $update->close();
    } elseif ($action === 'complete_main') {
        if ($currentStatus !== 'dalam kunjungan') {
            throw new DomainException('Kunjungan hanya dapat diselesaikan lebih awal dari Pos 1');
        }
        if (localPosId($connection, $posValue) !== 1) {
            throw new DomainException('Aksi ini hanya dapat dilakukan oleh Pos 1');
        }

        $active = $connection->prepare(
            "SELECT COUNT(*) FROM visitor_destination_progress
             WHERE visitor_id = ? AND status = 'dalam tujuan'"
        );
        $active->bind_param('i', $visitorId);
        $active->execute();
        $active->bind_result($activeDestinations);
        $active->fetch();
        $active->close();
        if ((int) $activeDestinations > 0) {
            throw new DomainException('Pengunjung masih berada di pos tujuan');
        }

        $completion = $connection->prepare(
            'INSERT INTO visitor_main_completion (visitor_id, pos_id, reason, completed_at)
             VALUES (?, 1, ?, NOW())'
        );
        $completion->bind_param('is', $visitorId, $completionReason);
        $completion->execute();
        $completion->close();

        $newStatus = 'selesai';
        $update = $connection->prepare(
            'UPDATE visitors SET status = ?, waktu_keluar = NOW() WHERE id = ?'
        );
        $update->bind_param('si', $newStatus, $visitorId);
        $update->execute();
        $update->close();
    } elseif ($action === 'checkout_main') {
        if ($currentStatus !== 'dalam kunjungan') {
            throw new DomainException('Pengunjung belum dapat keluar dari Pos 1');
        }
        $pending = $connection->prepare(
            "SELECT COUNT(*) FROM visitor_destination_progress
             WHERE visitor_id = ? AND status <> 'selesai'"
        );
        $pending->bind_param('i', $visitorId);
        $pending->execute();
        $pending->bind_result($remainingDestinations);
        $pending->fetch();
        $pending->close();
        if ((int) $remainingDestinations > 0) {
            throw new DomainException('Selesaikan semua tujuan sebelum keluar komplek');
        }

        $newStatus = 'selesai';
        $update = $connection->prepare(
            'UPDATE visitors SET status = ?, waktu_keluar = NOW() WHERE id = ?'
        );
        $update->bind_param('si', $newStatus, $visitorId);
        $update->execute();
        $update->close();
    } else {
        $posId = localPosId($connection, $posValue);
        if ($posId === null) {
            throw new DomainException('Pos security tidak ditemukan');
        }

        $destination = $connection->prepare(
            'SELECT pos_id, status FROM visitor_destination_progress
             WHERE id = ? AND visitor_id = ? LIMIT 1 FOR UPDATE'
        );
        $destination->bind_param('ii', $destinationId, $visitorId);
        $destination->execute();
        $destinationRow = $destination->get_result()->fetch_assoc();
        $destination->close();
        if (!$destinationRow) {
            throw new DomainException('Tujuan pengunjung tidak ditemukan');
        }
        if ((int) $destinationRow['pos_id'] !== $posId) {
            throw new DomainException('Barcode ini bukan tujuan untuk pos security');
        }

        if ($action === 'checkin_dest') {
            if (!in_array($currentStatus, ['dalam kunjungan', 'dalam tujuan'], true) ||
                !in_array($destinationRow['status'], ['menunggu', 'selesai'], true)) {
                throw new DomainException('Tujuan ini tidak dapat dimulai pada status sekarang');
            }
            $updateDestination = $connection->prepare(
                "UPDATE visitor_destination_progress
                 SET status = 'dalam tujuan', checked_in_at = NOW(), completed_at = NULL
                 WHERE id = ? AND status = ?"
            );
            $previousDestinationStatus = $destinationRow['status'];
            $updateDestination->bind_param('is', $destinationId, $previousDestinationStatus);
            $updateDestination->execute();
            if ($updateDestination->affected_rows !== 1) {
                $updateDestination->close();
                throw new DomainException('Status tujuan telah berubah; muat ulang data');
            }
            $updateDestination->close();
            $newStatus = 'dalam tujuan';
        } else {
            if ($currentStatus !== 'dalam tujuan' ||
                $destinationRow['status'] !== 'dalam tujuan') {
                throw new DomainException('Tujuan ini tidak sedang aktif di pos');
            }
            $updateDestination = $connection->prepare(
                "UPDATE visitor_destination_progress
                 SET status = 'selesai', completed_at = NOW()
                 WHERE id = ? AND status = 'dalam tujuan'"
            );
            $updateDestination->bind_param('i', $destinationId);
            $updateDestination->execute();
            if ($updateDestination->affected_rows !== 1) {
                $updateDestination->close();
                throw new DomainException('Status tujuan telah berubah; muat ulang data');
            }
            $updateDestination->close();

            $active = $connection->prepare(
                "SELECT COUNT(*) FROM visitor_destination_progress
                 WHERE visitor_id = ? AND status = 'dalam tujuan'"
            );
            $active->bind_param('i', $visitorId);
            $active->execute();
            $active->bind_result($activeDestinations);
            $active->fetch();
            $active->close();
            $newStatus = (int) $activeDestinations > 0
                ? 'dalam tujuan'
                : 'dalam kunjungan';
        }
        $updateVisitor = $connection->prepare(
            'UPDATE visitors SET status = ?, waktu_keluar = NULL WHERE id = ?'
        );
        $updateVisitor->bind_param('si', $newStatus, $visitorId);
        $updateVisitor->execute();
        $updateVisitor->close();
    }

    $connection->commit();
    $connection->close();
    echo json_encode([
        'status' => 'success',
        'message' => 'Berhasil',
        'new_status' => $newStatus,
        'visitor_id' => $visitorId,
    ]);
} catch (DomainException $error) {
    if (isset($connection) && $connection->ping()) {
        $connection->rollback();
        $connection->close();
    }
    localActionError(409, $error->getMessage());
} catch (Throwable $error) {
    if (isset($connection) && $connection->ping()) {
        $connection->rollback();
        $connection->close();
    }
    error_log('Local update_status failed: ' . $error->getMessage());
    localActionError(500, 'Gagal menyimpan perubahan status lokal');
}
