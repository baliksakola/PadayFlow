import 'dart:convert';

import 'catatan.dart';
import 'kegiatan.dart';
import 'mengajar.dart';
import 'pekerjaan.dart';

class IsiCadangan {
  IsiCadangan(this.catatan, this.pekerjaan, this.kegiatan,
      {this.jadwal, this.jurnal});

  /// Null pada cadangan lama: data mengajar di HP tidak diganti.
  final List<SlotJadwal>? jadwal;
  final List<Jurnal>? jurnal;

  final List<Catatan> catatan;
  final List<Pekerjaan> pekerjaan;
  final List<Kegiatan> kegiatan;

  String keTeks() => jsonEncode({
        'aplikasi': 'PaDayFlow',
        'versi': 1,
        'catatan': [for (final c in catatan) c.keJson()],
        'pekerjaan': [for (final p in pekerjaan) p.keJson()],
        'kegiatan': [for (final k in kegiatan) k.keJson()],
        if (jadwal != null) 'jadwal': [for (final s in jadwal!) s.keJson()],
        if (jurnal != null) 'jurnal': [for (final j in jurnal!) j.keJson()],
      });

  /// Melempar [FormatException] bila bukan cadangan yang utuh, sehingga
  /// data di HP tidak disentuh.
  factory IsiCadangan.dariTeks(String teks) {
    try {
      final j = jsonDecode(teks) as Map<String, dynamic>;
      if (j['aplikasi'] != 'PaDayFlow' || j['versi'] != 1) {
        throw const FormatException('Bukan cadangan PaDayFlow');
      }
      List<T> baca<T>(String kunci, T Function(Map<String, dynamic>) buat) => [
            for (final d in j[kunci] as List<dynamic>)
              buat(d as Map<String, dynamic>),
          ];
      return IsiCadangan(
        baca('catatan', Catatan.dariJson),
        baca('pekerjaan', Pekerjaan.dariJson),
        baca('kegiatan', Kegiatan.dariJson),
        jadwal: j['jadwal'] == null
            ? null
            : baca('jadwal', SlotJadwal.dariJson),
        jurnal: j['jurnal'] == null ? null : baca('jurnal', Jurnal.dariJson),
      );
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Berkas cadangan rusak');
    }
  }
}
