# Topologi Jaringan & Monitoring Infrastruktur — AMAN

Dokumen ini menjelaskan arsitektur jaringan lokal berbasis Docker untuk pengujian basis data dan pemantauan infrastruktur pada proyek **AMAN (Air Monitoring Alert Network)**.

## 1. Ringkasan Lingkungan
* **Jaringan Docker:** `ithacanet` (subnet `172.20.0.0/16`)
* **Basis Data:** MariaDB / MySQL (`db_aman`, port `3306`, 6 tabel)
* **Monitoring:** Nagios Core `4.5.12`
* **Status Pre-flight Nagios:** `nagios -v` — 0 error (3 hosts, 8 services)
* **Uji Konektivitas DB:** `check_tcp` ke port `3306` (`TCP OK`)

## 2. Pemetaan Komponen & Repository
Dokumentasi dan skrip terkait di dalam repositori `fathhaidari/AMAN---Air-Monitoring-Alert-Network`:
* **Frontend & API Lokal:** `amanProject/AMAN_PROJECT.html`, `amanProject/api/index.php`
* **Backend, Seed & Simulator:** `server/core.php`, `server/install.php`, `server/simulator.php`, `server/nodes_seed.json`, `server/nm_latlng.json`, `server/default_complaints.json`
* **Skema Basis Data (ERD):** `docs/erd/01_skema.sql`, `docs/erd/02_data.sql`, `docs/erd/03_query.sql`, `docs/erd/AMAN Schema.png`
* **Infrastruktur & Skrip Demo:** `infrastructure/aman.cfg` (bawaan repo), `infrastructure/aman.conf`, `infrastructure/aman.service`, `infrastructure/apache-local.ps1`, `infrastructure/monitor-local.sh`, `infrastructure/setup.sh`, `infrastructure/status-local.py`, `infrastructure/virtualbox.ps1`, `demo.ps1`, `Mulai-AMAN.cmd`, `Mulai-VirtualBox.cmd`
* **Pengujian:** `tests/smoke.mjs`

> **Catatan:** File konfigurasi Nagios khusus container Docker lokal (`aman-db.cfg`) disimpan terpisah agar tidak menimpa `infrastructure/aman.cfg` bawaan tim.

## 3. Arsitektur Topologi (Lokal)

```text
[ Host Windows / Browser ]
        |
        +---> [http://127.0.0.1:5500/amanProject/AMAN_PROJECT.html](http://127.0.0.1:5500/amanProject/AMAN_PROJECT.html)  (Frontend / Live Server)
        +---> http://localhost:8000/docs/network-topology.md       (aman-docs / Nginx Alpine)
        +---> http://localhost/nagios                              (Nagios Core 4.5.12)
        |
[ Docker Bridge Network: ithacanet (172.20.0.0/16) ]
        |
        +--- nagios_container  (Monitoring host & service: PING, HTTP, TCP 3306)
        +--- aman-db           (MariaDB/MySQL port 3306 — skema db_aman, 6 tabel)
        +--- webserver         (Web / PHP API layanan AMAN)