import 'simpanan.dart';

/// Pilihan pengingat: menit sebelum kegiatan (null = tanpa pengingat).
const pilihanIngat = <int?, String>{
  null: 'Tidak',
  0: 'Tepat waktu',
  10: '10 menit',
  30: '30 menit',
  60: '1 jam',
  1440: '1 hari',
};

class Kegiatan {
  Kegiatan({
    required this.id,
    required this.judul,
    required this.waktu,
    this.tempat = '',
    this.keterangan = '',
    this.ingatMenit,
  });

  /// Juga dipakai sebagai id notifikasi (harus muat 32 bit).
  final int id;
  final String judul;
  final DateTime waktu;
  final String tempat;
  final String keterangan;
  final int? ingatMenit;

  DateTime? get waktuIngat => ingatMenit == null
      ? null
      : waktu.subtract(Duration(minutes: ingatMenit!));

  Map<String, Object?> keJson() => {
        'id': id,
        'judul': judul,
        'waktu': waktu.toIso8601String(),
        'tempat': tempat,
        'keterangan': keterangan,
        'ingatMenit': ingatMenit,
      };

  factory Kegiatan.dariJson(Map<String, dynamic> j) => Kegiatan(
        id: j['id'] as int,
        judul: j['judul'] as String,
        waktu: DateTime.parse(j['waktu'] as String),
        tempat: j['tempat'] as String,
        keterangan: j['keterangan'] as String,
        ingatMenit: j['ingatMenit'] as int?,
      );
}

/// Yang akan datang (terdekat dulu), lalu yang sudah lewat (terbaru dulu).
List<Kegiatan> urutkanKegiatan(List<Kegiatan> semua, DateTime sekarang) {
  final nanti = semua.where((k) => !k.waktu.isBefore(sekarang)).toList()
    ..sort((a, b) => a.waktu.compareTo(b.waktu));
  final lewat = semua.where((k) => k.waktu.isBefore(sekarang)).toList()
    ..sort((a, b) => b.waktu.compareTo(a.waktu));
  return [...nanti, ...lewat];
}

class SimpananKegiatan extends Simpanan<Kegiatan> {
  SimpananKegiatan(super.berkas)
      : super(dariJson: Kegiatan.dariJson, keJson: (k) => k.keJson());
}
