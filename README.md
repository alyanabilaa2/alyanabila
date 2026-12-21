# Atlete Trend 👟

Aplikasi toko sneakers berbasis **Flutter** dengan fitur **CRUD produk** (Create, Read, Update, Delete),
dibuat untuk **EAS Pemrograman Perangkat Bergerak – Soal No. 5**.
Objek CRUD: **Produk Sneakers** (bukan catatan).

- 📱 **APK Android**: buka tab **Releases** → download `AtleteTrend.apk`
- 🌐 **Versi Web** (bisa dibuka di device mana saja): `https://<username>.github.io/<repo>/app/`

## Teknologi
| Bagian | Teknologi |
|---|---|
| UI | Flutter (Material 3), font Inter + Playfair Display |
| Database cloud | **Supabase** (PostgreSQL) – tabel `products` & `orders` |
| Penyimpanan foto | **Supabase Storage** – bucket `product-images` |
| Database lokal / offline | **SQLite (sqflite)** – cache produk, keranjang, favorit, pesanan, notifikasi |
| Preferensi | shared_preferences (onboarding, profil) |
| Lainnya | image_picker (galeri/kamera), url_launcher (telepon, email, maps) |

## Fitur
**CRUD Produk (inti soal)**
- **Create** – tambah produk: foto (galeri / kamera / contoh), nama, brand, kategori, harga, harga coret (diskon), stok, deskripsi, ukuran, warna, rating, trending
- **Read** – Home, kategori, pencarian, filter & sort (brand, kategori, rentang harga, diskon), detail produk
- **Update** – edit semua data produk dari halaman detail atau menu *Kelola Produk*
- **Delete** – hapus dengan konfirmasi (tombol / swipe)

**Dua peran akun (satu APK)**
- **Pembeli**: belanja, keranjang, checkout, lihat & batalkan pesanan sendiri, chat ke penjual
- **Penjual (admin)**: kelola produk (CRUD), *Pesanan Masuk* dari semua pembeli + ubah status, balas chat pembeli
- Halaman **Masuk** & **Daftar Akun** (password di-hash bcrypt di Supabase), opsi masuk sebagai tamu

**Data selalu konsisten (realtime)**
- Checkout memanggil fungsi `place_order` di Supabase: stok dicek & dikurangi dalam satu transaksi
- Pesanan dibatalkan → stok otomatis kembali (`set_order_status`)
- Supabase Realtime: perubahan produk/stok/pesanan/chat langsung muncul di HP pembeli & penjual

**Fitur tambahan**
- Onboarding 3 halaman, splash screen
- Favorit (wishlist), keranjang (ubah ukuran & qty, hapus, clear all), ringkasan order + ongkir
- Checkout → riwayat pesanan (ubah status, hapus) tersimpan di Supabase
- Notifikasi dalam aplikasi, profil (edit), halaman *About* & *Na Kontaktoni* (telepon, IG, email, peta, Get Directions)
- Sinkronisasi Supabase ⇄ SQLite, tetap jalan saat offline

## Struktur
```
lib/
  main.dart              # entry + splash
  config.dart            # URL & anon key Supabase
  models.dart            # Product, CartItem, ShopOrder, AppNotification
  theme.dart, widgets.dart
  data/
    store.dart           # SQLite (sqflite) + fallback web
    cloud.dart           # Supabase (CRUD + Storage)
    app_state.dart       # state & logika CRUD
    seed.dart            # data awal
  screens/               # semua halaman
supabase/schema.sql      # skema tabel + RLS + storage
```

## Build manual
```bash
flutter create . --org com.atletetrend --project-name atlete_trend --platforms android,web
flutter pub get
dart run flutter_launcher_icons
flutter build apk --release
```
APK juga dibuild otomatis oleh GitHub Actions (`.github/workflows/build.yml`) setiap push ke `main`.
