-- Init database status values to match 5 new statuses
-- Run this after deploying update_status.php with new action mappings

-- Set all NULL or empty status to 'masuk' (initial state)
UPDATE visitors SET status = 'masuk' WHERE status IS NULL OR status = '';

-- If you have old status names, convert them:
-- UPDATE visitors SET status = 'dalam kunjungan' WHERE status IN ('Dalam Kunjungan', 'dalam kunjungan');
-- UPDATE visitors SET status = 'data ditolak' WHERE status IN ('Ditolak', 'ditolak', 'Data Ditolak');
-- UPDATE visitors SET status = 'dalam tujuan' WHERE status IN ('Dalam Pos Tujuan', 'Dalam Tujuan');
-- UPDATE visitors SET status = 'tujuan ditolak' WHERE status IN ('Tujuan Ditolak', 'tujuan ditolak');
-- UPDATE visitors SET status = 'selesai' WHERE status IN ('Selesai', 'selesai');

-- Verify: check all unique status values
SELECT DISTINCT status FROM visitors ORDER BY status;
