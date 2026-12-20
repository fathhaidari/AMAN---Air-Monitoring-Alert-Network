# Topologi Jaringan & Rencana Monitoring — AMAN (Tim Ithaca)

- **Lingkup Proyek:** Pemantauan debit dan tekanan air pada 20 titik (di luar cakupan: prediksi kimiawi & billing PDAM).
- **Peran SJK:** Zerga Naufal Arkaan (Network Engineer).

## Lingkungan Validasi Lokal (Docker PoC)
- **Jaringan Bridge:** `ithacanet` (`172.20.0.0/16`)
- **Basis Data (`aman-db`):** `172.20.0.2` (`mariadb:11`), skema `docs/erd/aman_schema.sql` memuat database `db_aman` dengan 6 tabel:
  - `Laporan_Gangguan`, `Node_Sensor`, `Pembacaan_Sensor`, `Pengguna`, `Peringatan_Dini`, `Zona_Distribusi`
- **Monitoring (`nagios_container`):** `172.20.0.3` (Nagios Core 4.5.12), konfigurasi objek `/opt/nagios/etc/objects/aman-db.cfg`
- **Hasil Validasi:**
  - `check_tcp -H 172.20.0.2 -p 3306`: `TCP OK`
  - Pre-flight check (`nagios -v`): `0 Warnings`, `0 Errors` (`3 hosts`, `8 services`)
  - UI Nagios (`http://localhost:8081/nagios/`): host `aman-db` `UP`, layanan `MariaDB Port 3306` dan `PING` `OK`
  
## Catatan Sinkronisasi Repo & Kendala
- Fork/commit langsung di UI GitHub sempat gagal (`An unexpected error occurred`) dan akses tulis ke `fathhaidari/AMAN---Air-Monitoring-Alert-Network` masih menunggu undangan collaborator dari Fath.
- File ini disimpan lokal sebagai bahan P26 dan akan di-push/PR setelah akses repositori aktif.