import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'cadangan.dart';
import 'lampiran.dart';

Iterable<Lampiran> semuaLampiran(IsiCadangan isi) => [
      for (final c in isi.catatan) ...c.lampiran,
      for (final p in isi.pekerjaan) ...p.lampiran,
    ];

/// data.json ditambah folder lampiran/.
Future<Uint8List> buatZip(IsiCadangan isi) async {
  final arsip = Archive();
  void tambah(String nama, List<int> b) =>
      arsip.addFile(ArchiveFile(nama, b.length, b));
  tambah('data.json', utf8.encode(isi.keTeks()));
  for (final l in semuaLampiran(isi)) {
    if (await l.lokasi.exists()) {
      tambah('lampiran/${l.berkas}', await l.lokasi.readAsBytes());
    }
  }
  return Uint8List.fromList(ZipEncoder().encode(arsip));
}

class CadanganTerbaca {
  CadanganTerbaca(this.isi, this.lampiran);

  final IsiCadangan isi;
  final Map<String, List<int>> lampiran;

  Future<void> tulisLampiran() async {
    if (lampiran.isEmpty) return;
    await Lampiran.folder.create(recursive: true);
    for (final e in lampiran.entries) {
      await File('${Lampiran.folder.path}/${e.key}')
          .writeAsBytes(e.value, flush: true);
    }
  }
}

/// Menerima ZIP, atau JSON dari versi sebelumnya.
CadanganTerbaca bacaCadangan(List<int> byte) {
  try {
    if (byte.length < 2 || byte[0] != 0x50 || byte[1] != 0x4B) {
      return CadanganTerbaca(IsiCadangan.dariTeks(utf8.decode(byte)), {});
    }
    final arsip = ZipDecoder().decodeBytes(byte);
    final data = arsip.findFile('data.json');
    if (data == null) throw const FormatException('data.json tidak ada');
    final isi = IsiCadangan.dariTeks(utf8.decode(data.content as List<int>));
    final berkas = <String, List<int>>{};
    // Hanya lampiran yang disebut data; namanya sudah diperiksa.
    for (final l in semuaLampiran(isi)) {
      final f = arsip.findFile('lampiran/${l.berkas}');
      if (f != null) berkas[l.berkas] = f.content as List<int>;
    }
    return CadanganTerbaca(isi, berkas);
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('Berkas cadangan rusak');
  }
}
