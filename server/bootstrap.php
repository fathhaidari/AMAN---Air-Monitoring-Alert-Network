<?php
require __DIR__.'/core.php';
$db=db();
if (!$db->query("SHOW TABLES LIKE 'Pengguna'")->fetchColumn()) {
    passthru('php '.escapeshellarg(__DIR__.'/install.php'),$status);
    if ($status) exit($status);
}
foreach (['Pengguna'=>['dusun'=>'VARCHAR(120)','rt'=>'VARCHAR(60)'],'Laporan_Gangguan'=>['foto'=>'MEDIUMBLOB']] as $table=>$fields) {
    $columns=$db->query("SHOW COLUMNS FROM $table")->fetchAll(PDO::FETCH_COLUMN);
    foreach ($fields as $name=>$type) if (!in_array($name,$columns,true)) $db->exec("ALTER TABLE $table ADD $name $type");
}
if (!$db->query("SELECT 1 FROM Pengguna WHERE peran='Admin'")->fetchColumn()) {
    $password=trim(stream_get_contents(STDIN));
    if (strlen($password)<16) throw new RuntimeException('Set admin password via stdin');
    sql($db,"INSERT INTO Pengguna(nama_lengkap,email,password_hash,peran) VALUES('Admin AMAN','admin@aman.local',?,'Admin')",[password_hash($password,PASSWORD_DEFAULT)]);
}
