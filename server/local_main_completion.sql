-- Additive local-test adapter table for early completion at Main Post.
-- Preserves existing visitor registration notes and visit records.

CREATE TABLE IF NOT EXISTS visitor_main_completion (
    visitor_id INT NOT NULL,
    pos_id INT NOT NULL,
    reason VARCHAR(500) NOT NULL,
    completed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (visitor_id),
    CONSTRAINT fk_local_main_completion_visitor
        FOREIGN KEY (visitor_id) REFERENCES visitors (id)
        ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
