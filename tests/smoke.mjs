// Run against a private demo instance. Uses AMAN-01 and restores normal mode.
import assert from "node:assert/strict";
const base = process.argv[2] || "http://127.0.0.1:8077/";
const node = "AMAN-01";
async function api(action, body, expected=200) {
  const response = await fetch(new URL("api/index.php?action="+action,base),body?{
    method:"POST",headers:{"Content-Type":"application/json","X-AMAN":"dashboard"},body:JSON.stringify({node,...body})
  }:{});
  const result = await response.json();
  assert.equal(response.status,expected,JSON.stringify(result).slice(0,100));
  return result;
}
const mode = mode=>api("simulation",{mode});
const current = async ()=>(await api("dashboard")).nodes.find(n=>n.id===node);
const active = async ()=>(await api("dashboard")).alerts.filter(a=>a.nodeId===node&&!a.closed);
assert.equal((await api("health")).nodes,20);
assert.equal((await current()).mode,"normal","Reset AMAN-01 before testing");
try {
  await api("readings",{flow:-1,pressure:2},422);
  await api("thresholds",{flowNormalMin:22},422);
  await mode("warning");
  assert.equal((await current()).status,"Waspada");
  const [{id}]=await active();
  await api("handle",{id,mode:"cek",note:"Uji lapangan"});
  assert.equal((await active())[0].stage,"Diproses");
  await mode("leak");
  await mode("leak");
  const alerts=await active();
  assert.equal(alerts.length,1);
  assert.equal(alerts[0].stage,"Belum Ditangani");
  assert.equal(alerts[0].severity,"Bermasalah");
  const n=await current();
  const history=await api("history&node="+node+"&range=24h");
  assert.ok(history.rows.length);
  if(!history.bucketMinutes) assert.equal(+history.rows.at(-1)[2],n.pressure);
  await api("handle",{id,mode:"perbaikan",note:"Uji selesai"});
  assert.equal((await active()).length,0);
  assert.equal((await current()).status,"Normal");
  console.log("OK • health, validation, dispatch, escalation, deduplication, history, recovery");
} finally { await mode("normal"); }

