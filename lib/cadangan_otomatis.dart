import 'dart:io';

import 'cadangan.dart';

/// Satu berkas per hari di penyimpanan aplikasi; 7 hari terakhir disimpan.
/// Ikut hilang bila aplikasi dihapus.
class CadanganOtomatis {
  CadanganOtomatis(this.folder);

  final Directory folder;
  static Future<void> _antrean = Future.value();
  static final _nama = RegExp(r'\d{4}-\d{2}-\d{2}\.json$');

  /// Terbaru dulu.
  Future<List<File>> daftar() async {
    if (!await folder.exists()) return [];
    final hasil = [
      await for (final f in folder.list())
        if (f is File && _nama.hasMatch(f.path)) f,
    ];
    return hasil..sort((a, b) => b.path.compareTo(a.path));
  }

  Future<void> simpan(IsiCadangan isi, DateTime saat) {
    final tugas = _antrean.then((_) => _simpan(isi, saat));
    _antrean = tugas.catchError((_) {});
    return tugas;
  }

  Future<void> _simpan(IsiCadangan isi, DateTime saat) async {
    // Data kosong tidak menimpa cadangan yang masih berisi.
    if (isi.catatan.isEmpty &&
        isi.pekerjaan.isEmpty &&
        isi.kegiatan.isEmpty &&
        (isi.jurnal ?? const []).isEmpty &&
        (isi.jadwal ?? const []).isEmpty) {
      return;
    }
    await folder.create(recursive: true);
    final tujuan =
        '${folder.path}/${saat.toIso8601String().substring(0, 10)}.json';
    final sementara = File('$tujuan.tmp');
    await sementara.writeAsString(isi.keTeks(), flush: true);
    await sementara.rename(tujuan);
    for (final lama in (await daftar()).skip(7)) {
      await lama.delete();
    }
  }
}
