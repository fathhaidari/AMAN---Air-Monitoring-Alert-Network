<?php
declare(strict_types=1);

function field(array $body,string $name,int $max,int $min=1): string {
    $value=trim($body[$name]??'');
    check(strlen($value)<=$max && preg_match_all('/./us',$value)>=$min);
    return $value;
}

function profileFields(PDO $db,array $body): array {
    $name=field($body,'nama',100);
    $phone=field($body,'hp',20);
    check((bool)preg_match('/^\+?[0-9 -]{9,16}$/D',$phone));
    $area=field($body,'dusun',120);
    check(in_array($area,array_column(sensors($db),'dusun'),true));
    return [$name,$phone,$area,field($body,'rt',60,0)];
}

function reports(PDO $db,?int $owner): array {
    $filter=$owner===null?'':' AND id_pengguna=?';
    $rows=sql($db,"SELECT id_laporan,demo FROM Laporan_Gangguan WHERE demo IS NOT NULL $filter ORDER BY id_laporan DESC",
        $owner===null?[]:[$owner]);
    $list=[];
    foreach ($rows as $row) $list[]=['key'=>$row['id_laporan']]+json_decode($row['demo'],true);
    return $list;
}

function submitReport(PDO $db,array $user,array $body): never {
    $category=field($body,'category',60);
    check(in_array($category,['Tekanan Lemah','Aliran Mati / Mengecil','Aliran Terganggu','Indikasi Kebocoran Pipa','Air Keruh / Berbau','Lainnya'],true));
    $description=field($body,'description',2000,15);
    check(preg_match_all('/./us',$description)<=500);
    $node=$body['nearestNode']??'';
    $zone=sql($db,"SELECT n.id_zona FROM Node_Sensor n JOIN Zona_Distribusi z USING(id_zona)
        WHERE status_perangkat='Aktif' AND z.alamat_lokasi=? AND (?='' OR kode_perangkat=?) ORDER BY id_node LIMIT 1",
        [$user['dusun'],$node,$node])->fetchColumn();
    check((bool)$zone);
    $photo=null;
    if (!empty($body['photo'])) {
        $photo=base64_decode($body['photo'],true);
        check($photo!==false && strlen($photo)<=2097152 && in_array(@getimagesizefromstring($photo)[2]??0,[IMAGETYPE_JPEG,IMAGETYPE_PNG,IMAGETYPE_WEBP],true));
    }
    $record=['id'=>'KLH-'.date('Y').'-'.strtoupper(bin2hex(random_bytes(6))),
        'reporter'=>$user['nama'],'contact'=>$user['hp'],'dusun'=>$user['dusun'].($user['rt']?' ('.$user['rt'].')':''),
        'category'=>$category,'nearestNode'=>$node?:'-','description'=>$description,'photo'=>$photo!==null,
        'receivedAt'=>date('d/m/Y H:i:s').' WIB','status'=>'Menunggu Respons','responses'=>[]];
    sql($db,'INSERT INTO Laporan_Gangguan(id_pengguna,id_zona,deskripsi_gangguan,demo,foto) VALUES(?,?,?,?,?)',
        [$user['id'],$zone,$description,json_encode($record,JSON_THROW_ON_ERROR),$photo]);
    $record['key']=(int)$db->lastInsertId();
    $db->commit();
    respond($record,201);
}

function authorize(PDO $db,string $action): array {
    $post=$_SERVER['REQUEST_METHOD']==='POST';
    check($post || $_SERVER['REQUEST_METHOD']==='GET');
    $body=[];
    if ($post) {
        check(($_SERVER['HTTP_X_AMAN']??'')==='dashboard');
        check((int)($_SERVER['CONTENT_LENGTH']??0)<3000000);
        $body=json_decode(file_get_contents('php://input'),true,16,JSON_THROW_ON_ERROR);
        check(is_array($body));
    }
    $db->beginTransaction();
    session_start(['use_strict_mode'=>1,'cookie_httponly'=>1,'cookie_samesite'=>'Lax','cookie_secure'=>!empty($_SERVER['HTTPS'])]);
    if ($post && $action==='logout') {
        session_destroy();
        respond(['ok'=>true]);
    }
    if ($post && in_array($action,['register','login'],true)) {
        $email=strtolower(field($body,'email',100));
        check(filter_var($email,FILTER_VALIDATE_EMAIL)!==false);
        $pass=$body['password']??'';
        check(is_string($pass) && strlen($pass)>=8 && strlen($pass)<=72 && !str_contains($pass,"\0"));
        if ($action==='register') {
            [$name,$hp,$area,$rt]=profileFields($db,$body);
            try {
                sql($db,'INSERT INTO Pengguna(nama_lengkap,no_telepon,dusun,rt,email,password_hash) VALUES(?,?,?,?,?,?)',
                    [$name,$hp,$area,$rt,$email,password_hash($pass,PASSWORD_DEFAULT)]);
            } catch (PDOException $e) {
                if ($e->getCode()==='23000') respond(['error'=>'Email sudah terdaftar.'],409);
                throw $e;
            }
            $id=(int)$db->lastInsertId();
        } else {
            $account=sql($db,'SELECT id_pengguna,password_hash FROM Pengguna WHERE email=?',[$email])->fetch();
            if (!$account || !password_verify($pass,$account['password_hash'])) respond(['error'=>'Email atau kata sandi salah.'],401);
            $id=$account['id_pengguna'];
        }
        $db->commit();
        session_regenerate_id(true);
        $_SESSION=['id'=>$id];
    }
    $user=sql($db,'SELECT id_pengguna AS id,nama_lengkap AS nama,no_telepon AS hp,dusun,rt,peran,email FROM Pengguna WHERE id_pengguna=?',[$_SESSION['id']??0])->fetch();
    session_write_close();
    if (!$user) respond(['error'=>'Silakan masuk kembali.'],401);
    if (($post && in_array($action,['register','login'],true)) || (!$post && $action==='me')) respond($user);
    $resident=$user['peran']==='Pelanggan';
    if (!$post && $action==='photo') {
        $photo=sql($db,'SELECT foto FROM Laporan_Gangguan WHERE id_laporan=? AND (id_pengguna=? OR ?=1)',
            [$_GET['id']??0,$user['id'],(int)!$resident])->fetchColumn();
        if (!$photo) respond(['error'=>'Foto tidak ditemukan.'],404);
        header('X-Content-Type-Options: nosniff');
        header("Content-Security-Policy: default-src 'none'; sandbox");
        header('Content-Type: '.getimagesizefromstring($photo)['mime']);
        echo $photo;
        exit;
    }
    if ($resident) {
        if (!$post && $action==='my_reports') respond(reports($db,$user['id']));
        if (!$post && $action==='user_dashboard') respond(snapshot($db,$user['id'])+['profile'=>$user]);
        if ($post && $action==='report') submitReport($db,$user,$body);
        if ($post && $action==='profile') {
            $fields=profileFields($db,$body);
            sql($db,'UPDATE Pengguna SET nama_lengkap=?,no_telepon=?,dusun=?,rt=? WHERE id_pengguna=?',[...$fields,$user['id']]);
            $db->commit();
            respond(['ok'=>true]);
        }
        if ($post || $action!=='history') respond(['error'=>'Khusus petugas.'],403);
    } elseif (in_array($action,['user_dashboard','my_reports','report','profile'],true)) {
        respond(['error'=>'Khusus warga.'],403);
    }
    return $body;
}
