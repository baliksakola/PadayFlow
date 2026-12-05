import 'dart:io';

enum JenisLampiran { foto, suara, berkas }

class Lampiran {
  const Lampiran(
      {required this.berkas, required this.nama, required this.jenis});

  /// Nama berkas di folder lampiran (tanpa jalur).
  final String berkas;

  /// Nama yang ditampilkan.
  final String nama;
  final JenisLampiran jenis;

  /// Diisi saat aplikasi mulai.
  static Directory folder = Directory('lampiran');

  static const batasByte = 20 * 1024 * 1024;

  File get lokasi => File('${folder.path}/$berkas');

  /// Mencegah nama dari berkas cadangan menunjuk ke luar folder lampiran.
  static bool namaAman(String n) =>
      RegExp(r'^[A-Za-z0-9_-][A-Za-z0-9_.-]*$').hasMatch(n);

  Map<String, Object?> keJson() =>
      {'berkas': berkas, 'nama': nama, 'jenis': jenis.name};

  factory Lampiran.dariJson(Map<String, dynamic> j) {
    final berkas = j['berkas'] as String;
    if (!namaAman(berkas)) throw const FormatException('Nama lampiran ditolak');
    return Lampiran(
      berkas: berkas,
      nama: j['nama'] as String,
      jenis: JenisLampiran.values.byName(j['jenis'] as String),
    );
  }

  static List<Lampiran> daftar(Object? j) => [
        for (final l in j as List<dynamic>? ?? const [])
          Lampiran.dariJson(l as Map<String, dynamic>),
      ];

  static String namaBaru(String asli) {
    final titik = asli.lastIndexOf('.');
    final akhiran = titik < 0
        ? ''
        : asli.substring(titik).replaceAll(RegExp(r'[^A-Za-z0-9.]'), '');
    return '${DateTime.now().microsecondsSinceEpoch}$akhiran';
  }

  /// Menyalin berkas ke folder lampiran.
  static Future<Lampiran> salin(
      File sumber, String nama, JenisLampiran jenis) async {
    if (await sumber.length() > batasByte) {
      throw const FileSystemException('Berkas lebih dari 20 MB');
    }
    await folder.create(recursive: true);
    final hasil =
        Lampiran(berkas: namaBaru(nama), nama: nama, jenis: jenis);
    await sumber.copy(hasil.lokasi.path);
    return hasil;
  }
}

/// Menghapus lampiran yang tidak dipakai lagi. [teksData] adalah isi semua
/// berkas data dan cadangan otomatis; berkas yang disebut di sana atau baru
/// berumur kurang dari sehari dipertahankan.
Future<void> bersihkanLampiran(
    Directory folder, List<String> teksData, DateTime sekarang) async {
  if (!await folder.exists()) return;
  await for (final f in folder.list()) {
    if (f is! File) continue;
    final nama = f.uri.pathSegments.last;
    if (teksData.any((t) => t.contains('"$nama"'))) continue;
    if (sekarang.difference(await f.lastModified()).inDays < 1) continue;
    await f.delete();
  }
}

/// Membaca semua data tersimpan lalu membersihkan lampiran. Bila ada yang
/// gagal dibaca, tidak ada yang dihapus.
Future<void> bersihkanDariDokumen(Directory dokumen) async {
  try {
    final otomatis = Directory('${dokumen.path}/cadangan_otomatis');
    final teks = [
      for (final folder in [dokumen, otomatis])
        if (await folder.exists())
          await for (final f in folder.list())
            if (f is File && f.path.contains('.json')) await f.readAsString(),
    ];
    await bersihkanLampiran(Lampiran.folder, teks, DateTime.now());
  } catch (_) {}
}
