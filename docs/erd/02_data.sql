-- 02_data.sql AMAN, data contoh (simulasi) untuk P21
-- Jalankan setelah 01_skema.sql, pada basis data yang masih kosong.
USE db_aman;

-- password_hash di bawah hanya data contoh (bukan hash sungguhan)
INSERT INTO Pengguna (id_pengguna, nama_lengkap, email, password_hash, no_telepon, peran) VALUES
(1, 'Admin Sistem',   'admin@aman.test',    '$2y$10$contohHashAdmin000000000000000000000000000000000000000', '081200000001', 'Admin'),
(2, 'Operator Satu',  'operator1@aman.test','$2y$10$contohHashOperator1000000000000000000000000000000000000', NULL,           'Operator'),
(3, 'Operator Dua',   'operator2@aman.test','$2y$10$contohHashOperator2000000000000000000000000000000000000', '081200000003', 'Operator'),
(4, 'Warga Budi',     'budi@warga.test',    '$2y$10$contohHashWarga4000000000000000000000000000000000000000', '081200000004', 'Pelanggan'),
(5, 'Warga Sari',     'sari@warga.test',    '$2y$10$contohHashWarga5000000000000000000000000000000000000000', NULL,           'Pelanggan'),
(6, 'Warga Joko',     'joko@warga.test',    '$2y$10$contohHashWarga6000000000000000000000000000000000000000', '081200000006', 'Pelanggan'),
(7, 'Warga Lina',     'lina@warga.test',    '$2y$10$contohHashWarga7000000000000000000000000000000000000000', NULL,           'Pelanggan');

-- Zona 6 sengaja belum punya node; zona 6 juga sengaja tanpa koordinat (NULL)
INSERT INTO Zona_Distribusi (id_zona, nama_zona, alamat_lokasi, koordinat_lat, koordinat_lng, tingkat_risiko_prediksi) VALUES
(1, 'Zona Hargobinangun Utara',  'Jalur pipa induk sisi utara, Hargobinangun, Sleman',  -7.65100000, 110.41800000, 'Sedang'),
(2, 'Zona Hargobinangun Timur',  'Jalur pipa cabang sisi timur, Hargobinangun, Sleman', -7.65500000, 110.42500000, 'Tinggi'),
(3, 'Zona Hargobinangun Selatan','Jalur pipa cabang sisi selatan, Hargobinangun, Sleman',-7.66200000, 110.41900000, 'Tinggi'),
(4, 'Zona Hargobinangun Barat',  'Jalur pipa cabang sisi barat, Hargobinangun, Sleman',  -7.65800000, 110.41000000, 'Rendah'),
(5, 'Zona Pakem Tengah',         'Jalur pipa pusat dusun, Hargobinangun, Sleman',        -7.65900000, 110.41600000, 'Rendah'),
(6, 'Zona Perluasan Baru',       'Rencana jalur pipa perluasan, Hargobinangun, Sleman',  NULL,         NULL,         'Rendah');

INSERT INTO Node_Sensor (id_node, id_zona, kode_perangkat, status_perangkat, ambang_debit_min, ambang_debit_max, ambang_tekanan_min, ambang_tekanan_max, tanggal_pasang) VALUES
(1, 1, 'N-01', 'Aktif',       5.00, 50.00, 0.20, 0.60, '2026-10-01'),
(2, 1, 'N-02', 'Aktif',       5.00, 50.00, 0.20, 0.60, '2026-10-01'),
(3, 2, 'N-03', 'Aktif',       5.00, 40.00, 0.20, 0.60, '2026-10-05'),
(4, 3, 'N-04', 'Aktif',       5.00, 40.00, 0.20, 0.60, '2026-10-08'),
(5, 3, 'N-05', 'Aktif',       5.00, 40.00, 0.20, 0.60, '2026-10-08'),
(6, 4, 'N-06', 'Aktif',       5.00, 30.00, 0.20, 0.60, '2026-10-12'),
(7, 5, 'N-07', 'Maintenance', 5.00, 30.00, 0.20, 0.60, '2026-10-15');

INSERT INTO Pembacaan_Sensor (id_pembacaan, id_node, waktu_catat, nilai_debit, nilai_tekanan, status_kondisi) VALUES
(1,  1, '2026-12-14 08:00:00', 12.50, 0.45, 'Normal'),
(2,  1, '2026-12-14 09:00:00', 11.80, 0.42, 'Normal'),
(3,  1, '2026-12-14 10:00:00',  4.10, 0.30, 'Waspada'),
(4,  2, '2026-12-14 08:00:00',  9.00, 0.40, 'Normal'),
(5,  2, '2026-12-14 09:00:00',  8.70, 0.38, 'Normal'),
(6,  2, '2026-12-14 10:00:00',  8.90, 0.39, 'Normal'),
(7,  3, '2026-12-14 08:00:00', 15.00, 0.50, 'Normal'),
(8,  3, '2026-12-14 09:00:00',  3.00, 0.18, 'Bermasalah'),
(9,  3, '2026-12-14 10:00:00',  2.20, 0.12, 'Bermasalah'),
(10, 4, '2026-12-14 08:00:00', 10.00, 0.44, 'Normal'),
(11, 4, '2026-12-14 10:00:00', 10.20, 0.45, 'Normal'),
(12, 5, '2026-12-14 09:00:00',  5.50, 0.28, 'Waspada'),
(13, 5, '2026-12-14 10:00:00',  5.20, 0.21, 'Waspada'),
(14, 6, '2026-12-14 08:00:00', 13.00, 0.47, 'Normal'),
(15, 6, '2026-12-14 09:00:00', 14.00, 0.65, 'Waspada'),
(16, 6, '2026-12-14 10:00:00', 13.50, 0.46, 'Normal'),
(17, 7, '2026-12-14 08:00:00', 11.00, 0.41, 'Normal'),
(18, 7, '2026-12-14 09:00:00', 11.20, 0.42, 'Normal');

-- id_node harus sama dengan node milik pembacaan yang dirujuk
INSERT INTO Peringatan_Dini (id_peringatan, id_node, id_pembacaan, waktu_peringatan, jenis_anomali, pesan_peringatan, status_penanganan) VALUES
(1, 1,  3, '2026-12-14 10:00:05', 'Debit turun',      'Debit N-01 turun di bawah batas aman.',            'Selesai'),
(2, 3,  8, '2026-12-14 09:00:05', 'Tekanan rendah',   'Tekanan N-03 jauh di bawah batas minimum.',        'Selesai'),
(3, 3,  9, '2026-12-14 10:00:05', 'Debit dan tekanan turun', 'Debit dan tekanan N-03 masih rendah, dugaan kebocoran.', 'Belum Ditangani'),
(4, 5, 12, '2026-12-14 09:00:05', 'Debit turun',      'Debit N-05 mendekati batas minimum.',              'Diproses'),
(5, 5, 13, '2026-12-14 10:00:05', 'Tekanan rendah',   'Tekanan N-05 turun mendekati batas minimum.',      'Belum Ditangani'),
(6, 6, 15, '2026-12-14 09:00:05', 'Tekanan tinggi',   'Tekanan N-06 melebihi batas maksimum.',            'Belum Ditangani');

-- foto_bukti_url sengaja NULL pada sebagian laporan
INSERT INTO Laporan_Gangguan (id_laporan, id_pengguna, id_zona, waktu_lapor, deskripsi_gangguan, foto_bukti_url, status_laporan) VALUES
(1, 4, 2, '2026-12-14 07:30:00', 'Air mati sejak pagi di rumah saya.',            NULL,                         'Menunggu'),
(2, 5, 2, '2026-12-14 08:10:00', 'Jalan tergenang di dekat pertigaan.',           'uploads/lap2_genangan.jpg',  'Diverifikasi'),
(3, 6, 3, '2026-12-14 09:20:00', 'Air keluar sangat kecil.',                      NULL,                         'Diverifikasi'),
(4, 7, 6, '2026-12-14 09:45:00', 'Menanyakan jadwal sambungan di area perluasan.',NULL,                         'Menunggu'),
(5, 4, 1, '2026-12-10 16:00:00', 'Air keruh sebentar.',                           'uploads/lap5_keruh.jpg',     'Selesai'),
(6, 5, 4, '2026-12-11 06:50:00', 'Pipa bocor kecil di depan masjid.',             'uploads/lap6_bocor.jpg',     'Selesai');
