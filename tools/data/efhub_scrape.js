// Cào thẻ huyền thoại từ efhub — DÁN TỪNG KHỐI vào tab https://efhub.com (javascript_tool của Browser pane).
// Gọi API từ ngoài trình duyệt bị 403; fetch trong tab efhub thì được. Dữ liệu lớn trả về bằng JSON.stringify(...) →
// harness lưu thành file tool-results → tách bằng extract (xem CLAUDE.md "Đội tuyển huyền thoại").
// Pane bị ẩn → Chrome hãm setTimeout (~1 lần/phút) → sleep qua Web Worker. Rate limit ~20 request liền → 429: giãn ~1 s.

// ── 0. Sleep không bị hãm ────────────────────────────────────────────────────────
const W = new Worker(URL.createObjectURL(new Blob(['onmessage=e=>setTimeout(()=>postMessage(e.data),e.data.ms)'], {type: 'text/javascript'})));
let seq = 0; const waits = {};
W.onmessage = e => { const f = waits[e.data.id]; delete waits[e.data.id]; f && f(); };
window.__sl = ms => new Promise(r => { const id = ++seq; waits[id] = r; W.postMessage({id, ms}); });
window.__get = async u => { for (;;) { const r = await fetch(u); if (r.status === 429) { await __sl(6000); continue; } if (!r.ok) throw new Error(u + ' ' + r.status); await __sl(1000); return r.json(); } };

// ── 1. Danh sách thẻ (không có chỉ số) — quét theo TỪNG mức OVR vì phân trang trôi ──────────
// playerType: 1 Normal · 2 Featured · 3 Trending · 4 Legend · 5 Epic · 6 Highlight · 7 Big Time · 8 Show Time
// Lọc khác: position=CF · playingStyle=<mã> (1 Goal Poacher, 2 Dummy Runner, 3 Fox In The Box, 4 Prolific Winger,
// 5 Classic No. 10, 6 Hole Player, 7 Box To Box, 8 Anchor Man, 9 Destroyer, 10 Extra Frontman, 11 Offensive Wingback,
// 12 Defensive Full-back, 13 Deep-Lying Forward, 14 Creative Playmaker, 15 Build Up, 16 Offensive GK, 17 Defensive GK,
// 18 Roaming Flank, 19 Cross Specialist, 20 Orchestrator, 21 Full-back Finisher, 22 Target Man) · search=<tên>.
// KHÔNG lọc được quốc tịch (countryId/nationality/team bị bỏ qua) → thẻ huyền thoại thường có team = tên đội tuyển,
// còn lại lấy countryId từ chi tiết (bước 2).
window.__L = {};
(async () => {
  for (let n = 40; n <= 100; n++) {
    let page = 1, pages = 1;
    while (page <= pages) {
      const j = await __get(`/api/public/players?playerType=4,5,7,8&minRating=${n}&maxRating=${n}&page=${page}`);
      pages = j.totalPages || 0;
      for (const p of j.players) __L[p.id] = p;
      page++;
    }
  }
  window.__Ldone = true;
})();

// ── 2. Chi tiết (countryId, chỉ số cấp 1, skill, chiều cao…) — 1 thẻ / tên chưa rõ quốc tịch ────
window.__D = {};
(async () => {
  const byName = {};
  for (const p of Object.values(__L)) if (p.playerType !== 8 && (!byName[p.name] || p.overallRating > byName[p.name].overallRating)) byName[p.name] = p;
  for (const p of Object.values(byName)) __D[p.id] = await __get('/api/public/players/' + p.id);
  window.__Ddone = true;
})();
// Xuất cho tools/data/legends.py pick:
// JSON.stringify({L: Object.values(__L), D: Object.fromEntries(Object.entries(__D).map(([k, x]) => [k, {name: x.name, countryId: x.countryId, team: x.team, datapackId: x.datapackId}]))})

// ── 3. Chỉ số MAX CẤP — trang thẻ tự tính (nút MAX rồi SMART). Trang chặn iframe → chuyển trang bằng router Next.js ──
const LABELS = {'Attacking Awareness':'offensiveAwareness','Ball Control':'ballControl','Dribbling':'dribbling','Tight Possession':'tightPossession','Low Pass':'lowPass','Lofted Pass':'loftedPass','Finishing':'finishing','Heading':'heading','Set Piece Taking':'setPieceTaking','Curl':'curl','Defensive Awareness':'defensiveAwareness','Defensive Engagement':'defensiveEngagement','Tackling':'ballWinning','Aggression':'aggression','GK Awareness':'gkAwareness','GK Catching':'gkCatching','GK Parrying':'gkClearing','GK Reflexes':'gkReflexes','GK Reach':'gkReach','Speed':'speed','Acceleration':'acceleration','Kicking Power':'kickingPower','Jumping':'jump','Physical Contact':'physicalContact','Balance':'balance','Stamina':'stamina'};
const readStats = () => { const t = document.body.innerText, st = {}; for (const [l, k] of Object.entries(LABELS)) { const m = t.match(new RegExp('\\n' + l + '\\n(?:\\+\\d+\\n)?(\\d+)')); if (m) st[k] = +m[1]; } return st; };
const mainImg = () => ([...document.querySelectorAll('img')].find(i => i.src.includes('/player_cards/')) || {}).src || '';
const B = () => [...document.querySelectorAll('button')];
window.__readMax = async (id, pos) => {
  if (location.pathname !== '/players/' + id) {
    window.next.router.push('/players/' + id);
    let ok = false;
    for (let t = 0; t < 100 && !ok; t++) { await __sl(150); ok = location.pathname === '/players/' + id && mainImg().includes('/' + id + '_') && B().some(b => b.innerText.trim() === 'SMART'); }
    if (!ok) return {id, err: 'timeout'};
    await __sl(500);
  }
  const lvl1 = readStats();
  B().find(b => b.innerText.trim() === 'MAX')?.click(); await __sl(400);
  B().find(b => b.innerText.trim() === 'SMART')?.click(); await __sl(600);
  const stats = readStats();
  const pb = B().map(b => b.innerText.trim()).find(s => s.startsWith(pos + '\n'));
  return {id, ovrMax: pb ? +pb.split('\n')[1] : null, n: Object.keys(stats).length, lvl1, stats};
};
// Chạy cho danh sách IDS = [[id, pos], …] lấy từ tools/data/legends_picks.json:
// window.__DET = {}; window.__MAX = {};
// for (const [id, pos] of IDS) { __DET[id] = await __get('/api/public/players/' + id); __MAX[id] = await __readMax(id, pos); }
// Xuất cho tools/data/legends.py merge:  JSON.stringify({DET: __DET, MAX: __MAX})
