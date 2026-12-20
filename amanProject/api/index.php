<?php
declare(strict_types=1);
require dirname(__DIR__,2).'/server/core.php';
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
ini_set('display_errors','0');

function respond(mixed $data,int $code=200): never {
    http_response_code($code);
    echo json_encode($data, JSON_THROW_ON_ERROR | JSON_UNESCAPED_UNICODE);
    exit;
}
function check(bool $ok):void {
    if (!$ok) throw new InvalidArgumentException('Periksa parameter atau status data.');
}
function number(mixed $v):float {
    check((is_float($v)||is_int($v)) && $v>=0 && $v<=99999);
    return round($v,2);
}
function snapshot(PDO $db):array {
    $nodes = sensors($db);
    foreach ($nodes as &$n) {
        $r = sql($db,'SELECT *, UNIX_TIMESTAMP(waktu_catat) AS ts FROM Pembacaan_Sensor WHERE id_node=? ORDER BY id_pembacaan DESC LIMIT 1',[$n['key']])->fetch();
        if (!$r) throw new RuntimeException('No readings');
        $n['sampleId'] = $r['id_pembacaan'];
        $n['flow'] = (float)$r['nilai_debit'];
        $n['pressure'] = (float)$r['nilai_tekanan'];
        $n['pressureMpa'] = round($n['pressure']/10,3);
        $n['status'] = $r['status_kondisi'];
        $n['reason'] = 'Simulasi • '.$n['status'].' • '.$r['waktu_catat'].' WIB';
        $n['ts'] = $r['ts'];
        $n['lastUpdated'] = date('H:i:s',$r['ts']).' WIB';
    }
    unset($n);
    if (!$nodes) throw new RuntimeException('No nodes');
    $alerts = [];
    foreach ($db->query("SELECT a.*,s.kode_perangkat FROM Peringatan_Dini a JOIN Node_Sensor s USING(id_node)
        WHERE s.status_perangkat='Aktif' ORDER BY (status_penanganan='Selesai'), id_peringatan DESC LIMIT 100") as $a) {
        $n = $nodes[$a['kode_perangkat']];
        $closed = $a['status_penanganan']==='Selesai';
        $alerts[] = ['id'=>'ALT-'.$a['id_peringatan'],'nodeId'=>$n['id'],'nodeName'=>$n['name'],'dusun'=>$n['dusun'],
            'severity'=>$a['jenis_anomali'],'detail'=>$a['pesan_peringatan'],'handling'=>$a['catatan'],
            'state'=>$closed?'Ditangani':'Aktif','closed'=>$closed,'stage'=>$a['status_penanganan'],
            'createdAt'=>$a['waktu_peringatan'],'updatedAt'=>$a['updated_at']];
    }
    $complaints = [];
    foreach ($db->query('SELECT id_laporan,demo FROM Laporan_Gangguan WHERE demo IS NOT NULL ORDER BY id_laporan') as $row)
        $complaints[] = ['key'=>$row['id_laporan']] + json_decode($row['demo'],true);
    return ['nodes'=>array_values($nodes),'alerts'=>$alerts,'complaints'=>$complaints,'now'=>time()];
}

try {
    $action = $_GET['action'] ?? 'dashboard';
    $db = db();
    $db->beginTransaction();
    if ($_SERVER['REQUEST_METHOD']==='GET') {
        if ($action==='health') {
            $s = $db->query("SELECT COUNT(*) AS total, MAX(COALESCE(TIMESTAMPDIFF(SECOND,
                (SELECT MAX(waktu_catat) FROM Pembacaan_Sensor r WHERE r.id_node=n.id_node),NOW()),999999)) AS age
                FROM Node_Sensor n WHERE status_perangkat='Aktif'")->fetch();
            $ok = $s['total']==20 && $s['age']!==null && $s['age']<=12;
            respond(['status'=>$ok?'OK':'STALE','nodes'=>$s['total'],'age'=>$s['age']],$ok?200:503);
        }
        if ($action==='history') {
            $days = ['24h'=>1,'7d'=>7,'30d'=>30][$_GET['range']??''] ?? null;
            $node = sensors($db)[$_GET['node']??''] ?? null;
            check($days!==null && $node!==null);
            $args = [$node['key']];
            $where = "id_node=? AND waktu_catat >= NOW() - INTERVAL $days DAY";
            $count = sql($db,"SELECT COUNT(*) FROM Pembacaan_Sensor WHERE $where",$args)->fetchColumn();
            $query = $count<=600
                ? "SELECT waktu_catat, nilai_debit, nilai_tekanan FROM Pembacaan_Sensor WHERE $where ORDER BY waktu_catat,id_pembacaan"
                : "SELECT MIN(waktu_catat), ROUND(AVG(nilai_debit),2), ROUND(AVG(nilai_tekanan),2) FROM Pembacaan_Sensor WHERE $where GROUP BY FLOOR(UNIX_TIMESTAMP(waktu_catat)/".($days*180).") ORDER BY 1";
            respond(['rows'=>sql($db,$query,$args)->fetchAll(PDO::FETCH_NUM),'bucketMinutes'=>$count<=600?0:$days*3]);
        }
        check($action==='dashboard');
        respond(snapshot($db));
    }
    check($_SERVER['REQUEST_METHOD']==='POST' && ($_SERVER['HTTP_X_AMAN']??'')==='dashboard');
    $body = json_decode(file_get_contents('php://input'),true,16,JSON_THROW_ON_ERROR);
    check(is_array($body));
    if ($action==='reply') {
        $note = trim($body['note']??'');
        $stage = ['Selesai'=>'Selesai','Menunggu Respons'=>'Menunggu','Sedang Ditangani'=>'Diverifikasi'][$body['status']??'']??null;
        check($stage!==null && $note!=='' && strlen($note)<=2000);
        $id = $body['key']??0;
        $json = sql($db,'SELECT demo FROM Laporan_Gangguan WHERE id_laporan=? FOR UPDATE',[$id])->fetchColumn();
        check((bool)$json);
        $c = json_decode($json,true);
        $c['status'] = $body['status'];
        array_unshift($c['responses'],['note'=>$note,'operator'=>'Operator PDAM','statusSet'=>$c['status'],'time'=>date('d/m/Y H:i:s').' WIB']);
        sql($db,'UPDATE Laporan_Gangguan SET demo=?, status_laporan=? WHERE id_laporan=?',[json_encode($c),$stage,$id]);
    } else {
        $code = $body['node']??'';
        $key = sql($db,"SELECT id_node FROM Node_Sensor WHERE kode_perangkat=? AND status_perangkat='Aktif' FOR UPDATE",[$code])->fetchColumn();
        check((bool)$key);
        $reading = null;
        switch ($action) {
            case 'handle':
                $mode = $body['mode']??'';
                check(in_array($mode,['cek','perbaikan','kalibrasi'],true));
                $note = trim($body['note']??'');
                check($note!=='' && strlen($note)<=1500);
                $stage = $mode==='cek'?'Diproses':'Selesai';
                $id = $body['id']??'';
                check((bool)preg_match('/^ALT-[0-9]+$/D',$id));
                $args = [substr($id,4),$key];
                check((bool)sql($db,"SELECT id_peringatan FROM Peringatan_Dini WHERE id_peringatan=? AND id_node=? AND status_penanganan!='Selesai' FOR UPDATE",$args)->fetchColumn());
                sql($db,'UPDATE Peringatan_Dini SET catatan=?,status_penanganan=? WHERE id_peringatan=? AND id_node=?',[$note,$stage,...$args]);
                if ($mode!=='cek') sql($db,"UPDATE Node_Sensor SET mode_demo='normal' WHERE id_node=?",[$key]);
                break;
            case 'simulation':
                $mode = $body['mode']??'';
                check(in_array($mode,['normal','warning','leak','surge'],true));
                sql($db,'UPDATE Node_Sensor SET mode_demo=? WHERE id_node=?',[$mode,$key]);
                break;
            case 'readings':
                $reading = [number($body['flow']??null),number($body['pressure']??null)];
                break;
            case 'thresholds':
                $values = [];
                foreach (['flowNormalMin','flowNormalMax','flowWarn','pressNormalMin','pressNormalMax','pressWarnMin'] as $field)
                    $values[] = number($body[$field]??null);
                [$a,$b,$c,$d,$e,$f] = $values;
                check($a<$b && $b<$c && $f>0 && $f<$d && $d<$e);
                sql($db,'UPDATE Node_Sensor SET ambang_debit_min=?,ambang_debit_max=?,debit_kritis=?,ambang_tekanan_min=?,ambang_tekanan_max=?,tekanan_kritis=? WHERE id_node=?',[...$values,$key]);
                break;
            default: check(false);
        }
        if ($action!=='handle'||$mode!=='cek') sample($db,sensors($db)[$code],$reading);
    }
    $db->commit();
    respond(['ok'=>true]);
} catch (InvalidArgumentException|JsonException|TypeError $e) {
    respond(['error'=>'Periksa data, urutan ambang batas, atau status laporan.'],422);
} catch (Throwable $e) {
    error_log($e->getMessage());
    respond(['error'=>'Layanan AMAN tidak tersedia. Periksa database.'],503);
}
