"""Quay + dựng clip highlight TouchlineXI.
python -X utf8 tools/recording/make_clips.py tools/data/clips/highlights_2026-11-16.json [chỉ_tên1,tên2]
Mỗi spec: {name, home, away, seed, frm, until, tg (giây mô phỏng khoảnh khắc chính: bàn / pha cứu), rep (giây mô phỏng bắt đầu replay), [rep_end], cap (chú thích đầu clip)}
Ra videos/hl/<name>_sach.mp4 + _phantich.mp4: phần chính (từ frm) + phát lại 0.5x (rep → bàn + 1.2 s)."""
import json, os, re, subprocess, sys
from media_runtime import ROOT, GODOT, FF

os.chdir(ROOT)
os.makedirs('videos/hl', exist_ok=True)
specs = json.load(open(sys.argv[1], encoding='utf-8'))
only = set(sys.argv[2].split(',')) if len(sys.argv) > 2 else None

for sp in specs:
    if only and sp['name'] not in only:
        continue
    for v in sp.get('vers', ('sach', 'phantich')):
        base = 'videos/hl/%s_%s' % (sp['name'], v)
        if os.path.exists(base + '.mp4'):
            print('đã có', base)
            continue
        cmd = [GODOT, '--path', '.', '--write-movie', base + '.avi', '--fixed-fps', '60', '--script', 'tools/recording/record.gd', '--',
               'home=' + sp['home'], 'away=' + sp['away'], 'seed=%d' % sp['seed'], 'half=%s' % sp.get('half', 180), 'fps=60',
               'from=%.1f' % sp['frm'], 'until=%.1f' % sp['until'], 'end=0.5']
        cmd += ['hcoach=' + sp.get('hcoach', 'auto'), 'acoach=' + sp.get('acoach', 'auto'),
                'flair=' + ('1' if sp.get('flair', False) else '0'), 'ballmodel=' + str(sp.get('ball_model', 1))]
        if v == 'phantich':
            cmd.append('layer')
        r = subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8', errors='replace')
        if not os.path.exists(base + '.avi'):
            print('KHÔNG QUAY ĐƯỢC', sp['name'], v, r.stdout[-800:], r.stderr[-800:])
            continue
        # Giây video = giây mô phỏng − from + 1.5 (5 khung dựng + intro 1.5 s); mốc "BÀN … video" từ Engine.get_frames_drawn()
        # đôi khi lệch ~0.9 s so với file thật → chỉ in để đối chiếu, không dùng.
        off = 1.5 - sp['frm']
        vg, sg = sp['tg'] + off, sp['tg']
        marks = re.findall(r'BÀN \S+\s+video ([\d.]+) s · mô phỏng ([\d.]+) s', r.stdout)
        a = max(0.0, sp['frm'] + off - 0.4)
        b = sp['rep'] + off
        c = sp['rep_end'] + off if 'rep_end' in sp else vg + 1.2   # replay tới khoảnh khắc chính + 1.2 s (hoặc rep_end)
        cap = 'videos/hl/cap_%s.txt' % sp['name']
        open(cap, 'w', encoding='utf-8').write(sp['cap'])
        font = "C\\:/Windows/Fonts/arialbd.ttf"
        if sp.get('no_replay'):
            # Clip chọn không phát lại: chỉ giữ đoạn chính
            flt = ("[0:v]scale=in_range=pc:out_range=tv,format=yuv420p,trim=start=%.2f,setpts=PTS-STARTPTS,"
                   "drawtext=fontfile='%s':textfile='%s':fontcolor=white:fontsize=30:box=1:boxcolor=black@0.55:boxborderw=10:x=(w-tw)/2:y=92:enable='lt(t,4)'[v]") % (a, font, cap)
        else:
          flt = ("[0:v]scale=in_range=pc:out_range=tv,format=yuv420p,split[m0][r0];"
               "[m0]trim=start=%.2f,setpts=PTS-STARTPTS,drawtext=fontfile='%s':textfile='%s':fontcolor=white:fontsize=30:box=1:boxcolor=black@0.55:boxborderw=10:x=(w-tw)/2:y=92:enable='lt(t,4)'[a];"
               "[r0]trim=start=%.2f:end=%.2f,setpts=2.0*(PTS-STARTPTS),drawtext=fontfile='%s':text='REPLAY  0.5x':fontcolor=white:fontsize=30:box=1:boxcolor=black@0.55:boxborderw=10:x=(w-tw)/2:y=92[b];"
               "[a][b]concat=n=2:v=1:a=0[v]") % (a, font, cap, b, c, font)
        r2 = subprocess.run([FF, '-y', '-loglevel', 'error', '-i', base + '.avi', '-filter_complex', flt, '-map', '[v]',
                             '-color_range', 'tv', '-colorspace', 'bt709', '-c:v', 'libx264', '-crf', '18', '-pix_fmt', 'yuv420p',
                             '-movflags', '+faststart', base + '.mp4'], capture_output=True, text=True, encoding='utf-8', errors='replace')
        if r2.returncode != 0:
            print('FFMPEG LỖI', sp['name'], r2.stderr[-1500:])
            continue
        os.remove(base + '.avi')
        os.remove(cap)
        print('xong %s · mốc video %.1f s (mô phỏng %.1f) · chính từ %.1f · replay %.1f→%.1f · %.1f MB · bàn trong clip %s' % (
            base, vg, sg, a, b, c, os.path.getsize(base + '.mp4') / 1e6, marks), flush=True)
