# Game Design Document (GDD): Tukang Tambal Ban Kilat

* **Versi Dokumen:** 2.0 (AI Autonomous Full-Production Specification)
* **Genre:** Arcade / Rhythm-Timing Tap / Time Management
* **Platform Target:** Android (Fokus Perangkat *Low-End* / RAM 2 GB – 3 GB, target 60 FPS stabil)
* **Game Engine:** Godot Engine 4.2+ (`gl_compatibility` Renderer)
* **Orientasi Layar:** Portrait ($540 \times 960$ piksel, rasio aspek fleksibel 16:9 hingga 21:9)
* **Model Bisnis:** Hybrid Monetization (*AdMob Rewarded & Interstitial + Light IAP*)

---

## 0. Instruksi Eksekusi Mandiri untuk AI Developer (MANDATORY DIRECTIVES)

Dokumen ini adalah **spesifikasi produksi penuh (bukan prototipe/MVP)**. AI yang mengeksekusi dokumen ini wajib mematuhi aturan berikut dari awal hingga akhir:

1. **Eksekusi Berkelanjutan Tanpa Henti (*Continuous Full Build*):** Kerjakan seluruh modul pada **Bagian 9 (Autonomous Execution Pipeline)** secara berurutan dari Tahap 1 hingga Tahap 8 sampai seluruh sistem game, UI, ekonomi, *upgrade*, penyimpanan data, dan *monetization hooks* selesai 100%. Jangan berhenti pada tahap MVP dan jangan meminta konfirmasi di tengah proses sebelum seluruh file proyek selesai dibuat.
2. **Dilarang Menggunakan Placeholder atau `TODO`:** Setiap file `.gd`, `.tscn`, dan `project.godot` harus ditulis secara lengkap, valid, menggunakan *static typing* GDScript 4 (`var x: int = 0`, `func foo() -> void:`), dan langsung dapat dijalankan tanpa galat (*zero runtime/parse errors*).
3. **Aset Visual & Audio Mandiri (*Zero External Dependency Failures*):** Karena tidak ada file `.png` atau `.ogg` eksternal saat kompilasi awal, AI wajib mengimplementasikan generator visual 2D vektor prosedural menggunakan `Polygon2D`, `Line2D`, metode `_draw()`, dan `StyleBoxFlat` bertema cerah dengan garis tepi (*outline*) tebal, serta generator audio prosedural berbasis `AudioStreamGenerator` di dalam `AudioManager.gd` agar seluruh visual dan efek suara langsung berfungsi saat dijalankan.
4. **Kepatuhan Ketat Performa HP Kentang:** Dilarang menggunakan `queue_free()` untuk kendaraan selama sesi permainan berlangsung (wajib menggunakan *Object Pooling*), dilarang mengaktifkan simulasi fisika 2D/3D yang tidak perlu, dan wajib menggunakan *Compatibility Renderer*.

---

## 1. Ringkasan Konsep (High Concept)

### 1.1 Elevator Pitch
**Tukang Tambal Ban Kilat** adalah game *arcade* kasual serba cepat bertema kearifan lokal Indonesia. Pemain berperan sebagai juragan bengkel tambal ban pinggir jalan yang harus memperbaiki ban bocor berbagai jenis kendaraan—mulai dari sepeda onthel, motor ojol yang buru-buru, hingga truk engkel—melalui serangkaian *micro-game* ketukan ritme dan ketepatan waktu sebelum pelanggan kehilangan kesabaran.

### 1.2 Unique Selling Proposition (USP)
1. **Ultra-Ringan (*Potato-Phone Friendly*):** Berjalan mulus pada 60 FPS di perangkat Android kelas bawah dengan ukuran *Android App Bundle* (`.aab`) di bawah $25\text{ MB}$.
2. **Sesi Singkat & Adiktif:** Satu hari kerja berdurasi $60\text{--}90\text{ detik}$, cocok dimainkan di waktu luang.
3. **Tema Relatable & Humoris:** Atmosfer bengkel pinggir jalan khas Indonesia lengkap dengan efek suara komedi, variasi pelanggan lokal, serta sistem *upgrade* peralatan dan dekorasi bengkel.

---

## 2. Core Gameplay Loop & Mekanik Utama

### 2.1 Siklus Permainan (Core Loop)

```text
[Mulai Hari Kerja (Shift 60-90 Detik)]
       │
       ▼
[Kendaraan Datang & Masuk Antrean (Maksimal 3 Slot)]
       │
       ▼
[Eksekusi 3 Tahap Perbaikan Cepat (Baut -> Tambal -> Pompa)]
       │
       ├──► Berhasil ──► Dapat Uang Jasa + Tip ──► Kendaraan Pergi
       │
       └──► Terlalu Lama ──► Kesabaran Habis ──► Pelanggan Kabur (-1 Reputasi)
       │
       ▼
[Waktu Shift Habis / 3 Pelanggan Kabur]
       │
       ▼
[Layar Rekap Harian (Opsi 2x Pendapatan via Rewarded Ad)]
       │
       ▼
[Toko Upgrade & Dekorasi Bengkel] ──► (Ulangi Hari Berikutnya)
```

### 2.2 Tiga Tahap Perbaikan (Micro-Games)

Setiap kendaraan yang berhenti di **Slot 1 (Area Kerja)** wajib melewati 3 tahap perbaikan secara berurutan (kecuali kendaraan `V01` Sepeda Onthel yang melewati Tahap 1). Seluruh kontrol dirancang untuk dimainkan dengan satu ibu jari (*one-thumb play*) pada area interaksi bagian bawah layar ($40\%$ tinggi layar).

#### Tahap 1: Lepas & Pasang Baut (*Rapid Sequence Tap*)
* **Visual:** Ilustrasi velg ban besar muncul di tengah area interaksi dengan sejumlah tombol baut melingkarinya ($2, 4,$ atau $6$ baut tergantung jenis kendaraan).
* **Mekanik:**
  * Baut memiliki nomor urut ($1, 2, 3, \dots, n$). Baut aktif berikutnya disorot dengan warna kuning cerah dan berdenyut ringan.
  * Pemain mengetuk baut sesuai urutan secepat mungkin.
  * Jika pemain memiliki *upgrade* **Kunci Pas Elektrik** level tinggi, peluang *double-bolt* aktif (1 ketukan langsung melepas 2 baut sekaligus).
* **Penalti Kesalahan:** Mengetuk baut yang salah urutan memicu getaran mikro (*screen shake*) dan jeda input selama $0.25\text{ detik}$.

#### Tahap 2: Tambal & Lem Karet (*Timing Sweet-Spot Bar*)
* **Visual:** Bar horizontal selebar $420\text{ px}$ dengan kursor penanda vertikal yang bergerak memantul dari kiri ke kanan secara konstan.
* **Zona Target:**
  * **Zona Merah (Luar):** Gagal menempel.
  * **Zona Hijau (Tengah):** Tambalan berhasil (*Good*).
  * **Zona Emas (Inti Tengah, $20\%$ dari lebar Zona Hijau):** Tambalan sempurna (*Perfect!*), memberikan bonus tip $+25\%$ dari bayaran dasar dan langsung mengisi $25\%$ tekanan awal pada Tahap 3.
* **Mekanik:** Pemain mengetuk area mana saja pada panel Tahap 2 satu kali saat kursor berada di atas Zona Hijau atau Emas.
* **Penalti Kesalahan:** Mengetuk di Zona Merah membekukan kursor selama $0.5\text{ detik}$ dengan indikator warna merah berkedip sebelum bergerak kembali.

#### Tahap 3: Pompa Tekanan Angin (*Hold & Release Gauge*)
* **Visual:** Manometer (pengukur tekanan PSI dari $0$ hingga $50\text{ PSI}$) beserta tombol besar bertuliskan **"TAHAN POMPA"**.
* **Mekanik:**
  * Selama pemain menahan tombol (`button_down`), tekanan naik secara linear dengan kecepatan $28\text{ PSI/detik}$ (ditambah bonus kecepatan dari *upgrade* Kompresor).
  * Pemain harus melepas tombol (`button_up`) tepat saat nilai tekanan berada di dalam **Zona Hijau Tekanan Ideal** (standar: $30\text{ PSI}$ hingga $36\text{ PSI}$, melebar sesuai level *upgrade* Kompresor).
* **Penalti Kesalahan (*Overpressure*):** Jika tekanan melewati batas atas zona hijau ($> 36\text{ PSI}$ + toleransi), ban meledak (*BOOM!*), memicu efek asap dan penalti waktu $1.5\text{ detik}$ sebelum tekanan direset kembali ke $0\text{ PSI}$.

### 2.3 Sistem Antrean & Kesabaran Pelanggan
* Layar menampung maksimal **3 kendaraan** secara bersamaan:
  * **Slot 1 ($x = 380$):** Kendaraan yang sedang dikerjakan.
  * **Slot 2 ($x = 210$):** Antrean pertama.
  * **Slot 3 ($x = 65$):** Antrean kedua.
* **Meteran Kesabaran:** Setiap kendaraan memiliki bar kesabaran di atasnya yang berkurang setiap detik (berubah warna dari Hijau $\rightarrow$ Kuning $\rightarrow$ Merah).
* **Reputasi (Nyawa):** Pemain memulai hari dengan **3 Bintang Reputasi**. Jika kesabaran satu pelanggan menyentuh $0$, pelanggan membunyikan klakson kesal, keluar dari antrean, dan mengurangi $1$ Bintang Reputasi. Jika bintang menyentuh $0$, shift hari itu langsung berakhir (*Bengkel Tutup*).

---

## 3. Variasi Kendaraan & Keseimbangan Kesulitan

### 3.1 Daftar Kendaraan (`VehiclesConfig`)

| ID | Nama Kendaraan | Mulai Hari | Jumlah Baut | Kecepatan Bar Tambal ($\text{px/dtk}$) | Waktu Sabar Dasar ($\text{dtk}$) | Bayaran Dasar ($\text{Rp}$) | Aturan Khusus |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| `V01` | **Sepeda Onthel** | Hari 1 | $0$ | $240$ | $18.0$ | $5.000$ | Langsung masuk ke Tahap 2 (Tambal) tanpa Tahap 1. |
| `V02` | **Motor Matic** | Hari 1 | $2$ | $300$ | $15.0$ | $10.000$ | Kendaraan standar dengan bobot kemunculan tertinggi. |
| `V03` | **Motor Ojol** | Hari 2 | $2$ | $360$ | $10.5$ | $12.000$ | Kesabaran rendah; memberi tip ekstra $+\text{Rp}3.000$ jika selesai saat bar kesabaran $> 50\%$. |
| `V04` | **Mobil Keluarga** | Hari 3 | $4$ | $390$ | $14.0$ | $22.000$ | Membutuhkan $4$ baut standar. |
| `V05` | **Angkot** | Hari 5 | $4$ | $440$ | $11.5$ | $25.000$ | Bar kesabaran berkedip saat di bawah $30\%$. |
| `V06` | **Truk Engkel** | Hari 7 | $6$ | $470$ | $17.5$ | $40.000$ | Membutuhkan $6$ baut; zona hijau pompa $15\%$ lebih sempit. |
| `V07` | **Mobil VIP** | Hari 10 | $4$ | $540$ | $9.5$ | $75.000$ | Bayaran tertinggi; penalti kesalahan di Tahap 2 atau 3 mengurangi $3\text{ detik}$ kesabaran sekaligus. |

### 3.2 Formula Peningkatan Kesulitan (*Difficulty Scaling*)

Berdasarkan variabel hari ke-$D$ ($D \ge 1$):

1. **Durasi Shift Harian ($T_{\text{shift}}$):**
   $$T_{\text{shift}}(D) = \min(90.0, 60.0 + (D - 1) \times 2.0)$$

2. **Interval Kedatangan Kendaraan ($I_{\text{spawn}}$):**
   $$I_{\text{spawn}}(D) = \max(2.2, 5.5 - (D - 1) \times 0.25)$$

3. **Pengali Kecepatan Bar Tambal ($M_{\text{speed}}$):**
   $$M_{\text{speed}}(D) = 1.0 + \min(0.85, (D - 1) \times 0.04)$$

---

## 4. Sistem Progresi, Upgrade & Ekonomi

### 4.1 Daftar Upgrade Peralatan (Maksimal Level 10 per Item)

| ID Upgrade | Nama Item | Efek Per Level ($L \in [1, 10]$) | Formula Biaya ($\text{Rp}$) |
| :--- | :--- | :--- | :--- |
| `wrench_level` | **Kunci Pas Elektrik** | Menambah peluang $10\% \times (L - 1)$ untuk melepas 2 baut dalam 1 ketukan. | $\text{round}(15000 \times 1.55^{L-1})$ |
| `patch_level` | **Lem Karet Vulkanisir** | Memperlebar Zona Hijau & Emas Tahap 2 sebesar $+5\% \times (L - 1)$. | $\text{round}(20000 \times 1.60^{L-1})$ |
| `compressor_level` | **Kompresor Tabung Besar** | Memperlebar zona aman tekanan PSI sebesar $+0.8\text{ PSI} \times (L - 1)$ dan mempercepat laju isi angin $+5\% \times (L - 1)$. | $\text{round}(25000 \times 1.60^{L-1})$ |
| `lounge_level` | **Kursi Tunggu & Es Teh** | Memperlambat penurunan kesabaran kendaraan di Slot 2 & 3 sebesar $5\% \times (L - 1)$. | $\text{round}(18000 \times 1.50^{L-1})$ |
| `tariff_level` | **Tarif Bengkel Resmi** | Meningkatkan seluruh bayaran dasar kendaraan sebesar $+12\% \times (L - 1)$. | $\text{round}(30000 \times 1.70^{L-1})$ |

### 4.2 Kosmetik & Dekorasi Bengkel
Pemain dapat membeli dan memasang item kosmetik yang langsung mengubah warna/bentuk visual bengkel secara prosedural:
* **Tenda Bengkel (`tent`):**
  * `tent_default`: Terpal Biru Standar ($\text{Gratis}$)
  * `tent_pecel`: Tenda Oranye-Kuning Pecel Lele ($\text{Rp}75.000$)
  * `tent_baja`: Kanopi Baja Ringan Merah ($\text{Rp}250.000$)
  * `tent_sultan`: Bengkel Modern Emas-Hitam ($\text{Rp}750.000$)
* **Hewan Peliharaan Bengkel (`pet`):**
  * `pet_none`: Tidak Ada ($\text{Gratis}$)
  * `pet_cat_oyen`: Kucing Oren Tidur — otomatis mengumpulkan bonus tip $+\text{Rp}1.500$ per kendaraan ($\text{Rp}120.000$)
  * `pet_rooster`: Ayam Jago — menambah $+3\text{ detik}$ waktu shift harian ($\text{Rp}300.000$)

---

## 5. Strategi Monetisasi (Hybrid Model)

Seluruh panggilan iklan dibungkus dalam `AdsManager.gd` yang menyediakan mode **Simulation Fallback** (jika plugin AdMob native belum terpasang di editor desktop, tombol iklan tetap berfungsi memberikan hadiah setelah simulasi jeda $0.5\text{ detik}$ untuk keperluan pengujian penuh, dan otomatis memanggil SDK AdMob asli saat diekspor ke Android).

### 5.1 Rewarded Video Ads
1. **Kompresor Turbo (*In-Game Power-Up*):** Tombol petir di HUD kanan atas (*cooldown* $30\text{ detik}$). Menyelesaikan hingga **3 kendaraan aktif di antrean secara instan** dengan status *Perfect!* beserta uang dan tipnya.
2. **Lembur Shift ($+20\text{ Detik}$):** Muncul saat waktu shift habis, memberikan opsi menambah $20\text{ detik}$ waktu kerja (maksimal $1\times$ per shift).
3. **Gaji 2x Lipat (*End-of-Day Multiplier*):** Tombol di layar Rekap Harian untuk menggandakan total pendapatan bersih hari tersebut.
4. **Selamatkan Reputasi (*Revive*):** Muncul saat Bintang Reputasi menyentuh $0$, memulihkan $2$ Bintang Reputasi dan mengisi ulang kesabaran antrean menjadi $100\%$ (maksimal $1\times$ per shift).

### 5.2 Interstitial Ads
* Dipicu saat pemain menekan tombol **"Lanjut ke Toko / Hari Berikutnya"** di layar Rekap Harian.
* **Aturan Perlindungan Pemain Baru:** Tidak ditampilkan pada Hari 1 dan Hari 2 ($D \le 2$). Mulai Hari 3 ($D \ge 3$), ditampilkan setiap pergantian hari kecuali pemain telah membeli IAP `remove_ads`.

### 5.3 In-App Purchase (IAP)
* `remove_ads` (**Bebas Iklan Paksa** — $\text{Rp}19.000$): Mengatur `is_ads_removed = true` dan menonaktifkan seluruh *Interstitial Ads*.
* `sultan_pack` (**Paket Bengkel Sultan** — $\text{Rp}39.000$): Mengatur `is_ads_removed = true`, menambah uang tunai $+\text{Rp}250.000$, membuka `tent_sultan`, dan memberi bonus permanen $+15\%$ lebar zona hijau tambal ban.

---

## 6. Desain Antarmuka (UI) & Game Feel ("Juice")

### 6.1 Tata Letak Layar Gameplay (Viewport $540 \times 960$)

```text
+---------------------------------------+
| [♥♥♥]      [01:00]      [Rp 15.000]   | <-- HUD Atas (y: 0..90)
|                         [⚡ TURBO]    |
+---------------------------------------+
|                                       |
|   [Langit, Awan, Tenda Bengkel]       | <-- Area Bengkel & Antrean
|                                       |     (y: 90..510)
|  [Slot 3]    [Slot 2]     [Slot 1]    |
|  [BarSabar]  [BarSabar]   [BarSabar]  |
+---------------------------------------+
|  [1. BAUT] -> [2. TAMBAL] -> [3. POMPA]| <-- Indikator Tahap (y: 510..560)
+---------------------------------------+
|                                       |
|       AREA INTERAKSI MINI-GAME        | <-- Thumb Zone (y: 560..960)
|    (Baut / Slider Tambal / Pompa)     |
|                                       |
+---------------------------------------+
```

### 6.2 Efek Umpan Balik (*Game Feel*)
* **Floating Text:** Setiap kali mendapatkan uang atau status *Perfect!*, muncul label teks melayang ke atas (`Tween` posisi $Y - 50\text{ px}$ dan modulasi alpha ke $0$ dalam $0.7\text{ detik}$).
* **Micro Screen Shake:** Menggeser `Camera2D.offset` secara acak dalam radius $6\text{ px}$ selama $0.15\text{ detik}$ saat ban meledak atau salah ketuk baut.
* **Dynamic Pitch SFX:** Saat mengetuk baut ke-$i$, naikkan frekuensi nada suara ketukan sebesar $1.0 + (i \times 0.08)$.
* **Haptic Feedback:** Memanggil `Input.vibrate_handheld()` ($25\text{ ms}$ untuk tap baut, $50\text{ ms}$ untuk *Perfect*, $180\text{ ms}$ untuk ban meledak).

---

## 7. Arsitektur Teknis & Kontrak Sinyal (Godot 4.2+)

### 7.1 Pengaturan `project.godot` Wajib
* `rendering/renderer/rendering_method="gl_compatibility"`
* `rendering/renderer/rendering_method.mobile="gl_compatibility"`
* `display/window/size/viewport_width=540`
* `display/window/size/viewport_height=960`
* `display/window/handheld/orientation=1` (Portrait)
* `display/window/stretch/mode="canvas_items"`
* `display/window/stretch/aspect="keep_width"`

### 7.2 Struktur Folder Proyek (`res://`)

```text
res://
├── project.godot
├── autoload/
│   ├── GameManager.gd          # State global, formula ekonomi, upgrade, dan sinyal utama
│   ├── SaveManager.gd          # Simpan/muat JSON terenkripsi ke user://savegame.dat
│   ├── AudioManager.gd         # Sintesis SFX prosedural (AudioStreamGenerator) & kontrol suara
│   └── AdsManager.gd           # Wrapper AdMob & IAP dengan fallback simulasi siap pakai
├── scripts/
│   ├── Main.gd                 # Controller utama gameplay, timer shift, dan alur 3 tahap
│   ├── VehicleNode.gd          # Visual prosedural kendaraan, bar kesabaran, dan animasi tween
│   ├── Stage1Bolts.gd          # Logika & visual prosedural mini-game lepas baut
│   ├── Stage2Patch.gd          # Logika & visual prosedural mini-game slider tambal ban
│   ├── Stage3Pump.gd           # Logika & visual prosedural mini-game pompa tekanan angin
│   └── UIManager.gd            # Controller MainMenu, EndOfDay, Revive, UpgradeShop & Kosmetik
└── scenes/
    └── Main.tscn               # Scene utama tunggal (Single-Scene Architecture)
```

### 7.3 Kontrak Sinyal Global (`GameManager.gd`)
Seluruh komunikasi antar-modul wajib menggunakan sinyal berikut agar tidak terjadi ketergantungan sirkular:
* `signal money_changed(new_amount: int)`
* `signal reputation_changed(new_reputation: int)`
* `signal day_started(day_number: int)`
* `signal day_ended(earned_money: int, vehicles_served: int, is_bankrupt: bool)`
* `signal upgrade_purchased(upgrade_id: String, new_level: int)`
* `signal cosmetic_changed(category: String, item_id: String)`

---

## 8. Skema Penyimpanan Data (`SaveManager.gd`)

Data disimpan secara otomatis setiap kali transaksi terjadi (*upgrade*, akhir hari, pembelian kosmetik, atau perubahan pengaturan) ke path `user://savegame.dat` menggunakan `FileAccess.open_encrypted_with_pass()` dengan kunci enkripsi internal:

```json
{
  "current_day": 1,
  "money": 15000,
  "is_ads_removed": false,
  "has_sultan_pack": false,
  "upgrades": {
    "wrench_level": 1,
    "patch_level": 1,
    "compressor_level": 1,
    "lounge_level": 1,
    "tariff_level": 1
  },
  "unlocked_cosmetics": ["tent_default", "pet_none"],
  "equipped_cosmetics": {
    "tent": "tent_default",
    "pet": "pet_none"
  },
  "settings": {
    "sfx_enabled": true,
    "vibration_enabled": true
  }
}
```

---

## 9. Autonomous Execution Pipeline & Definition of Done (DoD)

AI *developer* wajib mengeksekusi tahapan berikut secara berurutan tanpa jeda hingga seluruh poin pada **Definition of Done** terpenuhi 100%:

* **Tahap 1 — Konfigurasi Proyek & Autoload Core:**
  * Membuat `project.godot` dengan konfigurasi viewport $540 \times 960$, `gl_compatibility`, dan pendaftaran 4 *Autoload* (`SaveManager`, `AudioManager`, `AdsManager`, `GameManager`).
  * Mengimplementasikan `SaveManager.gd` lengkap dengan validasi struktur data dan migrasi *default*.
  * Mengimplementasikan `AudioManager.gd` menggunakan `AudioStreamGenerator` untuk menghasilkan 7 efek suara prosedural (`wrench_tap`, `patch_good`, `patch_perfect`, `pump_tick`, `tire_pop`, `horn_angry`, `cash_register`) tanpa bergantung pada file eksternal.
* **Tahap 2 — Sistem Ekonomi, Data Kendaraan & Monetisasi (`GameManager.gd` & `AdsManager.gd`):**
  * Mengimplementasikan seluruh tabel konfigurasi kendaraan (`V01`–`V07`), formula *difficulty scaling*, formula biaya *upgrade* (Level 1–10), serta katalog kosmetik di `GameManager.gd`.
  * Mengimplementasikan `AdsManager.gd` dengan dukungan sinyal `rewarded_ad_completed(reward_type: String)`, `interstitial_closed()`, dan `iap_purchased(product_id: String)`.
* **Tahap 3 — Modul Kendaraan & Object Pooling (`VehicleNode.gd`):**
  * Membuat node kendaraan dengan gambar vektor prosedural (`_draw()`) yang membedakan bentuk sepeda, motor, ojol, mobil, angkot, truk, dan mobil VIP, lengkap dengan animasi roda berputar dan bar kesabaran di atas atap.
  * Mengimplementasikan sistem antrean 3 slot dengan transisi posisi menggunakan `Tween` yang halus dan penggunaan ulang instance (*Object Pooling*).
* **Tahap 4 — Tiga Modul Micro-Game Interaktif:**
  * Mengimplementasikan `Stage1Bolts.gd` (velg prosedural + tombol baut melingkar dengan nomor urut & logika *double-bolt* dari *upgrade* kunci pas).
  * Mengimplementasikan `Stage2Patch.gd` (bar slider dengan Zona Merah, Hijau, dan Emas yang skalanya mengikuti level *upgrade* lem karet).
  * Mengimplementasikan `Stage3Pump.gd` (manometer tekanan PSI visual, tombol tahan pompa, logika zona hijau dinamis, dan ledakan *overpressure*).
* **Tahap 5 — Controller Gameplay Utama & Game Feel (`Main.gd`):**
  * Menghubungkan siklus shift harian, *spawner* kendaraan, *power-up* **Kompresor Turbo** (menyelesaikan 3 kendaraan sekaligus), efek getaran kamera (*screen shake*), *haptic feedback*, dan teks melayang (*floating text*).
* **Tahap 6 — Sistem UI Lengkap (`UIManager.gd` & `Main.tscn`):**
  * Membangun seluruh layar UI di dalam `Main.tscn`: Layar Judul (*Main Menu* dengan latar bengkel hidup), HUD *Gameplay*, Pop-up *Revive* (Iklan), Pop-up *Lembur +20 Detik* (Iklan), Layar *Rekap Harian* (dengan tombol *Klaim 2x Iklan*), serta Modal *Toko Upgrade & Kosmetik* (lengkap dengan tombol simulasi beli IAP `remove_ads` dan `sultan_pack`).
* **Tahap 7 — Verifikasi Akhir (Definition of Done):**
  * Memastikan tidak ada referensi file aset eksternal yang hilang.
  * Memastikan seluruh tombol, *upgrade*, penyimpanan data, dan alur hari ke-1 hingga hari ke-10+ berjalan mulus dalam satu siklus penuh tanpa *error* di konsol Godot 4.