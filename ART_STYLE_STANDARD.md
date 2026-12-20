# Standar & Patokan Art Style Studio (Lintas Genre)

Dokumen ini adalah **referensi kanonik art style studio** yang dibangun dari fondasi visual **"Warm, Cozy & Cute" (Cozy Toy Diorama)** untuk **Godot 4.x (renderer `gl_compatibility` / WebGL2 / Android kelas menengah-bawah)** dan dirancang fleksibel agar dapat dipakai lintas genre tanpa kehilangan ciri khas visual yang sama.

---

## 0. Ringkasan Cepat (Untuk Ditempel ke `AGENTS.md` / Instruksi AI)

```yaml
studio_art_identity: "Cozy Toy Diorama" — low-poly bulat-empuk, warna solid hangat, siluet terbaca di mobile
target_engine: Godot 4.x (gl_compatibility), Unity URP/Mobile tanpa PBR berat, atau WebGL2
core_constants:
  character_height_m: 0.90        # patokan skala seluruh dunia & prop
  counter_work_surface_m: 0.42    # tepat di bawah garis dada chibi (0.44 m)
  tile_grid_m: 0.50               # 1 ubin logika = 0.5 x 0.5 m
  geometry_style: Box, Cylinder(10), Sphere(12x6), Capsule(10x4), Torus(12x8), RoundedSlab(44t), Lathe(<=32)
  tris_budget_per_object: 500..2000   # prop kecil <300 tris
  textures_3d: tidak ada pada permukaan 3D (pola dibuat dari geometri & vertex color sRGB)
  material_3d: StandardMaterial3D, per-pixel, diffuse Lambert, specular SchlickGGX, roughness 0.85 (bulat 0.90)
  shadows: fake disc shadow di lantai (tanpa real-time shadow map), tanpa SSAO / glow / fog
  msaa_3d: mati/opsional di mobile (0), 2x-4x di desktop
modular_slots_per_game:
  - camera_preset: [ISOMETRIC_DIORAMA, ACTION_FOLLOW, SIDE_OR_TOPDOWN, PERSPECTIVE_WORKBENCH]
  - mood_palette: [GOLDEN_COZY, FRESH_OUTDOOR, URBAN_WORKSHOP, WARM_TWILIGHT, HIGH_CONTRAST_ARENA]
  - ui_skin: [COZY_SOFT, POP_COMIC_STICKER, MINIMALIST_FLAT]
  - asset_pipeline: [PURE_PROCEDURAL, PREBAKED_TOOL_SKELETAL, HYBRID_RUNTIME]
```

---

## 1. Lima Pilar Identitas (Hal yang TIDAK Boleh Berubah)

Apa pun genre gamenya, proyek harus menjaga 5 pilar ini agar tetap terasa lahir dari satu studio yang sama:

1. **Siluet Bulat-Empuk (*Toy-Like Chubby Proportions*):**
   Bentuk dasar disederhanakan, agak bantet, dan tepinya dipangkas (*bevel / rounded slab*) atau dibulatkan (*sphere / capsule / lathe*). Hindari objek balok bersudut tajam 90° mentah dan hindari prop realis yang terlalu tipis untuk layar ponsel.
2. **Permukaan Solid Bersih Tanpa Tekstur Foto:**
   Permukaan 3D menggunakan warna solid per bagian lewat **vertex color** (ruang sRGB). Pola seperti papan catur, ubin, garis jalan, maupun tirai dibangun dari pembagian segmen geometri, **bukan file tekstur `.png`/`.jpg`**.
3. **Skala Terikat ke Karakter Chibi `0.90 m`:**
   Ukuran seluruh bangunan, kendaraan, musuh, perabot, dan arena diturunkan secara matematis dari tinggi karakter standar `0.90 m`, bukan kira-kira bebas.
4. **Cahaya Lembut & Bayangan Palsu (*Performance-First*):**
   Dunia diterangi secara merata dan hangat tanpa *shadow map* mahal, tanpa *SSAO*, tanpa *fog*, dan tanpa *full-screen bloom/glow*. Bayangan objek di tanah memakai cakram gelap transparan datar (*fake shadow disc*).
5. **Hirarki Keterbacaan & Ramah Buta Warna:**
   Latar belakang dan tepi dunia selalu dibuat lebih lembut/redup daripada objek yang bisa berinteraksi dengan pemain. Status penting (bahaya, HP, waktu kritis, progres) tidak boleh hanya dibedakan oleh warna merah vs hijau, tetapi harus memiliki beda tingkat kecerahan (*luminance*), panjang/ukuran, atau ikon pendukung.

---

## 2. Pemilihan Preset Kamera per Genre

Semua jarak kamera tetap memakai satuan **meter** yang terikat ke karakter `0.90 m`. Setiap game **wajib** memilih preset utamanya dan mengunci aturan **HUD Safe Inset** (fokus kamera digeser sedikit agar area aksi berada bersih di antara HUD atas dan HUD bawah).

### 2.1 Tabel Preset Kamera Resmi

| Kode Preset | Cocok Untuk Genre | Proyeksi & Sudut | Lebar / FOV Acuan | Aturan Khusus |
|---|---|---|---|---|
| **`ISOMETRIC_DIORAMA`** | Tycoon, Idle Bakery/Shop, Management, Simulasi Kerja, Strategy/Grid Builder | Ortografis (`KEEP_WIDTH`), `yaw 45°`, `pitch 35°`, jarak `30 m` | Lebar dunia `6.8 m` (zoom `5.6–11.0 m`) | **Dollhouse cutaway:** dinding/pagar yang berada di sisi depan kamera (`z = 0`, `x = 0`) dipotong rendah (`~0.16 m`) agar isi ruangan terbaca. |
| **`ACTION_FOLLOW`** | Brawler, Fishing + Duel, Action RPG Mini, Party Arena, Co-op Top-Angle | Ortografis `45°/35°` atau Perspektif sempit (`fov 35°–42°`) | `5.8–8.5 m` (ortografis) | Boleh memakai **Cinematic Override** saat momen klimaks (zoom dekat, sedikit orbit yaw/pitch, *roll* maks `±3°`, serta trauma *micro-shake* yang otomatis mati pada mode *Reduced Motion*). |
| **`SIDE_OR_TOPDOWN`** | Platformer 2.5D, Side-Scrolling Runner, Beat-'em-Up Jalanan, Arcade | Ortografis atau `fov 28°–36°`; `yaw 0°–10°`, `pitch 10°–20°` (side) atau `pitch 55°–75°` (top-down) | Lebar tampak `7.0–10.0 m` | Beri sedikit kemiringan `pitch` agar ketebalan atap, jalan, dan volume bulat karakter tetap terlihat 3D (tidak tampak seperti sprite gepeng 2D). |
| **`PERSPECTIVE_WORKBENCH`** | Minigame close-up (tambal ban, merakit, memasak, puzzle 3D jarak dekat) | Perspektif (`PROJECTION_PERSPECTIVE`) dalam `SubViewport` terpisah | `fov 42°–52°`, kamera menunduk ke bidang kerja | Memberi rasa taktil & fokus tangan-alat yang jelas saat pemain melakukan interaksi sentuh/drag langsung. |

### 2.2 Rumus Posisi Kamera Diorama Standar

```gdscript
# Posisi ortografis klasik memandang dari kuadran depan-kiri (-X, -Z) ke (+X, +Z)
var yaw := deg_to_rad(45.0)
var pitch := deg_to_rad(35.0)
var offset := Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch)) * 30.0
cam.global_position = focus + offset
cam.look_at(focus, Vector3.UP)
```

---

## 3. Skala Dunia, Proporsi Karakter & Objek Lintas Genre

### 3.1 Karakter Humanoid Chibi Standar (`0.90 m`)

| Bagian Tubuh | Proporsi & Ukuran Baku | Aturan Desain |
|---|---|---|
| **Tinggi total** | `0.90 m` (skala `1.0`) | Anak-anak `0.72–0.78 m`, bos/karakter bertubuh besar `1.05–1.25 m` (atau `1.6x–3.0x` untuk bos monster). |
| **Kepala** | `~42%` tinggi (`0.205 × 0.19 × 0.196 m` elipsoid) | Beri jarak dagu ke mata `~45%` tinggi kepala agar wajah imut dan ekspresi jelas dari kamera jauh. |
| **Wajah & Rambut** | Mata bulat/elips gelap, alis tegas, pipi `#FF9AA2` | **HARUS:** poni rambut dan tepi depan topi berhenti di atas garis alis agar ekspresi marah/senang/kaget tetap terbaca. |
| **Torso** | `~30%` tinggi (`lathe` perut empuk & bahu landai) | Garis dada / bahu di `y = 0.44 m`. Batas warna celana, sabuk, dan baju dibuat dari sepasang titik profil `lathe` yang rapat agar garis warnanya tegas. |
| **Lengan & Kaki** | Lengan `0.15 m` (radius `0.046 m`), Kaki `0.17 m` (radius `0.058 m`) | Tangan & kaki berbentuk kapsul/bulat tanpa jari-jemari kecil. |

### 3.2 Penyesuaian Skala Objek Non-Human (Agar Terbaca di Layar HP)

Objek kecil di dunia nyata tidak boleh memakai skala 1:1 jika terlalu kecil di layar portrait ponsel (`390–720 px`):

- **Ikan, makanan, alat tangan, koin, item drop:** besarkan `1.3x` hingga `2.5x` ukuran nyata agar siluetnya jelas saat melayang, jatuh, atau dipegang tangan chibi.
- **Kendaraan (motor, gerobak, mobil, perahu):** gunakan proporsi **die-cast / mainan bantet** (`wheelbase` pendek, roda berdiameter besar & tebal `~0.28–0.40 m`, bodi sedikit membulat di ujung, tinggi pengendara duduk proporsional dengan `0.90 m`).
- **Arsitektur & Arena:**
  - 1 ubin logika = `0.50 × 0.50 m`.
  - Meja kasir / tempat interaksi berdiri = tinggi permukaan maks `0.42 m` (di bawah dada karakter `0.44 m`).
  - Tinggi dinding penuh (untuk ruangan tertutup) = `1.80 m – 2.50 m` tergantung luas ruang.

---

## 4. Geometri, Anggaran Poligon & Aturan Mesh

### 4.1 Tabel Primitif & Batas Segmen

Engine bawaan (seperti bola `64×32` Godot) dilarang dipakai mentah karena terlalu berat di WebGL2 / HP murah:

| Primitif | Segmen Maksimal | Perkiraan Segitiga | Penggunaan Khas |
|---|---|---|---|
| **Box** | `1×1×1` (tanpa subdivisi) | `12` | Lantai dasar, fondasi tersembunyi |
| **Rounded Slab** | 6 sisi + 12 pita bevel + 8 sudut (`bevel <= 90%` setengah sisi terkecil) | `44` | Tulang punggung meja, mesin, bodi kendaraan, papan nama, bantal, roti |
| **Cylinder / Kerucut** | `10` segmen radial, `1` ring | `~40` | Tiang, pipa, ban/pelek luar, botol, pohon batang, cangkir |
| **Sphere** | `12` segmen radial × `6` ring *(Auto-LOD objek kecil/jauh: `6×3`)* | `~144` (`~36` LOD) | Kepala, dedaunan/semak, buah, lampu bulat, tangan |
| **Capsule** | `10` segmen radial × `4` ring (`6` radial untuk anggota gerak) | `~160` | Lengan, kaki, sosis, ikan, pegangan |
| **Torus** | `12` ring × `8` segmen | `~192` | Ban kendaraan, donat, pelampung, selang gulung |
| **Lathe** | `3–32` segmen radial, lipatan `> 40°` dibiarkan tegas (*hard crease*) | Bervariasi | Torso chibi, mangkuk, vas, topi, tangki, piala |

### 4.2 Aturan Penggabungan (`MeshBake`) & Performa

- **Anggaran per objek komposit:** `500–2.000` segitiga.
- **Gabungkan elemen statis menjadi satu mesh berwarna verteks per material:** sebuah meja atau motor yang terdiri dari 15 bagian di-bake menjadi 1–3 surface (`ArrayMesh`), bukan 15 node `MeshInstance3D` terpisah.
- **Pisahkan hanya bagian yang bergerak:** roda yang berputar, pintu yang membuka, anggota tubuh karakter, atau jarum pengukur.
- **Cache prototipe:** buat mesh sekali, lalu instansiasi ulang (`MeshInstance3D.mesh = cached_mesh`).
- **Dilarang membaca balik mesh dari GPU (`surface_get_arrays` dll.) di runtime** karena di WebGL operasi tersebut sinkron dan menyebabkan frame tersendat.

---

## 5. Material, Shader & Aturan Tekstur 3D

```gdscript
static func make_standard_material(rough := 0.85, metal := 0.0, emis := Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.albedo_color = Color.WHITE
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.5
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.cull_mode = BaseMaterial3D.CULL_BACK
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	if emis != Color.BLACK:
		m.emission_enabled = true
		m.emission = emis
	return m
```

- **Nilai Roughness & Metal Standar:**
  - Matte mainan (kayu, dinding, kain, plastik, kue, tanah): `roughness = 0.85`, `metallic = 0.0`.
  - Kulit & bagian bulat/organik (karakter, ikan, dedaunan): `roughness = 0.90`, `metallic = 0.0`.
  - Logam lembut (krom mainan, alat bengkel, kaleng): `roughness = 0.45–0.55`, `metallic = 0.45` (hindari cermin `roughness 0.0` yang terlihat kotor tanpa reflection probe).
  - Kaca / cairan transparan / garis UI 3D: **`SHADING_MODE_UNSHADED` + `transparency = ALPHA`** (transparan yang menerima cahaya menyebabkan kompilasi shader paling berat di mobile/WebGL2).
- **Batasi variasi shader (`<= 12–16` material dibagi pakai per scene)** agar tidak ada lag kompilasi shader di tengah permainan.
- **Pengecualian Teks / Papan Nama di Dunia 3D:** gunakan `Label3D` dengan outline (bawaan atau font UI game) atau tekstur hasil *bake* `SubViewport` prosedural ke sebuah quad statis — jangan memasukkan file foto/bitmap eksternal untuk tekstur model 3D.

---

## 6. Sistem Warna & Mood Lintas Genre

### 6.1 Palet Induk Studio (Wajib Ada di Setiap Game)

Gunakan hex dasar ini sebagai jangkar warna kulit, cahaya, kayu, logam hangat, dan aksen pastel agar seluruh game tetap satu DNA:

| Peran Warna | Hex | Penggunaan |
|---|---|---|
| **Latar Krem Vanila** | `#F5E6CA` | Warna dasar kanvas dunia / latar luar (*default cozy*) |
| **Cahaya Keemasan** | `#FFE3A8` | Cahaya matahari utama & ambient hangat |
| **Lampu Hangat / Emisi** | `#FFAA44` | Lampu interior, lampu jalan, indikator menyala |
| **Putih Tepung / Bersih** | `#FFFBF5` | Kain, dinding terang, garis jalan terang, highlight UI |
| **Emas / Karamel Hangat** | `#D9822B` / `#8C4A1E` | Kayu sedang, aksen perunggu, atap/tenda hangat |
| **Cokelat Gelap** | `#5A2E12` | Garis tepi gelap, mata, kayu tua, teks gelap hangat (pengganti hitam pekat `#000000`) |
| **Kuning Mentega / Custard** | `#FCE38A` / `#F9D371` | Cat ceria, marka jalan, aksen lembut |
| **Kayu Pinus & Terakota** | `#C99A62` / `#C4693D` | Furnitur kayu, batu bata, genteng, pot |
| **Pastel Aksen** | `#FFB7B2` / `#B5EAD7` / `#C7CEEA` | Properti pelengkap, cat variasi lembut |
| **Pipi Merona** | `#FF9AA2` | Wajah chibi dan aksen imut |
| **Emas Aksen / Reward** | `#F5B301` | Koin, bintang, piala, ikon premium |
| **Bayangan Palsu** | `rgba(75, 45, 27, 0.30)` | Cakram bayangan (pakai cokelat tua transparan, jangan abu-abu mati) |

### 6.2 Lima Slot Mood untuk Berbagai Genre

Jika genre membutuhkan nuansa selain toko sore yang hangat, geser hanya **warna latar, cahaya lingkungan, dan palet zona** sesuai slot berikut:

1. **`GOLDEN_COZY` (Tycoon, Café, Bakery, Life Sim):**
   Background `#F5E6CA`, `DirectionalLight3D #FFE3A8` (`0.95`), `ambient #FFE3A8` (`0.55`).
2. **`FRESH_OUTDOOR` (Fishing, Petualangan Alam, Farming, Camping):**
   Darat & kayu tetap hangat dari Palet Induk; air memakai spektrum teal lembut (`#ACDCDF` dangkal, `#93CDD6` tengah, `#7DBBCC` dalam) dan vegetasi hijau sage/daun hangat (`#88B86A`, `#A5CE7E`).
3. **`URBAN_WORKSHOP` (Bengkel, Lalu Lintas, Kota, Builder):**
   **Larangan hitam pekat:** aspal/beton memakai cokelat-abu hangat (`#5E544B` – `#7A7065`) dan trotoar krem hangat (`#EAD7B7`), dipadu objek berwarna cerah (oranye kompresor, biru/merah kendaraan) dan opsional `SkyFillLight` biru pucat lembut (`#DCE6F7`, energi `<= 0.25`) agar sisi teduh tidak tampak kotor.
4. **`WARM_TWILIGHT` (Night Shift, Horor-Komedi Ringan, Dungeon Santai):**
   Alih-alih hitam gelap atau biru neon tajam, turunkan latar menjadi plum/cokelat senja hangat (`#C9B6B0` hingga `#4B3842`), turunkan `sun_e` (`0.30–0.45`), lalu naikkan energi `OmniLight3D #FFAA44` (`0.85–1.10`) di area penting pemain sebagai titik fokus aman.
5. **`HIGH_CONTRAST_ARENA` (Brawler, Duel, Tower Defense, Arcade):**
   Lantai arena diratakan ke 1–2 nilai terang lembut berpola papan/ubin tipis (`saturation < 25%`), sementara karakter, proyektil, dan zona bahaya memakai warna paling jenuh (`saturation 65%–85%`) dengan siluet yang langsung terpisah dari lantai.

> **Aturan Opsional Siklus Waktu:** Jika game memiliki jam siang–malam (seperti *Crumbtown* & *Mancing Mania*), ubah hanya warna/energi/elevasi cahaya matahari dan warna latar menggunakan interpolasi `smoothstep`; **material objek tidak boleh diganti-ganti** agar tidak memicu shader baru.

---

## 7. Pencahayaan, Bayangan & Animasi Game Feel

- **Konfigurasi Lampu Default:**
  - `WorldEnvironment`: `BG_COLOR`, `TONE_MAPPER_FILMIC`, `tonemap_white = 1.2` (`1.25` jika butuh highlight lebih terang).
  - `DirectionalLight3D` (Matahari): rotasi standar sekitar `(-48°..-52°, -135°..-158°, 0°)` sehingga menyinari dari arah kamera dan sisi depan karakter/bangunan selalu jelas; `shadow_enabled = false`.
  - `OmniLight3D`: hanya di sumber cahaya nyata (lampu kerja, lentera, kompor) dengan `shadow_enabled = false`.
- **Bayangan Palsu (*Fake Shadow*):**
  - Gunakan mesh cakram gradien radial (pusat alpha `0.30` untuk karakter / `0.42` untuk benda besar, pudar ke `0.0` di tepi) pada `y = 0.004–0.006 m` di atas lantai.
- **Animasi Prosedural & Reaksi Empuk:**
  - Gerakan siklus (berjalan, bernapas, riak air, daun bergoyang) memakai fungsi sinus (`sin` / `cos`).
  - Reaksi interaksi (klik, beli, mendarat, kena pukul, kombo) menggunakan `Tween` **Squash & Stretch** dengan `Tween.TRANS_BACK` + `Tween.EASE_OUT` agar terasa kenyal seperti adonan/karet mainan.
  - Partikel hanya memakai **`CPUParticles3D`** (jumlah partikel dikalikan `particle_scale` perangkat) untuk kompatibilitas WebGL2 & HP kelas bawah.

---

## 8. Standar UI 2D, Tipografi & Tiga Pilihan Skin

### 8.1 Aturan UI Wajib (Berlaku untuk Semua Genre & Skin)

1. **Proporsi Area Layar:** Dalam gameplay normal, HUD tidak boleh menutupi pusat arena/diorama. Gunakan bar tipis di tepi atas dan/atau bawah.
2. **Hit Target Aman (`>= 48×48 pt`):** Meski tombol atau menu didesain berbentuk teks datar tanpa kotak, area sentuhnya (`custom_minimum_size` / margin klik) wajib cukup besar dan tidak memicu aksi secara tidak sengaja saat jari hanya menyentuh lalu menggeser layar (*activate on valid release inside bounds*, atau beri jeda aman).
3. **HUD Anti-Geser / Anti-Overflow:** Angka dinamis (uang, utang, skor, jumlah item, waktu) harus ditempatkan pada slot dengan lebar terencana atau alignment yang terkunci (`fit` / `clip` / pembatasan format ringkas seperti `1,5 jt`) agar tidak pernah terdorong turun menabrak elemen lain saat digit bertambah.
4. **Satu Keluarga Display + Satu Keluarga Body:** Maksimal **2 jenis font** per proyek. Judul/badge bergaya komik/kasual; angka HUD wajib mudah dibaca dalam sekejap (*tabular-friendly* atau tebal bersih).
5. **Pre-warm & Aksesibilitas:** Aktifkan opsi **Reduced Motion** (mematikan goyangan kamera dan squash/stretch berlebih), dan sediakan `ShaderMaterial` sederhana untuk status visual UI jika dibutuhkan (mis. siluet hitam-cokelat `ui_silhouette.gdshader` untuk koleksi yang belum terbuka).

### 8.2 Pilih Tepat 1 UI Skin per Game (Jangan Mencampur Skin)

| Fitur Visual UI | **Skin A: `COZY_SOFT`** *(Default Gaya Hangat)* | **Skin B: `POP_COMIC_STICKER`** *(Aksi / Komedi / Arcade)* | **Skin C: `MINIMALIST_FLAT`** *(Pure Procedural / Padat Data)* |
|---|---|---|---|
| **Referensi Proyek** | *Tukang Tambal Ban Kilat* | *Catch and Brawl (Mancing Mania)* | *Crumbtown (`flat_style = true`)* |
| **Mood Terbaik** | Simulasi santai, kerja/toko, cozy adventure, casual management | Brawler, memancing, kompetisi, mini-game cepat, arcade | Game strategi padat tabel/angka, 100% kode tanpa aset |
| **Border Kartu & Tombol** | Halus `2 px` warna kenari hangat (`#6E4B32`) | Tinta gelap tebal `3 px` warna espresso pekat (`#261812`) | **0 px** (tanpa garis tepi pada kartu & tombol utama) |
| **Bentuk Tombol (3D Lip)** | Bottom lip lembut `5 px` (tertekan `2 px`), radius sudut `18–22 px` | Bottom lip tegas `5 px` (tertekan `2 px`), radius besar `22–26 px` | Datar (`0 px` lip), mengandalkan perubahan warna saat ditekan/hover |
| **Bayangan UI** | Halus & hangat (`shadow_size = 6–8`, warna gelap transparan lembut) | *Hard-offset comic drop shadow* (`shadow_size = 1`, `offset (2, 3)`–`(3, 4)`) | Tidak ada bayangan UI |
| **Palet Kartu & Aksen** | Krem hangat `#FAF4E8`, emerald lembut `#5C9A72`, amber `#E8A444`, coral `#D66853` | Krem terang `#FFFDF8`, kuning cerah `#FFCA3A`, oranye `#FF6B42`, toska `#27A89A` | Krem datar `#FFFCF6` / `#F7ECD7`, warna peran lembut turunan palet dunia |
| **Tipografi Acuan** | `Chewy` (Display/Judul) + `BalsamiqSans` (HUD/Body) | `Chewy` (Display Komik) + `Fredoka` (HUD/Body Bulat) | `ThemeDB.fallback_font` (atau 1 sans-serif bulat ringan) + ikon vektor kode |

---

## 9. Pemilihan Pipeline Produksi & Animasi

| Mode Pipeline | Cara Kerja | Kapan Dipilih |
|---|---|---|
| **Mode 1: `PURE_PROCEDURAL`** | 100% kode GDScript (mesh, audio synth, UI, ikon `_draw()`), **0 file aset eksternal** | Ingin ukuran build terkecil, variasi item/level parametrik masif (Tier 1–5 dari 1 skrip), dan nol ketergantungan impor aset |
| **Mode 2: `PREBAKED_TOOL_SKELETAL`** | Skrip generator `@tool` membake mesh/scene/material/ikon PNG ke `generated/`; karakter boleh memakai **`Skeleton3D` + `AnimationPlayer`** | Genre butuh koreografi animasi kompleks (duel tinju, melempar pancing, kombo aksi) dan ensiklopedia potret 2D pre-rendered |
| **Mode 3: `HYBRID_RUNTIME`** | 3D & material prosedural saat runtime + animasi pivot sendi (tanpa skeleton), bebas memakai **`.ttf`, `.ogg`, dan `SubViewport` quad** | Ingin iterasi cepat pada audio/tipografi komedi serta minigame 3D dinamis tanpa kompleksitas pipeline generator tulang offline |

> **Aturan Silang Pipeline:** Bahkan di **Mode 2 (`Skeleton3D`)**, skeleton hanya menggerakkan mesh low-poly vertex-color berukuran `0.90 m` yang **sama persis** dengan aturan Bab 3–5. Perubahan pipeline **tidak mengubah artstyle**.

---

## 10. Panduan Cepat Pemetaan Lintas Genre

| Genre Game | Preset Kamera | Mood Palette | UI Skin | Pipeline Disarankan | Penekanan Visual Khusus |
|---|---|---|---|---|---|
| **Idle / Tycoon Toko** | `ISOMETRIC_DIORAMA` | `GOLDEN_COZY` | `MINIMALIST_FLAT` / `COZY_SOFT` | Mode 1 / Mode 3 | Dollhouse cutaway, variasi parametrik Tier 1–5 jelas bedanya |
| **Simulasi Pekerjaan / Time Management** | `ISOMETRIC_DIORAMA` + `PERSPECTIVE_WORKBENCH` | `URBAN_WORKSHOP` / `GOLDEN_COZY` | `COZY_SOFT` | Mode 3 | Animasi langkah kerja karakter terlihat nyata (bukan statis), HUD atas bersih tidak menghalangi pelanggan |
| **Fishing / Cozy Exploration** | `ISOMETRIC_DIORAMA` + `ACTION_FOLLOW` | `FRESH_OUTDOOR` | `POP_COMIC_STICKER` / `COZY_SOFT` | Mode 2 / Mode 3 | Kontras tinggi pada pelampung/bayangan air, skala item tangkapan dilebihkan `1.3x–2.5x` |
| **Brawler / Party Arena / Tower Defense** | `ACTION_FOLLOW` | `HIGH_CONTRAST_ARENA` | `POP_COMIC_STICKER` | Mode 2 | Lantai arena rendah saturasi, proyektil & bahaya sangat cerah + *hit-stop* / *squash-stretch* kuat |
| **Platformer 2.5D / Runner / Vehicle Arcade** | `SIDE_OR_TOPDOWN` | `FRESH_OUTDOOR` / `URBAN_WORKSHOP` | `POP_COMIC_STICKER` / `COZY_SOFT` | Mode 2 / Mode 3 | Proporsi kendaraan bantet (*die-cast*), roda besar kontras, latar jauh bergerak paralaks lembut |
| **Puzzle / Board / Tabletop Cozy** | `PERSPECTIVE_WORKBENCH` / `ISOMETRIC_DIORAMA` | `GOLDEN_COZY` / `WARM_TWILIGHT` | `COZY_SOFT` / `MINIMALIST_FLAT` | Mode 1 / Mode 3 | Pencahayaan fokus pada papan tengah, tepi tiap bidak punya bevel `rounded slab` agar terasa seperti balok kayu mainan |

---

## 11. Daftar Periksa (Checklist) Sebelum Rilis / Merge Aset Baru

Sebelum objek, karakter, atau layar UI dianggap memenuhi standar studio:

1. [ ] **Patokan Skala:** Ukuran objek diuji tepat di sebelah karakter chibi `0.90 m` (tinggi meja `<= 0.42 m`, pintu/lorong muat dilewati tanpa terpotong).
2. [ ] **Anggaran Segitiga & Material:** Komposit objek `500–2.000` tris; bagian statis digabung per material (*MeshBake*); tanpa tekstur bitmap/PBR pada permukaan 3D biasa; tanpa *lit transparent material*.
3. [ ] **Siluet dari Kamera Gameplay:** Diuji pada resolusi target (mis. portrait `540×960` / `390×694` atau landscape target) — sisi depan objek langsung terbaca dan tidak tertutup atap/kanopi/dinding.
4. [ ] **Tidak Ada Hitam Pekat & Neon Kasar:** Warna bayangan, outline teks, dan aspal memakai cokelat tua / abu hangat (bukan `#000000` murni), serta warna lantai lebih redup daripada aktor.
5. [ ] **Bayangan Palsu Terpasang:** Karakter dan objek besar yang menyentuh lantai memiliki cakram bayangan transparan di `y = 0.004–0.006 m`.
6. [ ] **Kontras Buta Warna:** Status penting masih mudah dibedakan saat layar dilihat dalam mode hitam-putih (*grayscale*).
7. [ ] **Konsistensi UI Skin:** Seluruh tombol, kartu, dan popup memakai tepat **satu** preset skin (`COZY_SOFT` / `POP_COMIC_STICKER` / `MINIMALIST_FLAT`) dan memakai maks 2 keluarga font berlisensi komersial aman (mis. OFL).
8. [ ] **HUD Aman Angka Panjang:** Angka uang/skor/timer terpanjang tetap rapi di posisinya tanpa mendorong tombol atau memotong teks.
9. [ ] **Warmup Shader & Reduced Motion:** Shader/material yang muncul terlambat sudah dipanaskan saat loading/scene siap, dan efek shake/bounce menghormati toggle *Reduced Motion*.
