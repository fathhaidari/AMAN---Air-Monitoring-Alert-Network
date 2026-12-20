-- 03_query.sql AMAN: query untuk halaman aplikasi (dipanggil dari PHP/PDO pada pertemuan berikutnya)
-- Jalankan setelah 01_skema.sql dan 02_data.sql.
USE db_aman;

-- Q1. Pertanyaan bisnis : Bagaimana status terkini (normal/waspada/bermasalah) setiap zona?
--     Halaman/fitur     : Dashboard utama (kartu atau peta status zona)
--     Teknik            : LEFT JOIN, subquery bertingkat, CASE, GROUP BY + MAX
--     Jumlah baris      : 6
SELECT z.id_zona, z.nama_zona,
       CASE MAX(x.tingkat) WHEN 2 THEN 'Bermasalah' WHEN 1 THEN 'Waspada'
                           WHEN 0 THEN 'Normal' ELSE 'Belum ada data' END AS status_zona,
       MAX(x.waktu_catat) AS pembacaan_terakhir
FROM Zona_Distribusi z
LEFT JOIN (
    SELECT n.id_zona, p.waktu_catat,
           CASE p.status_kondisi WHEN 'Bermasalah' THEN 2 WHEN 'Waspada' THEN 1 ELSE 0 END AS tingkat
    FROM Node_Sensor n
    JOIN Pembacaan_Sensor p ON p.id_node = n.id_node
    WHERE p.waktu_catat = (SELECT MAX(p2.waktu_catat)
                           FROM Pembacaan_Sensor p2
                           WHERE p2.id_node = n.id_node)
) x ON x.id_zona = z.id_zona
GROUP BY z.id_zona, z.nama_zona
ORDER BY MAX(x.tingkat) DESC, z.nama_zona;

-- Q2. Pertanyaan bisnis : Bagaimana histori debit dan tekanan di satu zona (contoh zona 1)?
--     Halaman/fitur     : Detail zona, grafik histori
--     Teknik            : JOIN 3 tabel, WHERE, ORDER BY
--     Jumlah baris      : 6
SELECT z.nama_zona, n.kode_perangkat, p.waktu_catat, p.nilai_debit, p.nilai_tekanan, p.status_kondisi
FROM Zona_Distribusi z
JOIN Node_Sensor n        ON n.id_zona = z.id_zona
JOIN Pembacaan_Sensor p   ON p.id_node = n.id_node
WHERE z.id_zona = 1
ORDER BY p.waktu_catat, n.kode_perangkat;

-- Q3. Pertanyaan bisnis : Zona mana yang belum punya node sensor terpasang?
--     Halaman/fitur     : Admin, manajemen zona dan node
--     Teknik            : LEFT JOIN + IS NULL
--     Jumlah baris      : 1
SELECT z.id_zona, z.nama_zona
FROM Zona_Distribusi z
LEFT JOIN Node_Sensor n ON n.id_zona = z.id_zona
WHERE n.id_node IS NULL;

-- Q4. Pertanyaan bisnis : Zona mana yang peringatannya 2 kali atau lebih?
--     Halaman/fitur     : Laporan rekap peringatan (dasar area berisiko)
--     Teknik            : JOIN 3 tabel, GROUP BY + HAVING
--     Jumlah baris      : 2
SELECT z.id_zona, z.nama_zona, COUNT(*) AS jumlah_peringatan
FROM Zona_Distribusi z
JOIN Node_Sensor n     ON n.id_zona = z.id_zona
JOIN Peringatan_Dini d ON d.id_node = n.id_node
GROUP BY z.id_zona, z.nama_zona
HAVING COUNT(*) >= 2
ORDER BY jumlah_peringatan DESC, z.nama_zona;

-- Q5. Pertanyaan bisnis : Peringatan apa yang belum ditangani petugas?
--     Halaman/fitur     : Daftar peringatan dini
--     Teknik            : JOIN 4 tabel, filter status_penanganan
--     Jumlah baris      : 3
SELECT d.id_peringatan, z.nama_zona, n.kode_perangkat, d.jenis_anomali,
       p.nilai_debit, p.nilai_tekanan, d.waktu_peringatan
FROM Peringatan_Dini d
JOIN Node_Sensor n      ON n.id_node = d.id_node
JOIN Zona_Distribusi z  ON z.id_zona = n.id_zona
JOIN Pembacaan_Sensor p ON p.id_pembacaan = d.id_pembacaan
WHERE d.status_penanganan = 'Belum Ditangani'
ORDER BY d.waktu_peringatan DESC;

-- Q6. Pertanyaan bisnis : Laporan gangguan pelanggan mana yang belum selesai?
--     Halaman/fitur     : Modul laporan gangguan pelanggan
--     Teknik            : JOIN 3 tabel, filter status; foto_bukti_url boleh NULL
--     Jumlah baris      : 4
SELECT l.id_laporan, u.nama_lengkap AS pelapor, z.nama_zona, l.waktu_lapor,
       l.status_laporan, l.foto_bukti_url
FROM Laporan_Gangguan l
JOIN Pengguna u        ON u.id_pengguna = l.id_pengguna
JOIN Zona_Distribusi z ON z.id_zona = l.id_zona
WHERE l.status_laporan <> 'Selesai'
ORDER BY l.waktu_lapor;

-- Q7. Pertanyaan bisnis : Pelanggan mana yang melapor di zona yang sedang punya peringatan belum ditangani?
--     Halaman/fitur     : Daftar laporan untuk petugas (prioritas penanganan)
--     Teknik            : Uji jalur ERD (Pengguna -> Laporan -> Zona -> Node -> Peringatan), subquery IN
--     Jumlah baris      : 4
SELECT DISTINCT u.nama_lengkap, z.nama_zona
FROM Pengguna u
JOIN Laporan_Gangguan l ON l.id_pengguna = u.id_pengguna
JOIN Zona_Distribusi z  ON z.id_zona = l.id_zona
WHERE z.id_zona IN (
    SELECT n.id_zona
    FROM Node_Sensor n
    JOIN Peringatan_Dini d ON d.id_node = n.id_node
    WHERE d.status_penanganan = 'Belum Ditangani')
ORDER BY z.nama_zona, u.nama_lengkap;
