# Optimasi Lokasi Ekspansi Ritel (Kedai Kopi) di Bandung Menggunakan H3 Spatial Indexing

Studi kasus analisis geospasial untuk memetakan kandidat lokasi pembukaan kedai kopi di sekitar Kota Bandung dengan menyeimbangkan potensi pemicu trafik dan kepadatan pesaing di sekitarnya.

---

## Ringkasan Masalah & Tujuan
Membuka kedai kopi baru sering kali menghadapi dilema antara memilih area yang ramai namun sudah jenuh pesaing, atau area sepi pesaing tetapi minim arus pengunjung. Proyek ini bertujuan menyusun *shortlist* awal kandidat lokasi di sekitar Bandung (radius 10 km dari pusat kota) berdasarkan **Opportunity Score** relatif (0–100) untuk membantu tahap penyaringan awal sebelum survei lapangan.

---

## Sumber Data & Metodologi
* **Sumber Data:** *BigQuery Public Datasets* — **OpenStreetMap (OSM)** dalam radius 10 km sekitar pusat Bandung.
* **Grid Spasial (H3 Resolusi 8):** Wilayah dibagi menjadi sel heksagonal seragam beresolusi 8 agar tiap petak memiliki ukuran dan jarak tetangga yang konsisten untuk agregasi serta perbandingan.
* **Metrik Utama per Sel H3 (`h3_index`):**
  * **Pemicu Trafik (`jumlah_pemicu_trafik`):** Jumlah titik POI pemicu aktivitas/keramaian (seperti kampus/sekolah, perkantoran/komersial, dan halte/stasiun) di dalam sel.
  * **Kompetisi Lokal & Sekitar (`jumlah_cafe` & `total_cafe_sekitar`):** Jumlah kedai kopi di dalam sel ditambah jumlah kedai kopi pada **6 heksagon tetangga langsung (`1-Ring`)** guna menangkap efek persaingan di area sekitar.

---

## Logika *Opportunity Score*
1. **Normalisasi (0–100):** *Demand* (pemicu trafik) dan *competition* (total kedai kopi pada sel + *1-Ring*) diskalakan ke rentang 0–100 menggunakan *Min-Max Scaling* antar-sel pada dataset.
2. **Pembobotan Peluang:**
   $$\text{Raw Opportunity} = (0{,}75 \times \text{Demand Score}) - (0{,}25 \times \text{Competition Score})$$
   Hasilnya kemudian dinormalisasi kembali ke skala **0–100** (`opportunity_score`), di mana bobot 75% memprioritaskan pemicu trafik dan penalti 25% mengurangi skor pada area dengan kepadatan kedai kopi sekitar yang lebih tinggi.

---

## Arsitektur & Alur Kerja
1. **Ekstraksi & Agregasi (Google BigQuery / SQL):** Mengambil titik POI relevan dari OpenStreetMap di sekitar Bandung, memetakannya ke H3 resolusi 8, dan menghitung jumlah pemicu trafik serta kedai kopi per sel (input: `job_g3acJgghncwut_XfeIXrhiQh-BSt.csv`).
2. **Pemrosesan Skor & *1-Ring* (Google Colab / Python):** Menghitung total kedai kopi pada sel + *1-Ring* (`grid_disk` / `k_ring`), menormalisasi skor, menyusun peringkat **Top 10**, dan membentuk poligon heksagon.
3. **Visualisasi 3D Interaktif (`Pydeck`):** Merender heksagon 3D dengan tinggi dan warna merepresentasikan skor relatif, dilengkapi *tooltip* metrik per sel dan kotak legenda pada keluaran HTML.

---

## Struktur Repositori
* `README.md` — Dokumentasi utama proyek.
* `bandung_retail_h3_analysis.ipynb` — *Notebook* Google Colab berisi alur pemrosesan data, penghitungan skor, dan pembuatan peta.
* `bandung_h3_opportunity_map.html` — Peta 3D interaktif hasil ekspor `Pydeck` (beserta *tooltip* dan legenda).
* `sql/extract_bandung_h3.sql` — Kueri SQL BigQuery untuk ekstraksi dan agregasi data H3 *(opsional)*.
* `assets/` — *Screenshot* peta keseluruhan dan contoh *tooltip* *(opsional)*.

---

## Ringkasan Top 10 Kandidat Lokasi

| Rank | `h3_index` | Koordinat (`lat, lon`) | Pemicu Trafik | Cafe (Sel) | Total Cafe Sekitar | Opportunity Score |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| 0 | `888c16b6c9fffff` | `-6.897114, 107.645413` | 28 | 2 | 6 | **100.0** |
| 1 | `888c1479a9fffff` | `-6.906474, 107.600562` | 22 | 2 | 17 | **75.2** |
| 2 | `888c16b6d7fffff` | `-6.886472, 107.615124` | 20 | 4 | 13 | **71.8** |
| 3 | `888c16b6cbfffff` | `-6.896050, 107.635312` | 18 | 4 | 7 | **69.6** |
| 4 | `888c1479a5fffff` | `-6.893621, 107.603740` | 17 | 1 | 16 | **60.9** |
| 5 | `888c147985fffff` | `-6.914386, 107.597295` | 15 | 5 | 12 | **57.5** |
| 6 | `888c146b47fffff` | `-6.878996, 107.578321` | 13 | 0 | 4 | **56.6** |
| 7 | `888c147951fffff` | `-6.944579, 107.643115` | 11 | 0 | 0 | **53.2** |
| 8 | `888c1479c1fffff` | `-6.936526, 107.606146` | 11 | 0 | 1 | **52.5** |
| 9 | `888c1479e1fffff` | `-6.915979, 107.611541` | 15 | 9 | 28 | **47.4** |

---

## Temuan Utama & Contoh Pembacaan
* **Kandidat Skor Tertinggi:** Sel peringkat teratas (`H3: 888c16b6c9fffff`, koordinat `-6.897114, 107.645413`) meraih *Opportunity Score* `100.0` dengan `28` titik pemicu trafik, `2` kedai kopi di dalam sel, dan `6` kedai kopi di area sekitarnya, diikuti peringkat kedua (`H3: 888c1479a9fffff`, skor `75.2` dengan `22` pemicu trafik dan `17` kedai kopi di sekitar).
* **Peluang Tanpa Kafe di Dalam Sel:** Beberapa kandidat seperti peringkat ke-6 (`H3: 888c146b47fffff`, skor `56.6`), peringkat ke-7 (`H3: 888c147951fffff`, skor `53.2`), dan peringkat ke-8 (`H3: 888c1479c1fffff`, skor `52.5`) memiliki `0` kedai kopi di dalam sel dengan pemicu trafik `11–13` dan jumlah kafe di sekitar yang relatif rendah (`0–4`).
* **Dampak Kompetisi Sekitar:** Pada peringkat kesembilan (`H3: 888c1479e1fffff`), jumlah pemicu trafiknya masih cukup tinggi (`15`), namun kepadatan kedai kopi di area sekitarnya mencapai `28` sehingga skornya turun menjadi `47.4`.
* **Contoh Pembacaan Tooltip Lain:** Pada salah satu sel di sekitar Sukawarna (`H3: 888c146b43fffff`), tercatat *Opportunity Score* `23.8`, *Pemicu Trafik* `2`, serta `Cafe (Sel): 0 | 1-Ring: 4`—menunjukkan pemicu trafik masih kecil dan sudah ada 4 kedai kopi di ring tetangga.

---

## Keterbatasan & Langkah Validasi Lanjutan
* **Skor Bersifat Relatif:** Nilai 0–100 menunjukkan perbandingan antar-sel dalam dataset ini, bukan proyeksi omzet atau permintaan aktual.
* **Kelengkapan Data OpenStreetMap:** Cakupan POI dan kedai kopi bergantung pada kontribusi data terbuka OSM; sel kosong atau angka rendah tidak selalu mencerminkan kondisi riil di lapangan.
* **Validasi Bisnis Lanjutan:** Perlu dilanjutkan dengan pengecekan titik koordinat (`center_lat`, `center_lon`), aksesibilitas jalan/parkir, karakter segmen pasar, dan biaya sewa lokasi sebelum pengambilan keputusan.
```[cite: 1, 2]
