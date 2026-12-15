# Final Project RSBP 2026 - Studi Komparatif Model Representasi Pengetahuan

Repositori ini berisi implementasi, dataset, query, dan bukti pengujian Final Project mata kuliah Rekayasa Sistem Berbasis Pengetahuan (RSBP) dengan fokus studi komparatif antara **Ontologi (Protégé + OWL + SPARQL)** dan **Knowledge Graph (Neo4j + Cypher)** pada domain yang sama.

## Informasi Kelompok

- **Domain:** Jaring-Jaring Makanan (*Food Web*), Struktur Piramida Trofik, dan Ketahanan Ekosistem Hutan Hujan Amazon
- **Pasangan Model:** Pasangan B (Model 1: Ontologi Protégé + SPARQL, Model 2: Knowledge Graph Neo4j + Cypher)
- **Dosen Pengampu:** Nurul Fajrin Ariyani

| No | NRP | Nama |
| --- | --- | --- |
| 1 | 5025241028 | Himawan Rakha Bhadra |
| 2 | 5025241029 | Berwyn Rafif Alvaro |
| 3 | 5025241032 | Mahendra Agung Dermawan |
| 4 | 5025241143 | Farras Nizar |

## Struktur Berkas

- `PROPOSAL FP RSBP.pdf`: Proposal domain dan competency questions (CQ1-CQ8).
- `Database_Amazon_FoodWeb_RSBP2026.xlsx`: Dataset terkurasi (13 kelas inti, 35 entitas/individual, 54 relasi domain, dan daftar CQ).
- `amazon_foodweb.owl`: Implementasi Model 1 dalam format OWL 2 RDF/XML (15 kelas dalam 5 tingkat hierarki, 9 object property, 8 data property, 35 individual, `AllDifferent`, dan 3 defined class).
- `amazon-foodweb-inferred`: Hasil ekspor aksioma inferensi reasoner HermiT dari Protégé 5.6.9.
- `amazon_foodweb_sparql.rq`: Kumpulan query SPARQL untuk CQ1-CQ8 dan query bonus Q9.
- `amazon_foodweb.cypher`: Implementasi Model 2 (Neo4j + Cypher) yang bersifat idempotent (`MERGE`), mencakup constraint keunikan, 13 `:Class`, 35 `:Individual`, 54 relasi domain, query CQ1-CQ8, query pendukung Q9-Q12, dan skenario modifikasi demo.
- `screenshots/protege/`: Tangkapan layar struktur ontologi, hasil inferensi reasoner, dan hasil eksekusi CQ1-CQ8 di Protégé.
- `screenshots/neo4j/`: Tangkapan layar validasi skema, uji idempotency, serta hasil Table dan Graph untuk CQ1-CQ8 dan Q9-Q12 di Neo4j Browser.

## Ringkasan Cakupan Model

| Komponen | Model 1 (OWL / Protégé) | Model 2 (Neo4j / Cypher) |
| --- | --- | --- |
| Hierarki Kelas | 15 kelas, 5 level (termasuk 3 Defined Class) | 13 node `:Class` terhubung `[:IS_A]`, 5 level |
| Entitas / Individual | 35 `NamedIndividual` + `AllDifferent` | 35 node `:Individual` + constraint unik |
| Relasi Domain | 9 Object Property (`Transitive`, `Inverse`, `Symmetric`, `Functional`), 54 assertion | 6 tipe relationship domain, 54 edge |
| Atribut | 8 Data Property (`rentanKekeringanApi` kosong di 3 spesies Canopy untuk CQ8) | Properti node (`null` tidak disimpan untuk CQ8) + `polaMakanDefault` di `:Class` |
| Competency Questions | CQ1-CQ8 + Q9 (`amazon_foodweb_sparql.rq`) | CQ1-CQ8 + Q9-Q12 (`amazon_foodweb.cypher`) |

## Cara Menjalankan Pengujian Singkat

### Model 1 (Protégé 5.6.x)

1. Buka `amazon_foodweb.owl` di Protégé.
2. Jalankan reasoner (`Reasoner` -> `HermiT` -> `Start reasoner`) untuk melihat klasifikasi otomatis `PredatorPuncak`, `OmnivoraLintasTrofik`, dan `OrganismeTerancam` serta relasi inferensi `memangsa` dan `berkompetisiPakanDengan`.
3. Buka view `Snap SPARQL Query` (`Window` -> `Views` -> `Query views` -> `Snap SPARQL Query`) dan jalankan query CQ1-CQ8 dari `amazon_foodweb_sparql.rq` satu per satu.

### Model 2 (Neo4j Desktop / Browser)

1. Buka Neo4j Browser (`http://localhost:7474`) yang terhubung ke instance Neo4j aktif.
2. Jalankan Bagian 1 dan Bagian 2 pada `amazon_foodweb.cypher` untuk membuat constraint, index, class, individual, dan relasi. Jalankan sekali lagi untuk memverifikasi sifat idempotent (`Class = 13`, `Individual = 35`, tanpa duplikasi).
3. Jalankan query pada Bagian 3 (CQ1-CQ8 serta Q9-Q12) satu per satu pada Cypher Editor.
