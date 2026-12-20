# Demo AMAN untuk PABW dan SJK

## VirtualBox yang sudah terpasang di laptop presentasi

Jalankan [Mulai-VirtualBox.cmd](../Mulai-VirtualBox.cmd) untuk menyalakan tiga VM. VM yang sudah aktif akan tetap berjalan. Peluncur ini terpisah dari demo XAMPP. Tunggu satu hingga dua menit setelah boot agar pemeriksaan awal Nagios selesai.

| VM | Alamat host-only | RAM | Peran |
|---|---|---:|---|
| aman-web | [192.168.56.10](http://192.168.56.10/) | 768 MB | Apache, PHP, simulator aman.service |
| aman-db | 192.168.56.20 | 1024 MB | MySQL 8, db_aman |
| aman-monitor | [192.168.56.30](http://192.168.56.30/nagios4/cgi-bin/status.cgi?host=all) | 768 MB | Nagios Core, interval AMAN 10 detik |

Gunakan akun **nagiosadmin**. Untuk melihat password, jalankan perintah berikut di PowerShell dari direktori proyek dengan akun Windows pembuat VM. Tutup terminal sebelum berbagi layar.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File infrastructure/virtualbox.ps1 password
```

Ganti argumen terakhir dengan `status` untuk memeriksa layanan atau `stop` untuk mematikan ketiga VM secara berurutan. Jangan hapus folder %LOCALAPPDATA%\AMAN-VBox karena berisi disk VM, kunci SSH dan kredensial Nagios yang dienkripsi Windows.

Untuk masuk ke VM web dari PowerShell, jalankan perintah berikut. Ganti alamat IP sesuai tabel untuk VM lainnya.

```powershell
$dir = "$env:LOCALAPPDATA\AMAN-VBox"
ssh -i "$dir\demo" -o "UserKnownHostsFile=$dir\known" ubuntu@192.168.56.10
```

Instalasi di VM merupakan salinan berkas saat deployment. Perubahan di Windows tidak otomatis tersinkron. Gunakan jaringan host-only terisolasi untuk demo ini. Instalasi ulang dari nol dibahas setelah bagian demo lokal.

## Demo lokal di Windows

Gunakan XAMPP dengan PHP 8.2 atau lebih baru, PDO MySQL, MariaDB dan Apache. Untuk monitoring lokal gunakan WSL Ubuntu dengan interop aktif. Jalankan dari direktori utama repo. Tidak perlu menyalakan layanan dari panel XAMPP.

### Cara cepat

Klik dua kali [Mulai-AMAN.cmd](../Mulai-AMAN.cmd) atau jalankan perintah berikut dari PowerShell.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\demo.ps1 -FullStack
```

Biarkan terminal terbuka. Buka [dashboard AMAN](http://127.0.0.1:8078/) dan [status Nagios Core](http://127.0.0.1:8089/). Tunggu sekitar 20 detik untuk pemeriksaan awal. Penampil CGI lokal hanya menyajikan halaman pemantauan baca-saja. Gunakan Ctrl+C untuk mengakhiri demo. Peluncuran pertama perlu akses internet untuk mengunduh paket Nagios dan jQuery dari Ubuntu. Port 8077 hanya dipakai dalam mode terpisah.

### Mode terpisah untuk simulasi gangguan Apache

Hentikan mode cepat dahulu. Buka tiga terminal PowerShell secara berurutan. Biarkan ketiganya terbuka.

1. `powershell -NoProfile -ExecutionPolicy Bypass -File .\demo.ps1` menyiapkan MariaDB khusus demo di 127.0.0.1 port 33317, mengisi data, menjalankan simulator dan server PHP cadangan di port 8077. Tunggu sampai alamat muncul.
2. `powershell -NoProfile -ExecutionPolicy Bypass -File .\infrastructure\apache-local.ps1` menjalankan Apache khusus di [dashboard AMAN](http://127.0.0.1:8078/). Buka alamat ini di browser.
3. `wsl -d Ubuntu -e bash infrastructure/monitor-local.sh` menjalankan Nagios Core dan menampilkan hasil dari status.dat di terminal. Unduhan awal perlu internet dan indeks paket Ubuntu. Jika paket tidak ditemukan, perbarui indeks dengan `sudo apt update` di Ubuntu. Tunggu sekitar 20 detik sampai setiap pemeriksaan punya hasil.

Hentikan terminal 3, 2 lalu 1 dengan Ctrl+C. Berkas database, password acak, dan log proses Windows berada di %LOCALAPPDATA%\AMAN-Demo. Data dipertahankan ketika demo dimulai ulang. Jangan bagikan direktori ini. Konfigurasi lokal Nagios ada di ~/.cache/aman-nagios di WSL dan mengasumsikan C:\xampp serta port bawaan. Mode ini memakai satu komputer dan terminal Nagios. Gunakan bagian berikut untuk antarmuka web Nagios dan pemisahan VM.

## Tiga VM Ubuntu Server 24.04 LTS

Gunakan mesin lab khusus. Skrip mengubah konfigurasi layanan sistem termasuk situs Apache default. Gunakan akun dan password baru. Demo mengizinkan semua klien pada jaringan privat mengubah data tanpa login aplikasi. Jangan gunakan data pelanggan asli atau membuka layanan ke internet.

Setiap VM punya adapter NAT untuk unduhan dan adapter host-only di jaringan 192.168.56.0/24. Host Windows memakai .1. Pastikan alamat belum terpakai dan di luar rentang DHCP. Tentukan nama adapter kedua lewat `ip -br addr`. Contoh berkas /etc/netplan/80-aman.yaml untuk web jika adapter kedua bernama enp0s8.

```yaml
network:
  version: 2
  ethernets:
    enp0s8:
      dhcp4: false
      addresses: [192.168.56.10/24]
```

Ganti oktet terakhir sesuai tabel. Pertahankan konfigurasi NAT yang ada. Dari konsol VM, jalankan `sudo chmod 600 /etc/netplan/80-aman.yaml` lalu `sudo netplan try`. Uji ping antar-VM. Bila firewall aktif, izinkan ICMP antar-VM, TCP 80 ke web dan monitor dari host-only, TCP 3306 ke database hanya dari web dan monitor. Skrip tidak mematikan firewall.

Salin repo ke direktori kerja masing-masing VM, di luar /opt/aman. Cukup salin amanProject, server, infrastructure dan docs/erd. Gunakan urutan berikut dari root salinan tersebut.

| Urutan | Host | IP | Perintah |
|---|---|---|---|
| 1 | aman-db | 192.168.56.20 | `sudo bash infrastructure/setup.sh db` |
| 2 | aman-web | 192.168.56.10 | `sudo bash infrastructure/setup.sh web` |
| 3 | aman-monitor | 192.168.56.30 | `sudo bash infrastructure/setup.sh monitor` |

Baca password yang dibuat dengan `sudo cat /root/aman-password` pada konsol database privat. Masukkan saat skrip web meminta password. Skrip monitor meminta password baru untuk nagiosadmin. Simpan kedua password di luar repo.

- Buka [dashboard](http://192.168.56.10/) dan [health](http://192.168.56.10/api/index.php?action=health). Harus terlihat 20 node dan status OK.
- Buka [Nagios](http://192.168.56.30/nagios4/) dan pilih Services. Periksa PING kedua host, Apache, MySQL TCP dan API yang membaca database. Pemeriksaan berjalan setiap menit.
- Pada VM web cek `systemctl status apache2 aman` dan `journalctl -u aman -n 30`. Pada VM monitor cek `sudo nagios4 -v /etc/nagios4/nagios.cfg`.
- Setelah instalasi, batasi izin akun runtime di VM database dengan `sudo mysql -e "REVOKE CREATE, ALTER, INDEX, REFERENCES ON db_aman.* FROM 'aman'@'192.168.56.10';"`. Untuk migrasi ulang jalankan lagi tahap db sebelum web.

## Skenario presentasi

1. Pilih AMAN-01 dan Waspada pada Simulasi server. Klik Terapkan. Di Peringatan Dini, kirim petugas cek lapangan. Insiden diproses dan tetap aktif.
2. Pilih Kebocoran pada titik yang sama. Peringatan naik ke Bermasalah (Bahaya). Tunjukkan lokasi, nilai dan waktu. Buka browser kedua untuk melihat data bersama.
3. Buka Histori, pilih AMAN-01 dan 24 Jam. Klik Perbarui dan ekspor CSV. Grafik dan CSV memakai snapshot yang sama. Di atas 600 sampel, data dirata-ratakan per interval yang tercantum di tampilan. Data baru hanya tersedia sejak simulator mulai.
4. Pada VM database, periksa pembacaan terakhir dengan perintah berikut.

```sql
SELECT kode_perangkat, waktu_catat, nilai_debit, nilai_tekanan, status_kondisi
FROM db_aman.Pembacaan_Sensor JOIN db_aman.Node_Sensor USING(id_node)
WHERE kode_perangkat='AMAN-01' ORDER BY id_pembacaan DESC LIMIT 10;
```

5. Pilih Perbaikan pipa selesai. Pastikan status kembali Normal dan insiden ditutup. Default hanya untuk simulasi, belum dikalibrasi untuk pipa lapangan.
6. Hentikan Apache demo di terminal 2 atau jalankan `sudo systemctl stop apache2` pada VM web. Tunggu Nagios menampilkan CRITICAL untuk web dan API sementara database tetap OK. Jalankan lagi terminal 2 atau `sudo systemctl start apache2`. Tunggu status OK.
7. Uji tambahan pada VM web dengan `sudo systemctl stop aman`. Setelah sampel lebih tua dari 12 detik health mengembalikan HTTP 503. Pulihkan dengan `sudo systemctl start aman`.

## API dan pengujian

Gunakan api/index.php?action= diikuti nama aksi. GET dashboard mengembalikan node, alert dan keluhan contoh. GET history memerlukan node dan range (24h, 7d atau 30d). GET health memeriksa SQL dan umur data. POST memakai JSON dan header X-AMAN bernilai dashboard. Aksi simulation menyimpan mode per node. readings menulis satu pembacaan yang dapat diganti pada siklus simulator berikutnya. thresholds, handle dan reply menyimpan perubahan operator.

Jalankan `node tests/smoke.mjs http://127.0.0.1:8078/` menggunakan Node 20+ pada database demo. Tes membuat riwayat AMAN-01 dan memulihkannya ke mode normal. Gunakan ambang bawaan. Ubah URL untuk VM.

Simulator PHP menulis 20 pembacaan setiap tiga detik walaupun browser ditutup. Hentikan setelah demo untuk membatasi pertumbuhan database. Grafik langsung memperbarui tampilan setiap dua detik. Riwayat diperbarui saat membuka tab, mengganti pilihan, atau menekan Perbarui.

Pustaka lokal mencakup Chart.js 4.4.1, Leaflet 1.9.4, MapLibre GL 4.7.1 dan adaptor 0.0.22. Peta dasar dan font Google memerlukan internet. Marker dan jaringan pipa memakai data lokal. Sesudah menambah kelas Tailwind, bangun ulang dari root dengan `npx tailwindcss@3.4.17 -c infrastructure/tailwind.config.cjs --content amanProject/AMAN_PROJECT.html -o amanProject/vendor/aman.css --minify`.

