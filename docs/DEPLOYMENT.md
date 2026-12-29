# Menjalankan AMAN dengan Docker

Gunakan Windows dengan Docker Desktop, Linux containers dan Docker Compose v2 atau lebih baru. Port 8088 dan 8089 serta nama container di [topologi](network-topology.md) harus tersedia. Jika ada container tim dengan nama sama, periksa pemilik dan datanya sebelum mengubahnya.

1. Clone repositori atau jalankan `git pull --ff-only origin main` dari branch main.
2. Jalankan Docker Desktop, lalu klik dua kali `AMAN.cmd` dan pilih **1**. Saat pertama kali dijalankan, skrip mengunduh image, membuat kredensial lokal dan mengisi database kosong. Tunggu sampai alamat aplikasi muncul.
3. Buka [AMAN](http://127.0.0.1:8088/) dan daftar sebagai warga. Untuk admin gunakan email `admin@aman.local` dan lihat sandi dengan menu **5**. Gunakan jendela privat terpisah untuk menguji kedua akun sekaligus.
4. Kirim laporan warga. Balas dari dashboard admin dan cek balasannya di akun warga. Foto opsional mendukung JPG, PNG dan WebP hingga 2 MB.
5. Cek [API](http://127.0.0.1:8088/api/index.php?action=health) dan [Nagios](http://127.0.0.1:8089/nagios/cgi-bin/status.cgi?host=all). Pilih menu **6** untuk akun Nagios. Tunggu pemeriksaan awal selesai.
6. Pilih menu **4** dan jalankan `SELECT VERSION();`, `SHOW TABLES;` atau `SELECT COUNT(*) FROM Pembacaan_Sensor;`.

Setelah menarik perubahan, pilih menu **3** di `AMAN.cmd` untuk membangun ulang aplikasi. Data tersimpan di volume Docker lokal `aman-local_data`. Setiap laptop memiliki akun, sandi dan laporan sendiri. Simpan folder `%LOCALAPPDATA%\AMAN-Docker` secara privat dan jangan unggah isi folder ke GitHub.

Menu **7** menampilkan status container dan API sensor. Pilih **2** untuk menghentikan layanan tanpa menghapus data atau **0** untuk menutup menu saja. Untuk menghentikan layanan dari PowerShell, jalankan dari folder proyek

```powershell
docker compose --env-file "$env:LOCALAPPDATA\AMAN-Docker\docker.env" stop
```

Jangan menjalankan skema SQL manual pada database aktif karena skrip skema mentah berisi DROP DATABASE. Launcher hanya mengambil bagian pembuatan tabel untuk instalasi kosong.
