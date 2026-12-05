# SakuKita — Aplikasi Pencatatan Keuangan Pribadi & Keluarga (Android)

Aplikasi pencatatan keuangan harian berbasis **Flutter** dengan gaya visual **Clean Modern Fintech**, palet **Light Pastel & Dusk Pastel (Dark Mode)**, sistem **Ikon Vektor Lucide (Tanpa Emoji)**, penyimpanan **Offline-First (Drift SQLite)**, serta sinkronisasi **Supabase Cloud & Grup Pasangan/Keluarga**.

## Fitur Utama
- **Input Cepat 3 Detik**: Panel *Bottom Sheet* dengan *numpad* kalkulator bawaan (`+`, `-`, `*`), pemilih dompet cepat, dan kategori berikon vektor.
- **Saklar `[ Pribadi | Gabungan ]` Instan**: Catat sekali di akun masing-masing; mode *Gabungan* otomatis menjumlahkan 100% saldo, pemasukan, dan pengeluaran seluruh anggota terhubung lengkap dengan label pencatatnya.
- **Hak Akses Aman (*Owner-Only Write*)**: Seluruh anggota grup bisa memantau rincian gabungan, namun hanya pemilik asli catatan yang dapat mengedit atau menghapus transaksinya sendiri (dikunci di aplikasi dan di *Row Level Security* PostgreSQL Supabase).
- **Multi-Dompet & Pindah Saldo**: Dilengkapi 1 dompet utama bawaan (*Tunai*), dukungan Bank & E-Wallet, serta fitur *Transfer* anti-duplikasi arus kas.
- **Utang & Piutang Fleksibel**: Mendukung cicilan bertahap dan saklar opsional *"Sesuaikan saldo dompet"*.
- **Budget Bulanan, Statistik & Ekspor**: Indikator *progress bar* budget (Pribadi & Gabungan), grafik *donut* kategori, perbandingan porsi pengeluaran antar anggota, serta ekspor **CSV/Excel** & **PDF**.

## Cara Menjalankan
1. **Pratinjau Cepat di Chrome (Tersedia langsung di PC ini)**:
   ```powershell
   flutter run -d chrome
   ```
2. **Menjalankan di HP Android / Build APK** *(setelah Android SDK `cmdline-tools` terpasang di Android Studio)*:
   ```powershell
   flutter run -d android
   flutter build apk --release
   ```
3. **Menghubungkan Cloud Supabase (Opsional)**:
   - Buat proyek baru di Supabase, buka **SQL Editor**, lalu jalankan isi berkas `supabase/schema.sql`.
   - Masukkan `Project URL` dan `Anon Public Key` langsung melalui menu **Keluarga > Konfigurasi Cloud** di dalam aplikasi, atau jalankan dengan:
     ```powershell
     flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co --dart-define=SUPABASE_ANON_KEY=eyJ...
     ```
