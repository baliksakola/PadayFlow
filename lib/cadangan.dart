import 'dart:convert';

import 'catatan.dart';
import 'kegiatan.dart';
import 'pekerjaan.dart';

class IsiCadangan {
  IsiCadangan(this.catatan, this.pekerjaan, this.kegiatan);

  final List<Catatan> catatan;
  final List<Pekerjaan> pekerjaan;
  final List<Kegiatan> kegiatan;

  String keTeks() => jsonEncode({
        'aplikasi': 'PaDayFlow',
        'versi': 1,
        'catatan': [for (final c in catatan) c.keJson()],
        'pekerjaan': [for (final p in pekerjaan) p.keJson()],
        'kegiatan': [for (final k in kegiatan) k.keJson()],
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
      );
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Berkas cadangan rusak');
    }
  }
}
