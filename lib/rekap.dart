import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'laporan.dart';
import 'mengajar.dart';
import 'pekerjaan.dart';

const namaBulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Banyaknya jam pelajaran dari isian "Jam ke": "1-3" = 3, "1,2" = 2.
/// Isian kosong atau tidak dikenali dihitung 1.
int jumlahJam(String jamKe) {
  var total = 0;
  for (final bagian in jamKe.split(',')) {
    final r = RegExp(r'^\s*(\d+)\s*(?:[-–]\s*(\d+))?\s*$').firstMatch(bagian);
    if (r == null) return 1;
    final awal = int.parse(r[1]!);
    final akhir = r[2] == null ? awal : int.parse(r[2]!);
    total += akhir >= awal && akhir - awal < 20 ? akhir - awal + 1 : 1;
  }
  return total;
}

class RekapKelas {
  RekapKelas(this.kelas, this.pertemuan, this.jam, this.materi);

  final String kelas;
  final int pertemuan;
  final int jam;

  /// Materi tanpa pengulangan, menurut urutan tanggal.
  final List<String> materi;
}

class Rekap {
  Rekap(this.bulan, this.kelas, this.selesai);

  final DateTime bulan;
  final List<RekapKelas> kelas;
  final List<Pekerjaan> selesai;

  String get judul => '${namaBulan[bulan.month - 1]} ${bulan.year}';
  int get pertemuan => kelas.fold(0, (n, k) => n + k.pertemuan);
  int get jam => kelas.fold(0, (n, k) => n + k.jam);
  bool get kosong => kelas.isEmpty && selesai.isEmpty;
}

Rekap susunRekap(
    List<Jurnal> jurnal, List<Pekerjaan> pekerjaan, DateTime bulan) {
  bool diBulan(DateTime t) => t.year == bulan.year && t.month == bulan.month;
  final perKelas = <String, List<Jurnal>>{};
  final urut = jurnal.where((j) => diBulan(j.tanggal)).toList()
    ..sort((a, b) => a.tanggal.compareTo(b.tanggal));
  for (final j in urut) {
    perKelas.putIfAbsent(j.kelas, () => []).add(j);
  }
  return Rekap(
    bulan,
    [
      for (final k in perKelas.keys.toList()..sort())
        RekapKelas(
          k,
          perKelas[k]!.length,
          perKelas[k]!.fold(0, (n, j) => n + jumlahJam(j.jamKe)),
          {for (final j in perKelas[k]!) j.materi}.toList(),
        ),
    ],
    pekerjaan
        .where((p) =>
            p.status == Status.selesai &&
            p.selesaiPada != null &&
            diBulan(p.selesaiPada!))
        .toList()
      ..sort((a, b) => a.selesaiPada!.compareTo(b.selesaiPada!)),
  );
}

Future<Uint8List> buatPdfRekap(Rekap r, String nama) {
  final tebal = pw.TextStyle(fontWeight: pw.FontWeight.bold);
  final dok = pw.Document();
  dok.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    maxPages: 200,
    build: (_) => [
      pw.Text('REKAP BULANAN',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 6),
      if (nama.isNotEmpty) pw.Text(amanPdf('Guru  : $nama')),
      pw.Text('Bulan : ${r.judul}'),
      pw.Text('Total : ${r.pertemuan} pertemuan, ${r.jam} jam pelajaran'),
      pw.SizedBox(height: 10),
      if (r.kelas.isNotEmpty)
        pw.TableHelper.fromTextArray(
          headers: ['Kelas', 'Pertemuan', 'Jam', 'Materi'],
          data: [
            for (final k in r.kelas)
              [
                amanPdf(k.kelas),
                '${k.pertemuan}',
                '${k.jam}',
                amanPdf(k.materi.join('\n')),
              ],
          ],
          cellStyle: const pw.TextStyle(fontSize: 9),
          headerStyle:
              pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          headerDecoration:
              const pw.BoxDecoration(color: PdfColors.orange100),
          cellAlignment: pw.Alignment.topLeft,
          columnWidths: const {
            0: pw.FixedColumnWidth(80),
            1: pw.FixedColumnWidth(60),
            2: pw.FixedColumnWidth(32),
            3: pw.FlexColumnWidth(),
          },
        ),
      pw.SizedBox(height: 14),
      pw.Text('Pekerjaan selesai (${r.selesai.length})', style: tebal),
      for (final p in r.selesai)
        pw.Text(
            amanPdf('- ${tanggalPendek(p.selesaiPada!)}  ${p.judul}'),
            style: const pw.TextStyle(fontSize: 10)),
    ],
  ));
  return dok.save();
}
