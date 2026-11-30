<?php
require_once __DIR__ . '/local_destination_helpers.php';
/**
 * =============================================================================
 * VALIDATE.PHP - API untuk autentikasi login user
 * =============================================================================
 * 
 * LOKASI FILE: C:\xampp\htdocs\visitor\api\validate.php
 * 
 * FUNGSI:
 * - Memvalidasi username dan password user
 * - Mengembalikan data user jika login berhasil
 * - Mendukung password plain text dan hashed (bcrypt)
 * 
 * METHOD: POST
 * BODY (JSON):
 * {
 *   "username": "userA",
 *   "password": "password123"
 * }
 * 
 * RESPONSE FORMAT (success):
 * {
 *   "status": "success",
 *   "user": {
 *     "id": 1,
 *     "username": "userA",
 *     "pos": "userA",
 *     "role": "admin"
 *   }
 * }
 * 
 * FIELD PENTING:
 * - pos: Kode pos user (userA = pos utama, userB/userC = pos tujuan)
 *   Digunakan untuk menentukan logika di Flutter app
 * - role: Level akses user (admin/operator)
 * 
 * TABEL TERKAIT:
 * - users (id, username, password, pos, role)
 * 
 * [GANTI UNTUK POSTGRESQL]
 * - Ubah mysqli ke psycopg2 (Python) atau PDO PostgreSQL (PHP)
 * - Query sudah compatible dengan PostgreSQL
 * 
 * =============================================================================
 */

// ============================================================================
// HEADER - Konfigurasi response dan CORS
// ============================================================================
header("Content-Type: application/json; charset=utf-8");
header("Access-Control-Allow-Origin: *");         // Izinkan akses dari semua domain
header("Access-Control-Allow-Methods: POST");      // Hanya menerima POST
header("Access-Control-Allow-Headers: Content-Type");

// ============================================================================
// PARSE INPUT JSON
// Membaca body request sebagai JSON
// ============================================================================
$input = json_decode(file_get_contents("php://input"), true);
$username = trim($input['username'] ?? '');
$password = trim($input['password'] ?? '');

// ============================================================================
// VALIDASI INPUT
// Pastikan username dan password tidak kosong
// ============================================================================
if ($username === '' || $password === '') {
    echo json_encode(["status" => "error", "message" => "Username dan password wajib diisi"]);
    exit;
}

// ============================================================================
// KONFIGURASI DATABASE
// [GANTI UNTUK POSTGRESQL]
// Python: conn = psycopg2.connect(host="localhost", dbname="visitor_db", user="postgres", password="xxx")
// ============================================================================
$dbHost = "localhost";
$dbUser = "root";
$dbPass = "";
$dbName = "visitor_db";

// ============================================================================
// KONEKSI DATABASE
// [GANTI UNTUK POSTGRESQL]
// PHP: $conn = pg_connect("host=$dbHost dbname=$dbName user=$dbUser password=$dbPass");
// Python: Gunakan psycopg2 atau SQLAlchemy
// ============================================================================
$conn = new mysqli($dbHost, $dbUser, $dbPass, $dbName);
if ($conn->connect_error) {
    echo json_encode(["status" => "error", "message" => "Koneksi database gagal"]);
    exit;
}

// ============================================================================
// QUERY: Cari user berdasarkan username
// 
// [GANTI UNTUK POSTGRESQL]
// - Query sudah compatible
// - bind_param -> gunakan parameterized query psycopg2
// 
// Python example:
// cursor.execute("SELECT id, username, password, pos, role FROM users WHERE username = %s LIMIT 1", (username,))
// ============================================================================
$stmt = $conn->prepare("SELECT id, username, password, pos, role FROM users WHERE username = ? LIMIT 1");
$stmt->bind_param("s", $username);
$stmt->execute();
$result = $stmt->get_result();

// ============================================================================
// PROSES HASIL QUERY
// ============================================================================
if ($row = $result->fetch_assoc()) {
    $dbPassword = $row['password'];
    $ok = false;
    
    // ------------------------------------------------------------------------
    // VERIFIKASI PASSWORD
    // 
    // Mendukung 2 metode:
    // 1. Password hashed dengan bcrypt (password_hash PHP)
    // 2. Password plain text (untuk development/legacy)
    // 
    // password_get_info() mengecek apakah string adalah hash valid
    // Jika algo !== 0, berarti password di-hash dengan algoritma tertentu
    // 
    // [CATATAN UNTUK PYTHON]
    // - Gunakan library bcrypt: bcrypt.checkpw(password.encode(), hash.encode())
    // - Atau passlib: from passlib.hash import bcrypt; bcrypt.verify(password, hash)
    // ------------------------------------------------------------------------
    $passwordInfo = password_get_info($dbPassword);
    if (($passwordInfo['algo'] ?? null) !== null && ($passwordInfo['algo'] ?? null) !== 0) {
        // Password di-hash dengan bcrypt atau argon2
        if (password_verify($password, $dbPassword)) $ok = true;
    } else {
        // Password plain text (tidak aman, hanya untuk development)
        if ($password === $dbPassword) $ok = true;
    }

    // ------------------------------------------------------------------------
    // RESPONSE BERDASARKAN HASIL VERIFIKASI
    // ------------------------------------------------------------------------
    if ($ok) {
        $posId = localPosId($conn, (string) $row['pos']);
        $posCode = null;
        $posName = null;
        if ($posId !== null) {
            $posStatement = $conn->prepare(
                'SELECT COALESCE(kode_pos, CHAR(64 + id)) AS kode, nama_pos
                 FROM pos_tujuan WHERE id = ? LIMIT 1'
            );
            $posStatement->bind_param('i', $posId);
            $posStatement->execute();
            $posStatement->bind_result($posCode, $posName);
            $posStatement->fetch();
            $posStatement->close();
        }

        // Login berhasil - kirim data user
        echo json_encode([
            "status" => "success",
            "user" => [
                "id" => (int)$row['id'],       // ID user
                "username" => $row['username'], // Username
                "pos" => $row['pos'],           // Kode pos (userA/userB/userC)
                "pos_id" => $posId,
                "pos_code" => $posCode,
                "pos_name" => $posName,
                "role" => $row['role']          // Role (admin/operator)
            ]
        ]);
    } else {
        // Password salah
        echo json_encode(["status" => "error", "message" => "Username atau password salah"]);
    }
} else {
    // User tidak ditemukan
    echo json_encode(["status" => "error", "message" => "User tidak ditemukan"]);
}

// ============================================================================
// TUTUP KONEKSI
// ============================================================================
$stmt->close();
$conn->close();
