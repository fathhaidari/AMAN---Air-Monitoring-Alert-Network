<?php
header('Cache-Control: no-store');
require dirname(__DIR__).'/server/core.php';
try {
    $areas=array_unique(array_column(sensors(db()),'dusun'));
} catch (Throwable $e) {
    http_response_code(503);
    exit('Database AMAN belum siap. Muat ulang sebentar lagi.');
}
?>
<!doctype html>
<html lang="id"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Masuk • AMAN</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#eff6f9;color:#132e42;font:16px system-ui;min-height:100vh;display:grid;place-items:center;padding:20px}
main{width:min(100%,430px);padding:32px;background:white;border:1px solid #d5e4eb;border-radius:22px;box-shadow:0 14px 48px #1234}
strong{color:#007887;letter-spacing:3px}h1{font-size:26px}label{display:block;margin:12px 0;font-size:14px}
input,select,button{font:inherit;width:100%;padding:12px;border:1px solid #b6cbd6;border-radius:9px;margin-top:5px}
button{cursor:pointer;background:#12394c;color:white;border:none;font-weight:600}button[type=button]{background:white;color:#007380}
#msg{color:#a32421;font-size:14px}
</style>
<main><strong>AMAN</strong><h1 id="title">Masuk ke AMAN</h1>
<form id="auth">
<label>Email<input type="email" name="email" required maxlength="100" autocomplete="username"></label>
<label>Kata sandi<input name="password" type="password" required minlength="8" maxlength="72" autocomplete="current-password" placeholder="Minimal 8 karakter"></label>
<section hidden id="extra">
<label>Nama lengkap<input name="nama" maxlength="100" autocomplete="name" required disabled></label>
<label>No. HP<input name="hp" type="tel" pattern="[+]?[0-9 ]{9,16}" placeholder="081234567890" required disabled></label>
<label>Dusun<select name="dusun" required disabled><option value="">Pilih dusun</option>
<?php foreach($areas as $area): ?><option><?=htmlspecialchars($area)?></option><?php endforeach ?>
</select></label>
<label>RT / RW (opsional)<input name="rt" maxlength="60" disabled></label>
</section>
<p id="msg" role="alert"></p><button id="send">Masuk</button>
<button type="button" id="toggle">Daftar sebagai warga</button></form></main>
<script>
const form=document.querySelector('#auth'), extra=document.querySelector('#extra'), msg=document.querySelector('#msg');
const send=document.querySelector('#send'), toggle=document.querySelector('#toggle');
function enter(user){location.replace(user.peran==='Pelanggan'?'AMAN_USER.HTML':'AMAN_PROJECT.html')}
fetch('api/index.php?action=me').then(r=>r.ok?r.json():null).then(u=>u&&enter(u)).catch(()=>{});
toggle.onclick=()=>{
 extra.hidden=!extra.hidden;
 extra.querySelectorAll('input,select').forEach(e=>e.disabled=extra.hidden);
 form.elements.password.autocomplete=extra.hidden?'current-password':'new-password';
 document.querySelector('#title').textContent=extra.hidden?'Masuk ke AMAN':'Daftar sebagai warga';
 send.textContent=extra.hidden?'Masuk':'Daftar';
 toggle.textContent=extra.hidden?'Daftar sebagai warga':'Sudah punya akun? Masuk';
 msg.textContent='';
};
form.onsubmit=async e=>{
 e.preventDefault();send.disabled=true;
 try{
  const r=await fetch('api/index.php?action='+(extra.hidden?'login':'register'),{method:'POST',headers:{'X-AMAN':'dashboard','Content-Type':'application/json'},body:JSON.stringify(Object.fromEntries(new FormData(form)))});
  const data=await r.json();
  if(r.ok)enter(data);else msg.textContent=data.error;
 }catch{msg.textContent='Server tidak dapat dihubungi.'}finally{send.disabled=false}
};
</script></html>
