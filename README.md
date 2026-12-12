# PaDayFlow

Aplikasi Android untuk mengelola kegiatan, pekerjaan, dan catatan penting.
Data disimpan di HP. Status: Beranda, Catatan, Pekerjaan, dan Kegiatan (dengan pengingat) sudah tersedia.
Data bisa dicadangkan ke file dan dipulihkan lewat menu titik tiga di Beranda.
Versi Windows tersedia sebagai artifact **PaDayFlow-windows**; pindah data lewat cadangan ZIP.
Lampiran foto/file, rekaman, dan dikte pada Catatan serta Pekerjaan.
Sub-tugas, pencarian semua data, dan cadangan otomatis di HP.
Jadwal dan jurnal mengajar, dengan laporan PDF/Excel.
Juga tersedia kegiatan berulang, pengingat tenggat, kalender, dan kunci aplikasi.
Kunci tanda tangan diambil dari secrets `KEYSTORE_BASE64` dan `KEYSTORE_PASSWORD`.

APK dibuat otomatis oleh GitHub Actions: tab **Actions** > **Build APK** >
pilih hasil terbaru > unduh **PaDayFlow-apk**.

## iPhone

Jalankan **Actions** > **Build iPhone** > **Run workflow**, unduh **PaDayFlow-ipa**,
lalu pasang `PaDayFlow.ipa` dengan Sideloadly. Dengan Apple ID gratis aplikasi berlaku
7 hari; pasang ulang dengan Apple ID yang sama **tanpa menghapus aplikasi**.
Pindah data dari Android atau Windows lewat **Cadangkan ke file** lalu **Pulihkan dari file**.
iPhone hanya menyimpan 64 pengingat terjadwal; buka aplikasi sesekali agar jadwal diisi ulang.

## Jurnal dan rekap

Beranda menampilkan linimasa per hari. Materi bisa disalin dari jurnal sebelumnya atau
diterapkan ke kelas lain di hari yang sama. Jurnal terlewat dihitung 14 hari ke belakang.
Rekap bulanan menghitung jam dari isian **Jam ke**; pekerjaan selesai tercatat sejak versi 1.7.
