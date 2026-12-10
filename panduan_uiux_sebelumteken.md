# SebelumTeken: Panduan UI/UX dan Prompt Google Stitch

Dokumen ini untuk anggota UI/UX dan developer frontend. Acuan alur dan data ada di [rencana_teknis_sebelumteken.md](rencana_teknis_sebelumteken.md).

**Format desain:** desktop web dengan lebar 1440 px. Versi responsif dibuat oleh developer saat implementasi.

## 1. Arah desain

**Kesan yang dituju:** bersih, tenang, dan premium seperti halaman produk Apple. Desain bertumpu pada ruang kosong, huruf besar, dan sedikit kata.

**Prinsip:**

1. **Sedikit kata.** Jika sebuah kalimat bisa dihapus tanpa mengubah keputusan pengguna, hapus.
2. **Satu layar, satu pesan.** Setiap layar punya satu hasil utama dan satu tombol utama.
3. **Angka dan bukti menjadi pusat.** Hasil, angka, dan kutipan tampil besar, sedangkan penjelasan kecil.
4. **Jangan memvonis.** Gunakan "Perlu diperiksa" dan "Di bawah patokan".
5. **Ruang kosong itu fitur.** Lebih baik layar terasa lega daripada penuh.

### Ciri AI slop yang dilarang

- Paragraf panjang dan kalimat pembuka seperti "Selamat datang di platform cerdas..."
- Label seperti "Didukung AI", "Pintar", atau "Revolusioner"
- Gradien warna-warni, glassmorphism, dan efek glow
- Ikon berkilau, ilustrasi robot, emoji, dan foto stok
- Grid tiga kartu dengan ikon di dalam lingkaran warna
- Badge dan tag di banyak tempat
- Bayangan tebal dan kartu bertumpuk
- Warna ungu dan neon

## 2. Batas jumlah kata

| Elemen | Batas |
|---|---|
| Judul utama | Maksimal 5 kata |
| Kalimat pendukung | Maksimal 1 kalimat, sekitar 12 kata |
| Label dan tombol | 1–3 kata |
| Penjelasan temuan | Maksimal 1 kalimat |
| Catatan kecil | Maksimal 8 kata |

Penjelasan yang lebih panjang disimpan di tautan "Pelajari" atau tooltip, bukan di layar utama.

## 3. Design system

### Warna

| Token | Hex | Penggunaan |
|---|---|---|
| `white` | `#FFFFFF` | Latar utama |
| `surface` | `#F5F5F7` | Panel besar |
| `text` | `#1D1D1F` | Teks utama |
| `secondary` | `#6E6E73` | Teks pendukung |
| `divider` | `#D2D2D7` | Garis pemisah |
| `accent` | `#0066CC` | Tombol utama dan tautan |
| `orange` | `#B64400` | Perhatian sedang |
| `red` | `#C9001A` | Perhatian tinggi |
| `green` | `#1D7A3A` | Di atas patokan atau selesai |

Warna status selalu disertai teks, jangan hanya warna.

### Tipografi

Gunakan SF Pro jika tersedia, dengan Inter sebagai cadangan.

| Peran | Ukuran | Ketebalan |
|---|---|---|
| Judul besar | 64–80 px | Semibold |
| Judul layar | 48 px | Semibold |
| Angka hasil | 56–72 px | Semibold |
| Judul bagian | 24–28 px | Semibold |
| Teks isi | 17–19 px | Regular |
| Label kecil | 14 px | Medium |

Gunakan jarak huruf sedikit rapat pada judul besar dan angka tabular untuk nominal.

### Tata letak

- Kanvas 1440 px, area konten maksimal 980–1120 px di tengah.
- Jarak vertikal antarbagian besar, sekitar 96–160 px.
- Judul layar boleh rata tengah, seperti halaman produk.
- Hasil memakai dua panel besar berdampingan.
- Panel besar memakai warna `surface`, radius 24 px, tanpa bayangan dan tanpa border.
- Tidak ada panel di dalam panel.
- Header tipis: logo di kiri, langkah di tengah, pengaturan di kanan.

### Komponen

| Komponen | Ciri |
|---|---|
| Tombol utama | Bentuk pil, warna `accent`, teks putih |
| Tombol sekunder | Teks biru dengan tanda "›" |
| Input | Latar `surface`, radius 12 px, tanpa border |
| Pilihan | Segmented control abu-abu dengan pilihan aktif putih |
| Status | Teks besar berwarna, tanpa badge |
| Kutipan | Teks dengan garis bawah warna status |
| Data contoh | Teks kecil abu-abu di header |

### Catatan untuk versi responsif

- Di bawah 768 px, dua panel menjadi satu kolom.
- Urutan di HP: hasil utama, bukti, penjelasan, lalu tombol.
- Area sentuh minimal 44 px.

## 4. Peta layar

| No | Layar | Pesan utama | Tombol utama | Prioritas |
|---|---|---|---|---|
| 1 | Beranda | Periksa sebelum tanda tangan | Mulai | Wajib |
| 2 | Cek Lowongan | Unggah poster | Periksa | Wajib |
| 3 | Memeriksa | Sedang membaca | - | Wajib |
| 4 | Hasil Lowongan | Tingkat perhatian dan bukti | Cek tawaran | Wajib |
| 5 | Cek Tawaran | Isi gaji dan konteks | Bandingkan | Wajib |
| 6 | Hasil Tawaran | Posisi terhadap UMP | Latihan | Wajib |
| 7 | Latihan Negosiasi | Percakapan dengan HRD | Selesai | Wajib |
| 8 | Hasil Latihan | Skor dan satu saran | Ringkasan | Wajib |
| 9 | Pengaturan Demo | Mode dan API key | Simpan | Wajib |
| 10 | Ringkasan | Tiga hasil dalam satu halaman | Cetak | Opsional |

## 5. Kondisi yang harus didesain

| Layar | Kondisi |
|---|---|
| Cek Lowongan | Belum ada gambar, gambar dipilih, gambar terlalu besar |
| Memeriksa | Berjalan, gagal |
| Hasil Lowongan | Tinggi, sedang, belum ada temuan, gambar sulit dibaca |
| Hasil Tawaran | Di bawah, setara, di atas, perlu dicek |
| Latihan | HRD mengetik, batas balasan tercapai, koneksi gagal |
| Semua layar AI | Pilihan beralih ke Mode Contoh |

## 6. Aturan teks

| Gunakan | Hindari |
|---|---|
| Perlu diperiksa | Penipuan |
| Di bawah patokan | Melanggar hukum |
| Belum ada tanda bahaya | Aman |
| Tanyakan ke HRD | Laporkan perusahaan |
| Data contoh | Data asli, jika masih dummy |
| Dibantu AI | Hasil pasti benar |

## 7. Cara memakai Google Stitch

1. Pilih mode **Web**.
2. Kirim Prompt 1 lebih dulu, lalu rapikan sampai gaya dasarnya pas.
3. Kirim satu layar per prompt di proyek yang sama.
4. Kalau teks terlalu banyak atau desain terlihat seperti template, gunakan prompt perbaikan.
5. Pastikan angka dan nama sama dengan data contoh di rencana teknis.
6. Ekspor atau screenshot hasilnya untuk developer.

Selesaikan layar wajib dalam 2–3 jam pertama, karena developer membutuhkan desainnya.

## 8. Prompt Google Stitch

### Prompt 1: Fondasi dan Beranda

```text
Design a desktop web screen at 1440px width for "SebelumTeken", an Indonesian web app that helps fresh graduates check a job offer before accepting it. All interface text must be in Bahasa Indonesia.

Art direction: the restraint and polish of a premium product page in the style of apple.com. Huge confident typography, generous whitespace, very few words, and calm neutral colors. Do not use any Apple logo, product, or brand name.

Design system:
- Background: white #FFFFFF
- Large panels: #F5F5F7, 24px radius, no shadow, no border
- Primary text: #1D1D1F
- Secondary text: #6E6E73
- Dividers: #D2D2D7
- Accent and primary button: #0066CC
- Medium attention: #B64400
- High attention: #C9001A
- Positive: #1D7A3A
- Font: SF Pro Display, or Inter as fallback
- Headlines: semibold, tight letter spacing, 64-80px
- Body text: 17-19px
- Content max width 1120px, centered
- Very large vertical spacing between sections
- Primary button: blue pill with white text
- Secondary link: blue text with "›"

Copy rules: headlines maximum 5 words, one short supporting sentence, buttons 1-3 words. No paragraphs.

Strictly avoid: gradients, glassmorphism, glow, purple, emoji, sparkle icons, robot or AI illustrations, stock photos, icon circles, three feature cards with icons, badges, nested cards, heavy shadows, and labels like "AI-powered".

Screen 1 - Beranda:
- Thin header: "SebelumTeken" on the left, "Pengaturan" on the right
- Centered hero with lots of space:
  Headline: "Periksa dulu. Baru teken."
  Supporting text: "Cek lowongan, bandingkan gaji, dan latih negosiasimu."
  Primary button: "Mulai"
- Below the hero, one wide #F5F5F7 panel with three large numbered steps in a row, separated only by whitespace:
  "01 Cek lowongan"
  "02 Cek tawaran"
  "03 Latihan"
- Tiny footer note: "Dibantu AI. Bukan nasihat hukum."
```

### Prompt 2: Cek Lowongan

```text
Using exactly the same SebelumTeken design system, create the desktop web screen "Cek Lowongan" at 1440px width. All text in Bahasa Indonesia. Keep the copy extremely short.

- Thin header: wordmark on the left, "1 dari 3" in the center, "Pengaturan" on the right
- Centered headline: "Unggah lowongannya."
- One large #F5F5F7 upload panel, centered, about 760px wide and 360px tall:
  Simple thin upload line icon
  Text: "Seret poster ke sini"
  Blue link: "Pilih file ›"
- Below the panel, one selected file row: small thumbnail and "lowongan_admin.png"
- Blue link: "Pakai contoh ›"
- Primary blue pill button: "Periksa"
- Tiny note: "Gambar tidak disimpan di server kami."
```

### Prompt 3: Memeriksa

```text
Using exactly the same SebelumTeken design system, create the desktop web screen "Memeriksa" at 1440px width. All text in Bahasa Indonesia. No spinner, robot, sparkle, or illustration.

- Same thin header with "1 dari 3"
- Centered headline: "Sedang membaca."
- A thin progress bar below the headline, about 480px wide, at 60%
- Three short status lines centered below it, in secondary gray:
  "Membaca teks ✓"
  "Mencocokkan tanda bahaya"
  "Menyiapkan hasil"
- Blue link at the bottom: "Batal ›"
```

### Prompt 4: Hasil Lowongan

```text
Using exactly the same SebelumTeken design system, create the desktop web screen "Hasil Lowongan" at 1440px width. All text in Bahasa Indonesia. All content is fictional. Keep the copy minimal and let the result dominate.

- Same thin header with "1 dari 3" and tiny gray text "Data contoh" on the right
- Centered top section:
  Small gray label: "Tingkat perhatian"
  Huge semibold red word: "Tinggi"
  Supporting text: "2 bagian perlu diperiksa."
- Two large #F5F5F7 panels side by side:
  Left panel titled "Teks poster":
  "Dicari Admin Toko Online. Gaji Rp8.000.000. Biaya seragam Rp150.000. Daftar via WhatsApp."
  Underline "Biaya seragam Rp150.000" in red and "Daftar via WhatsApp" in orange.
  Right panel titled "Perlu diperiksa":
  Item 1: red text "Biaya di awal", then "Jangan bayar sebelum perusahaan jelas."
  Item 2: orange text "Lewat pesan pribadi", then "Cek kanal resmi perusahaan."
- Tiny note under panels: "Bukan bukti penipuan. Tetap verifikasi."
- Primary blue pill button: "Cek tawaran"
```

### Prompt 5: Cek Tawaran

```text
Using exactly the same SebelumTeken design system, create the desktop web screen "Cek Tawaran" at 1440px width. All text in Bahasa Indonesia. Use as few words as possible.

- Same thin header with "2 dari 3"
- Centered headline: "Berapa tawarannya?"
- One centered form column about 560px wide:
  Very large currency input on #F5F5F7, 12px radius: "Rp2.800.000"
  Small gray label under it: "per bulan · Sumatera Barat"
  Segmented control labeled "Jenis": "Penuh waktu" selected, "Paruh waktu", "Magang", "Harian"
  Segmented control labeled "Perusahaan": "Menengah/besar" selected, "Mikro/kecil", "Tidak tahu"
  Toggle row: "Kurang dari 1 tahun" turned on
- Primary blue pill button: "Bandingkan"
```

### Prompt 6: Hasil Tawaran

```text
Using exactly the same SebelumTeken design system, create the desktop web screen "Hasil Tawaran" at 1440px width. All text in Bahasa Indonesia. All content is fictional. Let the numbers dominate.

- Same thin header with "2 dari 3" and tiny gray "Data contoh"
- Centered top section:
  Small gray label: "Posisi tawaran"
  Huge semibold orange text: "Di bawah patokan"
- Two large #F5F5F7 panels side by side:
  Left panel:
  Huge number: "−Rp382.955"
  Small gray text: "dari UMP Sumbar 2026"
  Two compact rows: "Tawaran Rp2.800.000" and "UMP Rp3.182.955"
  A thin horizontal comparison bar with markers "Tawaran" and "UMP"
  Right panel titled "Tanyakan":
  "Ini gaji masa percobaan?"
  "Ada tunjangan tetap?"
  "Kapan gaji ditinjau?"
- Tiny note: "Patokan awal. Ada pengecualian."
- Primary blue pill button: "Latihan"
```

### Prompt 7: Latihan Negosiasi

```text
Using exactly the same SebelumTeken design system, create the desktop web screen "Latihan Negosiasi" at 1440px width. All text in Bahasa Indonesia. All content is fictional. Make it feel calm and spacious, not like a busy messaging app.

- Same thin header with "3 dari 3" and "3/6" on the right
- Centered conversation column about 720px wide
- Messages with generous spacing:
  HRD message on the left in a soft #F5F5F7 bubble: "Kami menawarkan Rp2.800.000. Bagaimana?"
  User message on the right in a blue #0066CC bubble with white text: "Apakah masih bisa dibicarakan?"
  HRD message: "Apa alasan kamu?"
- Small gray context line above the conversation: "Admin Toko Online · Rp2.800.000"
- Bottom input as a large #F5F5F7 pill: "Tulis jawaban"
- Round blue send button inside the input
- Blue link: "Selesai ›"
```

### Prompt 8: Hasil Latihan

```text
Using exactly the same SebelumTeken design system, create the desktop web screen "Hasil Latihan" at 1440px width. All text in Bahasa Indonesia. All content is fictional. No gauges, radar charts, stars, or badges.

- Same thin header with "3 dari 3"
- Centered headline: "Awal yang baik."
- Three large numbers in one row inside a wide #F5F5F7 panel:
  "4/5" with small label "Kejelasan"
  "3/5" with small label "Alasan"
  "5/5" with small label "Kesopanan"
- Below it, one centered suggestion:
  Small gray label: "Coba kalimat ini"
  Large text: "Sesuai tanggung jawabnya, apakah gaji bisa ditinjau?"
- Blue link "Ulangi ›" and primary blue pill button "Ringkasan"
```

### Prompt 9: Pengaturan Demo

```text
Using exactly the same SebelumTeken design system, create the desktop web screen "Pengaturan" at 1440px width. All text in Bahasa Indonesia. Keep it minimal.

- Thin header with "‹ Kembali"
- Centered headline: "Pengaturan"
- One centered column about 560px wide:
  Segmented control "Mode": "Contoh" and "AI" with "AI" selected
  Password input on #F5F5F7: "API key"
  Tiny note: "Disimpan sementara. Pakai key demo."
  Status row: "Status" and "Belum diuji"
- Blue link "Uji koneksi ›" and primary blue pill button "Simpan"
```

### Prompt 10: Ringkasan (opsional)

```text
Using exactly the same SebelumTeken design system, create the desktop web screen "Ringkasan" at 1440px width. All text in Bahasa Indonesia. All content is fictional.

- Thin header with tiny gray "Data contoh"
- Centered headline: "Ringkasanmu."
- Three large #F5F5F7 panels in one row:
  "Lowongan" with large red text "Tinggi"
  "Tawaran" with large orange text "−Rp382.955"
  "Latihan" with large text "12/15"
- One short list below, centered:
  "Verifikasi perusahaan."
  "Jangan bayar biaya awal."
  "Tanyakan tunjangan."
- Blue link "Mulai baru ›" and primary blue pill button "Cetak"
```

### Prompt kondisi tambahan

```text
Using exactly the same SebelumTeken design system, create three desktop web variants of "Hasil Lowongan" at 1440px width in Bahasa Indonesia. Keep each one to a headline, one short sentence, and one button.

Variant A - No findings:
Huge green text: "Belum ada tanda bahaya"
Text: "Tetap cek kanal resmi perusahaan."
Button: "Cek tawaran"

Variant B - Unreadable image:
Headline: "Gambar sulit dibaca."
Text: "Coba gambar yang lebih jelas."
Button: "Unggah ulang"

Variant C - Analysis failed:
Headline: "Belum berhasil."
Text: "Koneksi ke AI bermasalah."
Button: "Coba lagi"
Blue link: "Pakai contoh ›"
```

### Prompt perbaikan

Gunakan jika hasil Stitch masih terlalu ramai atau terlihat seperti template:

```text
This still has too much text and looks like a generic AI template. Cut the copy by half, keep only the headline, the main result, and one short supporting line. Remove icons, badges, shadows, borders, gradients, and extra cards. Increase whitespace and headline size. Keep the same colors and layout.
```

## 9. Serah terima ke developer

- [ ] Semua layar wajib sudah ada
- [ ] Kondisi kosong, gagal, dan Mode Contoh sudah didesain
- [ ] Tidak ada paragraf panjang di layar utama
- [ ] Teks tidak memvonis
- [ ] Data contoh sama dengan `demo-kasus.json` dan perhitungan di rencana teknis
- [ ] Ukuran teks isi minimal 17 px
- [ ] Kontras terbaca di proyektor
- [ ] Urutan konten versi HP sudah disepakati
- [ ] Hasil ekspor atau screenshot sudah diberikan ke developer
