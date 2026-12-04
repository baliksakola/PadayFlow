import 'simpanan.dart';

enum Prioritas {
  rendah('Rendah'),
  sedang('Sedang'),
  tinggi('Tinggi');

  const Prioritas(this.label);
  final String label;
}

enum Status {
  belum('Belum'),
  proses('Proses'),
  selesai('Selesai');

  const Status(this.label);
  final String label;
}

class Pekerjaan {
  Pekerjaan({
    required this.id,
    required this.judul,
    this.keterangan = '',
    this.tenggat,
    this.prioritas = Prioritas.sedang,
    this.status = Status.belum,
    this.ingat = true,
  });

  final String id;
  final String judul;
  final String keterangan;
  final DateTime? tenggat;
  final Prioritas prioritas;
  final Status status;

  /// Ingatkan sehari sebelum dan pada hari tenggat.
  final bool ingat;

  /// Terlambat mulai sehari setelah tanggal tenggat.
  bool terlambat(DateTime sekarang) =>
      status != Status.selesai &&
      tenggat != null &&
      tenggat!.isBefore(
          DateTime(sekarang.year, sekarang.month, sekarang.day));

  Pekerjaan denganStatus(Status baru) => Pekerjaan(
        id: id,
        judul: judul,
        keterangan: keterangan,
        tenggat: tenggat,
        prioritas: prioritas,
        status: baru,
        ingat: ingat,
      );

  Map<String, Object?> keJson() => {
        'id': id,
        'judul': judul,
        'keterangan': keterangan,
        'tenggat': tenggat?.toIso8601String(),
        'prioritas': prioritas.name,
        'status': status.name,
        'ingat': ingat,
      };

  factory Pekerjaan.dariJson(Map<String, dynamic> j) => Pekerjaan(
        id: j['id'] as String,
        judul: j['judul'] as String,
        keterangan: j['keterangan'] as String,
        tenggat: j['tenggat'] == null
            ? null
            : DateTime.parse(j['tenggat'] as String),
        prioritas: Prioritas.values.byName(j['prioritas'] as String),
        status: Status.values.byName(j['status'] as String),
        ingat: j['ingat'] as bool? ?? true,
      );
}

/// Yang belum selesai di atas, lalu tenggat terdekat (tanpa tenggat terakhir),
/// lalu prioritas tertinggi.
List<Pekerjaan> urutkanPekerjaan(Iterable<Pekerjaan> semua) {
  final jauh = DateTime(9999);
  return semua.toList()
    ..sort((a, b) {
      final selesaiA = a.status == Status.selesai;
      if (selesaiA != (b.status == Status.selesai)) return selesaiA ? 1 : -1;
      final t = (a.tenggat ?? jauh).compareTo(b.tenggat ?? jauh);
      if (t != 0) return t;
      return b.prioritas.index.compareTo(a.prioritas.index);
    });
}

class SimpananPekerjaan extends Simpanan<Pekerjaan> {
  SimpananPekerjaan(super.berkas)
      : super(dariJson: Pekerjaan.dariJson, keJson: (p) => p.keJson());
}
