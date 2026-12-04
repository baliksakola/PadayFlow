import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Pengaturan kecil; tidak ikut dicadangkan.
class Pengaturan extends ChangeNotifier {
  Pengaturan(this.berkas);

  final File berkas;
  bool kunci = false;
  DateTime? cadanganTerakhir;

  /// Awal hitungan bila belum pernah mencadangkan.
  DateTime mulai = DateTime.now();

  Future<void> muat() async {
    try {
      if (!await berkas.exists()) return await _simpan();
      final j = jsonDecode(await berkas.readAsString()) as Map<String, dynamic>;
      kunci = j['kunci'] as bool? ?? false;
      mulai = DateTime.parse(j['mulai'] as String);
      final c = j['cadanganTerakhir'] as String?;
      cadanganTerakhir = c == null ? null : DateTime.parse(c);
    } catch (_) {
      // Pengaturan rusak: pakai bawaan, data utama tidak terpengaruh.
    }
  }

  Future<void> _simpan() => berkas.writeAsString(
        jsonEncode({
          'kunci': kunci,
          'mulai': mulai.toIso8601String(),
          'cadanganTerakhir': cadanganTerakhir?.toIso8601String(),
        }),
        flush: true,
      );

  Future<void> aturKunci(bool aktif) async {
    kunci = aktif;
    await _simpan();
    notifyListeners();
  }

  Future<void> catatCadangan(DateTime saat) async {
    cadanganTerakhir = saat;
    await _simpan();
  }

  DateTime get jatuhTempoCadangan {
    final d = cadanganTerakhir ?? mulai;
    return DateTime(d.year, d.month, d.day + 7, 19);
  }
}

bool perluCadangan(Pengaturan p, bool adaData, DateTime sekarang) =>
    adaData &&
    sekarang.difference(p.cadanganTerakhir ?? p.mulai).inDays >= 7;
