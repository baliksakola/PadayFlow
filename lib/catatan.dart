import 'simpanan.dart';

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

class SimpananCatatan extends Simpanan<Catatan> {
  SimpananCatatan(super.berkas)
      : super(dariJson: Catatan.dariJson, keJson: (c) => c.keJson());
}
