-- Additive local-test adapter schema for independent status per destination.
-- Safe to re-run: existing visitor and destination records are preserved.

CREATE TABLE IF NOT EXISTS visitor_destination_progress (
    id INT NOT NULL AUTO_INCREMENT,
    visitor_id INT NOT NULL,
    destination_index INT NOT NULL,
    pos_id INT NULL,
    pos MEDIUMTEXT NULL,
    bertemu MEDIUMTEXT NULL,
    bagian MEDIUMTEXT NULL,
    keperluan MEDIUMTEXT NULL,
    status VARCHAR(32) NOT NULL DEFAULT 'menunggu',
    checked_in_at DATETIME NULL,
    completed_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_local_destination_order (visitor_id, destination_index),
    KEY idx_local_destination_visitor_status (visitor_id, status),
    KEY idx_local_destination_pos_status (pos_id, status),
    CONSTRAINT fk_local_destination_visitor
        FOREIGN KEY (visitor_id) REFERENCES visitors (id)
        ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT IGNORE INTO visitor_destination_progress
    (visitor_id, destination_index, pos_id, pos, bertemu, bagian, keperluan, status)
SELECT
    ranked.visitor_id,
    ranked.destination_index,
    pos.id,
    ranked.pos,
    ranked.bertemu,
    ranked.bagian,
    ranked.keperluan,
    CASE
        WHEN visitors.status = 'selesai' THEN 'selesai'
        WHEN visitors.status = 'dalam tujuan'
            AND ranked.destination_index = 1 THEN 'dalam tujuan'
        ELSE 'menunggu'
    END
FROM (
    SELECT
        visitor_id,
        pos,
        bertemu,
        bagian,
        keperluan,
        ROW_NUMBER() OVER (
            PARTITION BY visitor_id
            ORDER BY created_at, pos, bertemu, bagian, keperluan
        ) AS destination_index
    FROM visitor_tujuan_detail
) AS ranked
JOIN visitors ON visitors.id = ranked.visitor_id
LEFT JOIN pos_tujuan AS pos ON pos.nama_pos = ranked.pos;
