import 'dart:convert';
import 'dart:io';

/// Menyimpan daftar data ke satu berkas JSON di HP.
class Simpanan<T> {
  Simpanan(this.berkas, {required this.dariJson, required this.keJson});

  final File berkas;
  final T Function(Map<String, dynamic>) dariJson;
  final Map<String, Object?> Function(T) keJson;
  Future<void> _antrean = Future.value();

  Future<List<T>> muat() async {
    await _antrean; // tunggu penyimpanan yang masih berjalan
    if (!await berkas.exists()) return [];
    final data = jsonDecode(await berkas.readAsString()) as List<dynamic>;
    return [for (final j in data) dariJson(j as Map<String, dynamic>)];
  }

  /// Tulis ke berkas sementara lalu ganti nama, agar data lama tidak rusak
  /// bila aplikasi terhenti saat menyimpan. Penulisan dijalankan berurutan.
  Future<void> simpan(List<T> semua) {
    final isi = jsonEncode([for (final d in semua) keJson(d)]);
    final tugas = _antrean.then((_) async {
      final sementara = File('${berkas.path}.tmp');
      await sementara.writeAsString(isi, flush: true);
      await sementara.rename(berkas.path);
    });
    _antrean = tugas.catchError((_) {});
    return tugas;
  }
}
