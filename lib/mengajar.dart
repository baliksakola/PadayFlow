import 'simpanan.dart';

const namaHari = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

String idBaru() => DateTime.now().microsecondsSinceEpoch.toString();

class SlotJadwal {
  SlotJadwal({
    required this.id,
    required this.hari,
    required this.kelas,
    this.jamKe = '',
    this.mulai = '',
    this.selesai = '',
  });

  final String id;

  /// 1 = Senin, sama dengan [DateTime.weekday].
  final int hari;
  final String kelas;
  final String jamKe;
  final String mulai;
  final String selesai;

  String get waktu => [
        if (jamKe.isNotEmpty) 'Jam ke $jamKe',
        if (mulai.isNotEmpty) '$mulai-$selesai',
      ].join(', ');

  Map<String, Object?> keJson() => {
        'id': id,
        'hari': hari,
        'kelas': kelas,
        'jamKe': jamKe,
        'mulai': mulai,
        'selesai': selesai,
      };

  factory SlotJadwal.dariJson(Map<String, dynamic> j) {
    final hari = j['hari'] as int;
    if (hari < 1 || hari > 7) throw const FormatException('Hari tidak sah');
    return SlotJadwal(
      id: j['id'] as String,
      hari: hari,
      kelas: j['kelas'] as String,
      jamKe: j['jamKe'] as String,
      mulai: j['mulai'] as String,
      selesai: j['selesai'] as String,
    );
  }
}

class Jurnal {
  Jurnal({
    required this.id,
    required this.tanggal,
    required this.kelas,
    this.jamKe = '',
    required this.materi,
    this.catatan = '',
  });

  final String id;
  final DateTime tanggal;
  final String kelas;
  final String jamKe;
  final String materi;
  final String catatan;

  Map<String, Object?> keJson() => {
        'id': id,
        'tanggal': tanggal.toIso8601String(),
        'kelas': kelas,
        'jamKe': jamKe,
        'materi': materi,
        'catatan': catatan,
      };

  factory Jurnal.dariJson(Map<String, dynamic> j) => Jurnal(
        id: j['id'] as String,
        tanggal: DateTime.parse(j['tanggal'] as String),
        kelas: j['kelas'] as String,
        jamKe: j['jamKe'] as String,
        materi: j['materi'] as String,
        catatan: j['catatan'] as String,
      );
}

List<SlotJadwal> urutkanJadwal(Iterable<SlotJadwal> semua) => semua.toList()
  ..sort((a, b) {
    final h = a.hari.compareTo(b.hari);
    return h != 0 ? h : a.mulai.compareTo(b.mulai);
  });

/// Jurnal dalam periode (kedua tanggal ikut), terlama dulu.
List<Jurnal> saringJurnal(
    Iterable<Jurnal> semua, DateTime dari, DateTime sampai, String? kelas) {
  final akhir = DateTime(sampai.year, sampai.month, sampai.day + 1);
  return semua
      .where((j) =>
          !j.tanggal.isBefore(DateTime(dari.year, dari.month, dari.day)) &&
          j.tanggal.isBefore(akhir) &&
          (kelas == null || j.kelas == kelas))
      .toList()
    ..sort((a, b) {
      final t = a.tanggal.compareTo(b.tanggal);
      return t != 0 ? t : a.jamKe.compareTo(b.jamKe);
    });
}

class SimpananMengajar {
  SimpananMengajar(this.jadwal, this.jurnal);

  final Simpanan<SlotJadwal> jadwal;
  final Simpanan<Jurnal> jurnal;
}
