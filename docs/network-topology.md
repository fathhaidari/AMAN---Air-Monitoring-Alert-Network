# Topologi Docker AMAN

Docker Compose membuat jaringan internal antar-container. Akses dari laptop dibatasi ke loopback.

| Container | Fungsi | Akses |
| --- | --- | --- |
| aman-web | Apache dan PHP 8.3 menyajikan halaman warga, admin dan API | http://127.0.0.1:8088/ |
| aman-db | MariaDB 11.4 menyimpan enam tabel db_aman | db:3306 di jaringan Docker |
| aman-simulator | PHP menghasilkan pembacaan 20 node setiap sekitar tiga detik | Mengakses db:3306 |
| aman-nagios | Nagios Core memantau web, database dan layanannya sendiri | http://127.0.0.1:8089/nagios/ |

Browser mengirim permintaan ke API PHP. PHP membaca dan menulis MariaDB melalui PDO. Nagios memeriksa tiga host dan lima layanan, termasuk respons API dan koneksi TCP database.

Konfigurasi tersedia di [Compose](../compose.yaml), [Dockerfile](../infrastructure/Dockerfile) dan [Nagios](../infrastructure/docker-nagios.cfg). Ikuti [panduan deployment](DEPLOYMENT.md) untuk demo.
