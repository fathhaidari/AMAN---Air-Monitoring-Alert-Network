<?php
declare(strict_types=1);
date_default_timezone_set('Asia/Jakarta');

function db(): PDO {
    $host = getenv('AMAN_HOST') ?: '127.0.0.1';
    $port = getenv('AMAN_PORT') ?: '3306';
    $db = new PDO("mysql:host=$host;port=$port;dbname=db_aman;charset=utf8mb4",
        getenv('AMAN_USER') ?: 'aman', getenv('AMAN_PASSWORD') ?: '', [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
            PDO::ATTR_TIMEOUT => 3
        ]);
    $db->exec("SET time_zone = '+07:00'");
    return $db;
}

function sql(PDO $db, string $query, array $args=[]): PDOStatement {
    $stmt = $db->prepare($query);
    $stmt->execute($args);
    return $stmt;
}

function fixture(string $name): array {
    return json_decode(file_get_contents(__DIR__."/$name.json"), true, 32, JSON_THROW_ON_ERROR);
}

function classify(float $f, float $p, array $t): string {
    if ($f > $t['flowWarn'] || $p < $t['pressWarnMin'] || $f < $t['flowNormalMin']/2 || $p > $t['pressNormalMax']*1.2)
        return 'Bermasalah';
    if ($f < $t['flowNormalMin'] || $f > $t['flowNormalMax'] || $p < $t['pressNormalMin'] || $p > $t['pressNormalMax'])
        return 'Waspada';
    return 'Normal';
}

function sensors(PDO $db): array {
    $rows = $db->query("SELECT s.*, z.nama_zona, z.alamat_lokasi FROM Node_Sensor s JOIN Zona_Distribusi z USING(id_zona)
        WHERE status_perangkat='Aktif' ORDER BY kode_perangkat")->fetchAll();
    $profiles = array_column(fixture('nodes_seed'), null, 'id');
    $nodes = [];
    foreach ($rows as $r) {
        $id = $r['kode_perangkat'];
        $n = $profiles[$id] ?? throw new RuntimeException('Unknown sensor');
        $n['name'] = $r['nama_zona'];
        $n['dusun'] = $r['alamat_lokasi'];
        $n['key'] = $r['id_node'];
        $n['mode'] = $r['mode_demo'];
        $n['thresholds'] = [
            'flowNormalMin'=>(float)$r['ambang_debit_min'], 'flowNormalMax'=>(float)$r['ambang_debit_max'],
            'pressNormalMin'=>(float)$r['ambang_tekanan_min'], 'pressNormalMax'=>(float)$r['ambang_tekanan_max'],
            'flowWarn'=>(float)$r['debit_kritis'], 'pressWarnMin'=>(float)$r['tekanan_kritis']
        ];
        $nodes[$id] = $n;
    }
    return $nodes;
}

// Call inside a transaction after locking the sensor row.
function sample(PDO $db, array $n, ?array $reading=null): void {
    $key = $n['key'];
    $t = $n['thresholds'];
    [$f,$p] = $reading ?? match ($n['mode']) {
        'leak' => [round($n['baseFlow']*1.55,2), round($t['pressWarnMin']*0.45,2)],
        'surge' => [$t['flowWarn']+3, $n['basePressure']],
        'warning' => [$n['baseFlow'], round(($t['pressNormalMin']+$t['pressWarnMin'])/2,2)],
        default => [round($n['baseFlow']+random_int(-20,20)/100,2), round($n['basePressure']+random_int(-6,6)/100,2)]
    };
    $status = classify($f,$p,$t);
    sql($db,'INSERT INTO Pembacaan_Sensor(id_node,nilai_debit,nilai_tekanan,status_kondisi) VALUES(?,?,?,?)',[$key,$f,$p,$status]);
    $rid = $db->lastInsertId();
    $open = sql($db,"SELECT * FROM Peringatan_Dini WHERE id_node=? AND status_penanganan!='Selesai' FOR UPDATE",[$key])->fetch();
    if ($status==='Normal') {
        if ($open) sql($db,"UPDATE Peringatan_Dini SET status_penanganan='Selesai' WHERE id_peringatan=?",[$open['id_peringatan']]);
        return;
    }
    $detail = "Debit $f L/s • Tekanan $p bar";
    if (!$open) {
        sql($db,'INSERT INTO Peringatan_Dini(id_node,id_pembacaan,jenis_anomali,pesan_peringatan) VALUES(?,?,?,?)',[$key,$rid,$status,$detail]);
    } else {
        $stage = $status==='Bermasalah' && $open['jenis_anomali']==='Waspada' ? 'Belum Ditangani' : $open['status_penanganan'];
        sql($db,'UPDATE Peringatan_Dini SET jenis_anomali=?, pesan_peringatan=?, status_penanganan=? WHERE id_peringatan=?',[$status,$detail,$stage,$open['id_peringatan']]);
    }
}

function tick(PDO $db): void {
    $db->beginTransaction();
    $db->query('SELECT id_node FROM Node_Sensor ORDER BY id_node FOR UPDATE')->fetchAll();
    foreach (sensors($db) as $node) sample($db,$node);
    $db->commit();
}

