"""Ghép các clip highlight thành 1 video: trước mỗi clip là màn chữ 3 s "#n: …" (+ dòng nhỏ: trận · phút).
python -X utf8 tools/make_reel.py                                         →   videos/hl/TONG_HOP_14_highlight.mp4 (REEL bên dưới)
python -X utf8 tools/make_reel.py tools/data/clips/tsubasa_reel.json      →   {"out": …, "items": [[clip, chữ lớn, dòng nhỏ], …]}
clip = tên file trong videos/hl, bản _sach."""
import json, os, subprocess, sys
import imageio_ffmpeg

ROOT = r'C:\Users\admin\Documents\GitHub\TouchlineXI'
FF = imageio_ffmpeg.get_ffmpeg_exe()
os.chdir(ROOT)
OUT = 'videos/hl/TONG_HOP_14_highlight.mp4'
TITLE_S = 3.0
W, H, FPS = 1600, 900, 60

REEL = [
    ('01_dapphat_Beckham_29m_NED-ENG', '#1: Beckham sút phạt 29 m', 'Hà Lan – Anh  ·  phút 57'),
    ('02_dapphat_Koeman_29m_phut89_BRA-NED', '#2: Koeman sút phạt 29 m', 'Brazil – Hà Lan  ·  phút 89'),
    ('03_sutxa_Alvarez_28m_ATM-BAR', '#3: Alvarez sút xa 28 m', 'Atlético – Barcelona  ·  phút 6'),
    ('04_sutxa_Eze_27m_ARS-INT', '#4: Eze sút xa 27 m', 'Arsenal – Inter  ·  phút 83'),
    ('05_tamgiac_ManCity_14chuyen_LIV-MCI', '#5: Man City phối hợp tam giác, 14 đường chuyền', 'Liverpool – Man City  ·  phút 15'),
    ('06_tamgiac_Gullit-Gakpo-Kuyt_BRA-NED', '#6: Tam giác Gullit – Gakpo – Kuyt', 'Brazil – Hà Lan  ·  phút 26'),
    ('07_tatdanhdau_Davies-Kane_PSG-BAY', '#7: Davies tạt, Kane đánh đầu', 'PSG – Bayern  ·  phút 29'),
    ('08_tatdanhdau_Kuyt-Gullit_NED-ENG', '#8: Kuyt tạt, Gullit đánh đầu', 'Hà Lan – Anh  ·  phút 38'),
    ('09_requa3nguoi_kientao_Pele-Kaka_BRA-NED', '#9: Pele rê qua 3 người, kiến tạo cho Kaka', 'Brazil – Hà Lan  ·  phút 37'),
    ('10_requa5nguoi_ghiban_Mayulu_51m_MCI-PSG', '#10: Mayulu rê qua 5 người, dẫn bóng 51 m ghi bàn', 'Man City – PSG  ·  phút 62'),
    ('11_requa5nguoi_ghiban_Felix_ATM-BAR', '#11: Felix rê qua 5 người ghi bàn', 'Atlético – Barcelona  ·  phút 49'),
    ('12_xoac_cuu_tren_vach_vanDijk_LIV-MCI', '#12: van Dijk xoạc cứu bóng trên vạch vôi', 'Liverpool – Man City  ·  phút 30'),
    ('13_xoac_lay_bong_phan_cong_Ferdinand_NED-ENG', '#13: Ferdinand xoạc lấy bóng, phản công ghi bàn', 'Hà Lan – Anh  ·  phút 52'),
    ('14_xoac_lay_bong_phan_cong_Pacho_PSG-BAY', '#14: Pacho xoạc lấy bóng, phản công ghi bàn', 'PSG – Bayern  ·  phút 49'),
]

if len(sys.argv) > 1:
    _cfg = json.load(open(sys.argv[1], encoding='utf-8'))
    OUT = _cfg['out']
    REEL = [tuple(x) for x in _cfg['items']]

FONT = "C\\:/Windows/Fonts/arialbd.ttf"
FONT2 = "C\\:/Windows/Fonts/arial.ttf"
tmp = []
args = [FF, '-y', '-loglevel', 'error']
parts = []
k = 0
for i, (clip, title, sub) in enumerate(REEL):
    t1 = 'videos/hl/_t%02d_a.txt' % i
    t2 = 'videos/hl/_t%02d_b.txt' % i
    open(t1, 'w', encoding='utf-8').write(title)
    open(t2, 'w', encoding='utf-8').write(sub)
    tmp += [t1, t2]
    args += ['-f', 'lavfi', '-t', '%.1f' % TITLE_S, '-i', 'color=c=0x0c1622:s=%dx%d:r=%d' % (W, H, FPS)]
    args += ['-i', 'videos/hl/%s_sach.mp4' % clip]
    parts.append(
        "[%d:v]drawtext=fontfile='%s':textfile='%s':fontcolor=white:fontsize=64:x=(w-tw)/2:y=(h-th)/2-36,"
        "drawtext=fontfile='%s':textfile='%s':fontcolor=0x9fb3c8:fontsize=34:x=(w-tw)/2:y=(h/2)+40,"
        "drawbox=x=(iw-360)/2:y=ih/2+16:w=360:h=3:color=0x3fa34d@1:t=fill,"
        "fade=t=in:st=0:d=0.3,fade=t=out:st=%.2f:d=0.3,setsar=1,format=yuv420p[v%d]" % (k, FONT, t1, FONT2, t2, TITLE_S - 0.3, k))
    parts.append("[%d:v]fps=%d,scale=%d:%d,setsar=1,format=yuv420p[v%d]" % (k + 1, FPS, W, H, k + 1))
    k += 2
flt = ';'.join(parts) + ';' + ''.join('[v%d]' % j for j in range(k)) + 'concat=n=%d:v=1:a=0[out]' % k
args += ['-filter_complex', flt, '-map', '[out]', '-r', str(FPS), '-color_range', 'tv', '-colorspace', 'bt709',
         '-c:v', 'libx264', '-crf', '19', '-preset', 'medium', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', OUT]
r = subprocess.run(args, capture_output=True, text=True, encoding='utf-8', errors='replace')
for t in tmp:
    os.remove(t)
if r.returncode != 0:
    print('LỖI', r.stderr[-3000:])
else:
    print('xong', OUT, '%.1f MB' % (os.path.getsize(OUT) / 1e6))
