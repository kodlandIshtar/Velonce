# Velonce Flutter

Aplikasi Android Flutter yang memakai API Flask website Velonce. API yang sama meneruskan autentikasi dan operasi data ke project Supabase yang sudah dipakai website.

## Menyiapkan project Flutter

Folder ini berisi source Dart dan dependensi aplikasi. Pasang Flutter SDK, lalu dari folder `flutter_app` buat kerangka Android dan ambil dependensinya:

```powershell
flutter create --platforms=android --project-name velonce_app platform_scaffold
Copy-Item platform_scaffold\android android -Recurse
Remove-Item platform_scaffold -Recurse -Force
flutter pub get
flutter run
```

`flutter create` membuat berkas platform Android yang diperlukan. Setelah itu, source `lib/main.dart` dan konfigurasi dependensi di folder ini dipakai oleh project.

## Menghubungkan ke website

Saat pertama dibuka, aplikasi meminta URL deployment Vercel website, misalnya `https://nama-project.vercel.app`. URL disimpan di perangkat. Aplikasi memanggil `/api/auth/*` dan `/api/orderan` pada host itu, jadi data tetap masuk ke database yang sama.

Pastikan deployment website Vercel masih aktif dan menggunakan variabel lingkungan `SECRET_KEY` yang stabil. Jangan masukkan service-role key Supabase ke aplikasi Flutter.

## Fitur

- Daftar akun dan masuk memakai sistem akun website yang ada.
- Ringkasan catatan aktif, selesai, dan estimasi nilai.
- Kelola Pesanan & Tugas, Pelanggan Tetap, serta Rencana Usaha.
- Tambah catatan, tandai selesai, cari, dan hapus.
- Sesi login disimpan sebagai cookie lokal aplikasi.
