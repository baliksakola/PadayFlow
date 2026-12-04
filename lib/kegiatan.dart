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

enum Ulang {
  tidak('Tidak'),
  harian('Harian'),
  mingguan('Mingguan'),
  bulanan('Bulanan');

  const Ulang(this.label);
  final String label;
}

class Kegiatan {
  Kegiatan({
    required this.id,
    required this.judul,
    required this.waktu,
    this.tempat = '',
    this.keterangan = '',
    this.ingatMenit,
    this.ulang = Ulang.tidak,
    this.lewati = const {},
  });

  /// Tanggal (yyyy-mm-dd) yang dilewati pada kegiatan berulang.
  final Set<String> lewati;

  static String kunciTanggal(DateTime t) =>
      t.toIso8601String().substring(0, 10);

  /// Juga dipakai sebagai id notifikasi (harus muat 32 bit).
  final int id;
  final String judul;
  final DateTime waktu;
  final String tempat;
  final String keterangan;
  final int? ingatMenit;
  final Ulang ulang;

  DateTime? get waktuIngat => ingatPada(waktu);

  DateTime? ingatPada(DateTime kejadian) => ingatMenit == null
      ? null
      : kejadian.subtract(Duration(minutes: ingatMenit!));

  DateTime _ke(int i) {
    final w = waktu;
    switch (ulang) {
      case Ulang.tidak:
        return w;
      case Ulang.harian:
        return DateTime(w.year, w.month, w.day + i, w.hour, w.minute);
      case Ulang.mingguan:
        return DateTime(w.year, w.month, w.day + 7 * i, w.hour, w.minute);
      case Ulang.bulanan:
        // Tanggal 31 jatuh di hari terakhir pada bulan yang lebih pendek.
        final akhir = DateTime(w.year, w.month + i + 1, 0).day;
        return DateTime(w.year, w.month + i, w.day < akhir ? w.day : akhir,
            w.hour, w.minute);
    }
  }

  /// Kejadian mulai [dari], berurutan. Kegiatan berulang tidak ada habisnya.
  Iterable<DateTime> kejadian(DateTime dari) sync* {
    if (ulang == Ulang.tidak) {
      if (!waktu.isBefore(dari)) yield waktu;
      return;
    }
    for (var i = 0;; i++) {
      final k = _ke(i);
      if (!k.isBefore(dari) && !lewati.contains(kunciTanggal(k))) yield k;
    }
  }

  /// Kejadian berikutnya; untuk yang tidak berulang dan sudah lewat: [waktu].
  DateTime berikutnya(DateTime sekarang) =>
      kejadian(sekarang).firstOrNull ?? waktu;

  /// Waktu kejadian pada tanggal [hari], bila ada.
  DateTime? padaHari(DateTime hari) {
    final k = kejadian(DateTime(hari.year, hari.month, hari.day)).firstOrNull;
    final besok = DateTime(hari.year, hari.month, hari.day + 1);
    return k != null && k.isBefore(besok) ? k : null;
  }

  Map<String, Object?> keJson() => {
        'id': id,
        'judul': judul,
        'waktu': waktu.toIso8601String(),
        'tempat': tempat,
        'keterangan': keterangan,
        'ingatMenit': ingatMenit,
        'ulang': ulang.name,
        'lewati': lewati.toList(),
      };

  factory Kegiatan.dariJson(Map<String, dynamic> j) => Kegiatan(
        id: j['id'] as int,
        judul: j['judul'] as String,
        waktu: DateTime.parse(j['waktu'] as String),
        tempat: j['tempat'] as String,
        keterangan: j['keterangan'] as String,
        ingatMenit: j['ingatMenit'] as int?,
        ulang: Ulang.values.byName(j['ulang'] as String? ?? 'tidak'),
        lewati: {...(j['lewati'] as List<dynamic>? ?? const []).cast<String>()},
      );
}

/// Yang akan datang (terdekat dulu), lalu yang sudah lewat (terbaru dulu).
List<Kegiatan> urutkanKegiatan(List<Kegiatan> semua, DateTime sekarang) {
  DateTime w(Kegiatan k) => k.berikutnya(sekarang);
  final nanti = semua.where((k) => !w(k).isBefore(sekarang)).toList()
    ..sort((a, b) => w(a).compareTo(w(b)));
  final lewat = semua.where((k) => w(k).isBefore(sekarang)).toList()
    ..sort((a, b) => w(b).compareTo(w(a)));
  return [...nanti, ...lewat];
}

class SimpananKegiatan extends Simpanan<Kegiatan> {
  SimpananKegiatan(super.berkas)
      : super(dariJson: Kegiatan.dariJson, keJson: (k) => k.keJson());
}
