import 'dart:convert';
import 'dart:io';

class Catatan {
  Catatan({
    required this.id,
    required this.judul,
    required this.isi,
    required this.kategori,
    required this.disematkan,
    required this.diubah,
  });

  final String id;
  final String judul;
  final String isi;
  final String kategori;
  final bool disematkan;
  final DateTime diubah;

  Map<String, Object> keJson() => {
        'id': id,
        'judul': judul,
        'isi': isi,
        'kategori': kategori,
        'disematkan': disematkan,
        'diubah': diubah.toIso8601String(),
      };

  factory Catatan.dariJson(Map<String, dynamic> j) => Catatan(
        id: j['id'] as String,
        judul: j['judul'] as String,
        isi: j['isi'] as String,
        kategori: j['kategori'] as String,
        disematkan: j['disematkan'] as bool,
        diubah: DateTime.parse(j['diubah'] as String),
      );
}

/// Cari di judul, isi, dan kategori. Yang disematkan tampil paling atas.
List<Catatan> saringCatatan(List<Catatan> semua, String kata, String? kategori) {
  final k = kata.trim().toLowerCase();
  final hasil = semua.where((c) {
    if (kategori != null && c.kategori != kategori) return false;
    return '${c.judul}\n${c.isi}\n${c.kategori}'.toLowerCase().contains(k);
  }).toList();
  hasil.sort((a, b) {
    if (a.disematkan != b.disematkan) return a.disematkan ? -1 : 1;
    return b.diubah.compareTo(a.diubah);
  });
  return hasil;
}

/// Menyimpan catatan ke satu berkas JSON di HP.
class SimpananCatatan {
  SimpananCatatan(this.berkas);

  final File berkas;
  Future<void> _antrean = Future.value();

  Future<List<Catatan>> muat() async {
    if (!await berkas.exists()) return [];
    final data = jsonDecode(await berkas.readAsString()) as List<dynamic>;
    return [for (final j in data) Catatan.dariJson(j as Map<String, dynamic>)];
  }

  /// Tulis ke berkas sementara lalu ganti nama, agar data lama tidak rusak
  /// bila aplikasi terhenti saat menyimpan. Penulisan dijalankan berurutan.
  Future<void> simpan(List<Catatan> semua) {
    final isi = jsonEncode([for (final c in semua) c.keJson()]);
    final tugas = _antrean.then((_) async {
      final sementara = File('${berkas.path}.tmp');
      await sementara.writeAsString(isi, flush: true);
      await sementara.rename(berkas.path);
    });
    _antrean = tugas.catchError((_) {});
    return tugas;
  }
}
