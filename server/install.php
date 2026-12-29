<?php
// Only run against a dedicated AMAN database.
require __DIR__.'/core.php';
$db = db();
$schema = file_get_contents(__DIR__.'/../docs/erd/01_skema.sql');
$start = strpos($schema, '-- 1.');
if ($start === false) throw new RuntimeException('Missing schema marker');
$schema = substr($schema, $start);
$schema = str_replace('CREATE TABLE ', 'CREATE TABLE IF NOT EXISTS ', $schema);
foreach (explode(';',$schema) as $q) if (trim($q)) $db->exec($q);
function extendTable(PDO $db,string $table,array $fields):void {
    $existing = $db->query("SHOW COLUMNS FROM $table")->fetchAll(PDO::FETCH_COLUMN);
    foreach ($fields as $k=>$type) if (!in_array($k,$existing)) $db->exec("ALTER TABLE $table ADD COLUMN $k $type");
}
extendTable($db,'Node_Sensor',[
    'mode_demo'=>"VARCHAR(12) NOT NULL DEFAULT 'normal'",
    'debit_kritis'=>'DECIMAL(8,2) NOT NULL DEFAULT 34',
    'tekanan_kritis'=>'DECIMAL(8,2) NOT NULL DEFAULT 1.30'
]);
extendTable($db,'Peringatan_Dini',['catatan'=>'TEXT','updated_at'=>'TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP']);
extendTable($db,'Laporan_Gangguan',['demo'=>'JSON']);
if (!$db->query("SHOW INDEX FROM Pembacaan_Sensor WHERE Key_name='node_time'")->fetch())
    $db->exec('CREATE INDEX node_time ON Pembacaan_Sensor(id_node,waktu_catat,id_pembacaan)');
$db->beginTransaction();
$coords = fixture('nm_latlng');
foreach (fixture('nodes_seed') as $n) {
    $code = $n['id'];
    if (sql($db,'SELECT id_node FROM Node_Sensor WHERE kode_perangkat=?',[$code])->fetchColumn()) continue;
    sql($db,'INSERT INTO Zona_Distribusi(nama_zona,alamat_lokasi,koordinat_lat,koordinat_lng) VALUES(?,?,?,?)',[$n['name'],$n['dusun'],...$coords[$code]]);
    sql($db,'INSERT INTO Node_Sensor(id_zona,kode_perangkat,ambang_debit_min,ambang_debit_max,ambang_tekanan_min,ambang_tekanan_max,tanggal_pasang) VALUES(?,?,2,24,2.2,8.5,CURDATE())',[$db->lastInsertId(),$code]);
}
foreach (fixture('default_complaints') as $i=>$c) {
    $email = "demo$i@example.invalid";
    if (sql($db,'SELECT id_pengguna FROM Pengguna WHERE email=?',[$email])->fetchColumn()) continue;
    sql($db,'INSERT INTO Pengguna(nama_lengkap,email,password_hash) VALUES(?,?,?)',[$c['reporter'],$email,'!']);
    sql($db,'INSERT INTO Laporan_Gangguan(id_pengguna,id_zona,deskripsi_gangguan,demo,status_laporan) SELECT ?,id_zona,?,?,? FROM Node_Sensor WHERE kode_perangkat=?',
        [$db->lastInsertId(),$c['description'],json_encode($c),['Diverifikasi','Menunggu','Selesai'][$i],$c['nearestNode']]);
}
$db->commit();
tick($db);
echo "AMAN siap.\n";

