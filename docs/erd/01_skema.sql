-- 01_skema.sql AMAN (kelompok Ithaca). Sama dengan aman_schema.sql, ditambah DROP agar bisa dijalankan ulang.
DROP DATABASE IF EXISTS db_aman;
CREATE DATABASE IF NOT EXISTS db_aman;
USE db_aman;

-- 1. Tabel Pengguna (Operator/Admin Perumda & Pelanggan/Warga)
CREATE TABLE Pengguna (
    id_pengguna INT AUTO_INCREMENT PRIMARY KEY,
    nama_lengkap VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    no_telepon VARCHAR(20),
    peran ENUM('Admin', 'Operator', 'Pelanggan') NOT NULL DEFAULT 'Pelanggan',
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. Tabel Zona_Distribusi (Titik lokasi di Kalurahan Hargobinangun)
CREATE TABLE Zona_Distribusi (
    id_zona INT AUTO_INCREMENT PRIMARY KEY,
    nama_zona VARCHAR(100) NOT NULL,
    alamat_lokasi TEXT NOT NULL,
    koordinat_lat DECIMAL(10, 8),
    koordinat_lng DECIMAL(11, 8),
    tingkat_risiko_prediksi ENUM('Rendah', 'Sedang', 'Tinggi') DEFAULT 'Rendah'
);

-- 3. Tabel Node_Sensor (Perangkat Mikrokontroler ESP32/LoRa)
CREATE TABLE Node_Sensor (
    id_node INT AUTO_INCREMENT PRIMARY KEY,
    id_zona INT NOT NULL,
    kode_perangkat VARCHAR(50) NOT NULL UNIQUE,
    status_perangkat ENUM('Aktif', 'Nonaktif', 'Maintenance') NOT NULL DEFAULT 'Aktif',
    ambang_debit_min DECIMAL(8, 2) NOT NULL,
    ambang_debit_max DECIMAL(8, 2) NOT NULL,
    ambang_tekanan_min DECIMAL(8, 2) NOT NULL,
    ambang_tekanan_max DECIMAL(8, 2) NOT NULL,
    tanggal_pasang DATE NOT NULL,
    CONSTRAINT fk_node_zona FOREIGN KEY (id_zona) REFERENCES Zona_Distribusi(id_zona)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- 4. Tabel Pembacaan_Sensor (Log data telemetri debit & tekanan)
CREATE TABLE Pembacaan_Sensor (
    id_pembacaan BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_node INT NOT NULL,
    waktu_catat TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    nilai_debit DECIMAL(8, 2) NOT NULL,
    nilai_tekanan DECIMAL(8, 2) NOT NULL,
    status_kondisi ENUM('Normal', 'Waspada', 'Bermasalah') NOT NULL,
    CONSTRAINT fk_pembacaan_node FOREIGN KEY (id_node) REFERENCES Node_Sensor(id_node)
        ON UPDATE CASCADE ON DELETE CASCADE
);

-- 5. Tabel Peringatan_Dini (Early warning otomatis)
CREATE TABLE Peringatan_Dini (
    id_peringatan INT AUTO_INCREMENT PRIMARY KEY,
    id_node INT NOT NULL,
    id_pembacaan BIGINT NOT NULL UNIQUE,
    waktu_peringatan TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    jenis_anomali VARCHAR(100) NOT NULL,
    pesan_peringatan TEXT NOT NULL,
    status_penanganan ENUM('Belum Ditangani', 'Diproses', 'Selesai') NOT NULL DEFAULT 'Belum Ditangani',
    CONSTRAINT fk_peringatan_node FOREIGN KEY (id_node) REFERENCES Node_Sensor(id_node)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_peringatan_pembacaan FOREIGN KEY (id_pembacaan) REFERENCES Pembacaan_Sensor(id_pembacaan)
        ON UPDATE CASCADE ON DELETE CASCADE
);

-- 6. Tabel Laporan_Gangguan (Pelaporan manual dari warga/pelanggan)
CREATE TABLE Laporan_Gangguan (
    id_laporan INT AUTO_INCREMENT PRIMARY KEY,
    id_pengguna INT NOT NULL,
    id_zona INT NOT NULL,
    waktu_lapor TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    deskripsi_gangguan TEXT NOT NULL,
    foto_bukti_url VARCHAR(255),
    status_laporan ENUM('Menunggu', 'Diverifikasi', 'Selesai') NOT NULL DEFAULT 'Menunggu',
    CONSTRAINT fk_laporan_pengguna FOREIGN KEY (id_pengguna) REFERENCES Pengguna(id_pengguna)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_laporan_zona FOREIGN KEY (id_zona) REFERENCES Zona_Distribusi(id_zona)
        ON UPDATE CASCADE ON DELETE RESTRICT
);