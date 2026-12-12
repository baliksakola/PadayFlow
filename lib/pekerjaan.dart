import 'lampiran.dart';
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

class SubTugas {
  const SubTugas(this.judul, {this.selesai = false});

  final String judul;
  final bool selesai;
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
    this.sub = const [],
    this.lampiran = const [],
    this.selesaiPada,
  });

  /// Kapan ditandai selesai; kosong untuk data lama.
  final DateTime? selesaiPada;

  final List<Lampiran> lampiran;

  final List<SubTugas> sub;

  /// "2/5", atau kosong bila tanpa sub-tugas.
  String get kemajuan => sub.isEmpty
      ? ''
      : '${sub.where((s) => s.selesai).length}/${sub.length}';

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
        sub: sub,
        lampiran: lampiran,
        selesaiPada: baru == Status.selesai
            ? (status == Status.selesai ? selesaiPada : DateTime.now())
            : null,
      );

  Map<String, Object?> keJson() => {
        'id': id,
        'judul': judul,
        'keterangan': keterangan,
        'tenggat': tenggat?.toIso8601String(),
        'prioritas': prioritas.name,
        'status': status.name,
        'ingat': ingat,
        'selesaiPada': selesaiPada?.toIso8601String(),
        'lampiran': [for (final l in lampiran) l.keJson()],
        'sub': [
          for (final s in sub) {'judul': s.judul, 'selesai': s.selesai},
        ],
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
        lampiran: Lampiran.daftar(j['lampiran']),
        selesaiPada: j['selesaiPada'] == null
            ? null
            : DateTime.parse(j['selesaiPada'] as String),
        sub: [
          for (final s in j['sub'] as List<dynamic>? ?? const [])
            SubTugas((s as Map<String, dynamic>)['judul'] as String,
                selesai: s['selesai'] as bool),
        ],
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
