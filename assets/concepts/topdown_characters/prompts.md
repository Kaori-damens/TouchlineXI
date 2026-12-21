# Touchline XI — Top-Down Character & Hair Sprite Prompt Pack

## Định hướng Art Direction cho Touchline XI
- **Góc nhìn (Camera):** Chính diện từ trên xuống **90° orthographic bird's-eye view** (khớp hoàn toàn với `scripts/view/pitch_view.gd`), **không nghiêng 3/4 hay isometric**, nhân vật luôn quay mặt hướng **LÊN TRÊN (North/Up)** để Godot dễ dàng xoay `rotation` 360° theo `p.face`.
- **Tỉ lệ đọc vị (Readability):** Thân hình stylized athletic chibi-proportioned (đầu & tóc lớn hơn thực tế ~1.25x so với vai) giúp kiểu tóc, màu áo và hướng vai đọc cực rõ ngay cả khi thu nhỏ ở kích thước 24–48 px trên sân toàn cảnh lẫn khi zoom cận cảnh Highlight (`highlight_mode`).
- **Phong cách (Style):** 2D Sports-Anime cel-shaded hiện đại, viền mực tối sắc nét (crisp dark ink outlines), highlight sáng đỉnh tóc rõ ràng, tương phản tốt trên nền cỏ `#2f7d3a` / `#2a7134`.
- **Thiết kế Modular cho Engine:** Tách phần **thân áo trắng trung tính** (để `modulate` tự động nhuộm màu `T.c1` / `T.c2` của 26 đội) và **lớp tóc rời** gắn lên đầu dựa theo ID/trait hoặc preset ngoại hình cầu thủ.

---

## Prompt 1 — Iconic Hairstyle & Kit Showcase Sheet (`01_topdown_character_showcase.png`)
Dùng để test look-and-feel của 8 cầu thủ nổi bật (Tsubasa, R9, Henry, Ronaldinho, Beckham, Gullit/Seedorf, Messi, Wakabayashi...) nhìn thẳng từ trên xuống trên nền cỏ Touchline XI.

```text
2D game art character design sheet for a top-down tactical football soccer game called Touchline XI, strictly 90-degree orthographic bird-s-eye view straight from directly above, zero isometric tilt, clean stylized modern sports-anime cel-shaded illustration with crisp dark ink outlines, vibrant colors, and soft specular top highlights on hair. Arranged in a neat 2x4 grid of 8 distinct football players all facing UP (north), generously spaced with no overlap, on a clean flat mowed emerald green football pitch turf background (#2f7d3a with subtle lawn stripes) with soft circular drop shadows beneath each player. Slightly stylized athletic chibi-proportioned top-down silhouettes so heads, hair shapes, broad shoulders, jersey collars, arms, and subtle running cleats are instantly readable from directly above. Top row left to right: (1) dynamic jet-black spiky anime hair star midfielder in royal blue and white jersey, (2) iconic buzzcut with small half-moon triangle hair patch at the front forehead in classic Brazil yellow jersey with green trim, (3) sleek shaved bald striker with glossy crown highlight in dark navy blue France jersey, (4) voluminous curly dark-brown long hair tied back with a white headband in red-and-blue vertical striped jersey. Bottom row left to right: (5) stylish swept-back blonde undercut hair in crisp white England jersey, (6) long braided dark dreadlocks fanned slightly behind head in vibrant Netherlands orange jersey, (7) textured wavy medium-short chestnut brown hair in sky-blue and white striped Argentina jersey, (8) athletic goalkeeper wearing bright yellow long-sleeve kit, large white goalkeeper gloves outstretched slightly forward, and a sporty dark cap with spiky hair poking out. High readability game sprite concept sheet, clean vector-like ink linework, no text, no labels, no numbers, no UI overlays.
```

---

## Prompt 2 — Modular Recolorable Body & Hair Sprite Sheet (`02_modular_topdown_parts_sheet.png`)
Dùng để cắt thành từng asset tách lớp trong Godot: thân áo trắng (`modulate` theo màu đội) + 12 mẫu tóc rời nhìn thẳng từ trên xuống.

```text
2D game asset modular sprite sheet for a top-down soccer game, strictly 90-degree orthographic bird-s-eye view directly from above, clean stylized sports-anime cel shading with crisp uniform dark outlines, isolated cleanly on a pure flat solid white background (#FFFFFF) with zero cast shadows, zero text, zero labels, zero grid lines. Generous white padding between every sprite so they can be easily cut out in Godot. Top row: 5 modular recolorable football player base bodies (bald neutral skin tone heads, pure white and light-grey shaded jerseys and shorts ready for color tinting, all facing UP): (1) standing ready pose, (2) sprinting left-foot stride with arms pumping, (3) sprinting right-foot stride, (4) kicking/shooting follow-through pose, (5) goalkeeper ready pose with bright white gloves raised forward. Middle and bottom rows: 12 isolated top-down hair piece sprites (strictly top-down view, floating hair caps only with clean silhouettes, facing UP) arranged in 2 neat rows of 6: jet-black spiky anime hair, classic short fade brown hair, wavy messy medium hair, swept-back blonde undercut, curly voluminous afro, long dark dreadlocks, ponytail with thin sports headband, iconic front-triangle buzzcut, mohawk stripe, long flowing surfer hair, short buzzcut with crisp hairline, sporty goalkeeper visor cap with bangs. Crisp production-ready 2D game sprite sheet, consistent scale across all heads and hair pieces, flat studio lighting from directly above.
```

---

## Prompt 3 — Action Pose Sheet (Sprint / Kick / Slide / GK Dive)
Dùng mở rộng animation frame cho các hành động đặc trưng trong `scripts/view/pitch_view.gd` (bứt tốc, sút bóng, xoạc, thủ môn bay người).

```text
2D game sprite animation sheet for a top-down tactical football game, strictly 90-degree orthographic bird-s-eye view straight from directly above, stylized sports-anime cel-shaded art with crisp dark ink outlines, isolated on pure flat white background (#FFFFFF) with generous padding and zero text or labels. Depicting the same football player (white and navy blue kit, dynamic jet-black spiky anime hair) performing 8 distinct overhead poses facing UP in a neat 2x4 grid: (1) idle ready stance, (2) high-speed sprint stride with leaning torso and trailing arms, (3) sharp dribbling cut with ball at foot, (4) powerful shooting wind-up with right leg swung back, (5) shooting follow-through pose, (6) sliding tackle stretched forward along the ground, (7) header jump reach with arms spread for balance, (8) diving goalkeeper save horizontally with outstretched white-gloved hands. Clear silhouette readability from directly above, consistent character scale, clean vector-like ink linework.
```

---

## Prompt 4 — Live Pitch Readability Mockup (In-Game Gameplay Preview)
Dùng xem trước cảm giác thực tế khi thả nhân vật top-down có tóc vào sân 11v11 Touchline XI (kèm vòng chỉ báo bóng, vệt chạy và chữ tối giản).

```text
In-game screenshot mockup of Touchline XI, a 2D top-down tactical football simulation game viewed strictly 90-degree orthographic straight from above. Mowed emerald green football pitch (#2f7d3a and #2a7134 alternating grass stripes) with crisp white penalty box markings on the right side. 10 stylized top-down cel-shaded anime-sport football players with clearly visible distinct hairstyles (spiky black hair, blonde undercut, bald, curly ponytail, dreadlocks, goalkeeper cap) in royal blue jerseys vs orange jerseys, facing different directions toward the play. A classic black-and-white soccer ball near the penalty arc with a glowing golden curved shot trail, crisp subtle circular shadow under each player, a soft white ring around the ball carrier, clean minimalist tactical passing lines, zero clutter, sharp readable 2D game graphics.
```

---

## Prompt 5 — Strict 90° Flat Overhead Headless Body Sheet (`03_modular_bodies_90deg.png`)
Dùng để xuất bộ 6 thân người không đầu (trục 90° thẳng từ trần nhà nhìn xuống, áo trắng dễ tint màu đội trong Godot) để ghép vừa khít với 12 bộ tóc rời.

```text
2D game asset sprite sheet for a top-down football soccer game, STRICTLY 90-degree flat orthographic overhead bird-s-eye camera looking straight down from directly above the ceiling, zero tilt, zero perspective, no chest or belly or shorts visible, ONLY the top of broad oval shoulders, upper arms, forearms, hands, neck collar, and tips of black soccer cleats peeking out from beneath the shoulders (exact same flat overhead silhouette as classic top-down soccer games). Clean stylized sports-anime cel-shaded art with crisp uniform dark ink outlines, isolated on a pure flat solid white background (#FFFFFF) with zero drop shadows, zero text, zero labels, zero grid lines. Generous white spacing between sprites. Arranged in a neat 2x3 grid of 6 HEADLESS football player bodies (blank round circular collar opening at the center of the shoulders where a separate head will be placed — NO HEAD, NO HAIR) wearing a PURE WHITE neutral short-sleeve jersey with light cool-grey cel shading (ready for recoloring), natural warm peach hands/forearms, and black soccer cleats, ALL facing UP (north): Top row left to right: (1) idle standing athletic shoulders and tucked arms, (2) running left-stride with left black cleat peeking forward and right arm swinging forward, (3) running right-stride with right black cleat peeking forward and left arm swinging forward. Bottom row left to right: (4) powerful kicking pose with right cleat extended forward and shoulders slightly rotated, (5) goalkeeper ready pose with pure white long-sleeve jersey and two large white padded goalkeeper gloves outstretched forward, (6) sliding tackle / diving body stretched forward along the ground facing UP with arms forward. Crisp production-ready 2D game sprite sheet, consistent scale across all 6 poses, flat studio lighting from directly above.
```

---

## Prompt 6 — Hair Pack 1: 12 Legend & Modern Star Hairstyles (`04_hair_pack_legends.png`)
Bộ 12 mẫu tóc rời nhìn thẳng 90° từ trên xuống (hướng lên `-Y`), tách nền trắng để gắn chồng lên đầu bộ thân Kenney: mullet xoăn Maradona, mullet vàng Cruyff, tóc dài vàng Modric/Haaland, búi tóc Bale/Ibra, tóc tết sát da đầu Camavinga/Kounde, tóc xoăn nhuộm chỏm vàng Yamal, vuốt ngược Cristiano/Ramos, rẽ ngôi gọn, tóc đỏ cam Scholes/KDB, tóc bạc anime, tóc dài buộc băng đô đỏ Maldini/Pirlo, hói thái dương Iniesta/Sneijder.

```text
2D game asset sprite sheet of 12 isolated top-down football player hairstyles, strictly 90-degree orthographic bird-s-eye view straight from directly above, ALL 12 hairpieces strictly facing UP (north: forehead/bangs at the TOP edge, back of head/nape/long hair trailing toward the BOTTOM edge). Clean stylized modern sports-anime cel-shaded art with crisp uniform dark ink outlines and subtle glossy top hair highlights, matching a compact round top-down soccer character head. Isolated cleanly on a pure flat solid white background (#FFFFFF) with generous white spacing between every hairpiece, zero cast shadows, zero heads or faces or necks or bodies attached (floating hair caps only), zero text, zero numbers, zero grid lines. Arranged in a neat 2x6 grid of consistent crown size. Top row left to right: (1) thick voluminous dark-black curly mullet flowing slightly toward the bottom, (2) classic 1970s sandy-blonde feathered mullet flowing down the back, (3) long straight golden-blonde hair parted in the middle flowing back down, (4) sleek dark brown topknot man-bun tied tightly near the back crown with subtle shaved sides, (5) neat tight dark-black cornrow braids running cleanly from front to back, (6) short dark tapered hair with bright bleached blonde curly sponge-twists on top. Bottom row left to right: (7) sleek glossy jet-black swept-back pompadour taper, (8) classic neat side-parted dark chestnut brown hair, (9) vibrant copper-ginger red short textured messy hair, (10) icy silver-white messy anime spiky hair, (11) long straight jet-black hair swept back behind a thin red sports headband across the forehead, (12) classic veteran short dark-brown hair with slightly receding hairline at the front temples. Crisp production-ready 2D game sprite sheet, flat top lighting.
```

---

## Prompt 7 — Hair Pack 2: 12 Expressive & Sports-Anime Hairstyles (`05_hair_pack_styles_anime.png`)
Bộ 12 mẫu tóc rời phong cách cá tính & anime bóng đá: afro vàng khổng lồ, dreadlock chấm vàng, high-top vuông, mohawk bạch kim, tóc nhọn dữ dằn kiểu Hyuga, undercut bạch kim, đầu đinh bạch kim Foden, xù dài Puyol/Cucurella, mái rẽ mềm Pedri/Mitoma, khăn bandana buộc đầu, tóc nhọn đỏ rực, và mũ lưỡi trai đen thủ môn Wakabayashi.

```text
2D game asset sprite sheet of 12 isolated top-down football player hairstyles, strictly 90-degree orthographic bird-s-eye view straight from directly above, ALL 12 hairpieces strictly facing UP (north: forehead/bangs/cap visor pointing UP at the TOP edge, back hair/tails/ties trailing toward the BOTTOM edge). Clean stylized modern sports-anime cel-shaded art with crisp uniform dark ink outlines and subtle glossy top hair highlights, matching a compact round top-down soccer character head. Isolated cleanly on a pure flat solid white background (#FFFFFF) with generous white spacing between every hairpiece, zero cast shadows, zero heads or faces or necks or bodies attached (floating hair caps only), zero text, zero numbers, zero grid lines. Arranged in a neat 2x6 grid of consistent crown size. Top row left to right: (1) huge fluffy bright golden-blonde curly afro, (2) medium dark dreadlocks with bleached golden-blonde tips trailing toward the bottom, (3) crisp dark geometric flat-top high-top fade, (4) bold bleached platinum-blonde spiked mohawk crest down the center, (5) wild fierce dark navy-black swept-back spiky sports-anime hair, (6) sharp icy platinum-white swept-back undercut. Bottom row left to right: (7) clean bleached platinum-blonde short buzzcut, (8) thick shaggy wild dark-brown curly mop hanging down the back, (9) soft jet-black fluffy curtain bangs parted slightly in the front, (10) cool dark-red sports bandana headwrap tied at the back with two short fabric tails trailing down, (11) fiery crimson-red dynamic spiky sports-anime hair, (12) sleek dark charcoal-black goalkeeper baseball cap with curved visor pointing straight UP and dark spiky bangs peeking out the back. Crisp production-ready 2D game sprite sheet, flat top lighting.
```
