import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'mengajar.dart';

const judulKolom = ['No', 'Tanggal', 'Kelas', 'Jam ke', 'Materi', 'Catatan'];

String tanggalPendek(DateTime t) =>
    '${t.day.toString().padLeft(2, '0')}/'
    '${t.month.toString().padLeft(2, '0')}/${t.year}';

List<List<String>> barisLaporan(List<Jurnal> data) => [
      for (final (i, j) in data.indexed)
        [
          '${i + 1}',
          tanggalPendek(j.tanggal),
          j.kelas,
          j.jamKe,
          j.materi,
          j.catatan,
        ],
    ];

/// Huruf bawaan PDF hanya mengenal Latin-1.
String amanPdf(String s) {
  const ganti = {
    '‘': "'",
    '’': "'",
    '“': '"',
    '”': '"',
    '–': '-',
    '—': '-',
    '•': '-',
    '…': '...',
    '×': 'x',
  };
  return s.runes.map((r) {
    final c = String.fromCharCode(r);
    return ganti[c] ?? (r < 256 ? c : '?');
  }).join();
}

Future<Uint8List> buatPdf(
    List<Jurnal> data, String nama, String kelas, String periode) {
  final dok = pw.Document();
  dok.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4.landscape,
    maxPages: 200,
    build: (_) => [
      pw.Text('JURNAL MENGAJAR',
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 6),
      if (nama.isNotEmpty) pw.Text(amanPdf('Guru    : $nama')),
      pw.Text(amanPdf('Kelas   : $kelas')),
      pw.Text('Periode : $periode'),
      pw.SizedBox(height: 10),
      pw.TableHelper.fromTextArray(
        headers: judulKolom,
        data: [
          for (final b in barisLaporan(data)) [for (final s in b) amanPdf(s)],
        ],
        cellStyle: const pw.TextStyle(fontSize: 9),
        headerStyle:
            pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        headerDecoration: const pw.BoxDecoration(color: PdfColors.orange100),
        cellAlignment: pw.Alignment.topLeft,
        columnWidths: const {
          0: pw.FixedColumnWidth(28),
          1: pw.FixedColumnWidth(62),
          2: pw.FixedColumnWidth(70),
          3: pw.FixedColumnWidth(42),
          4: pw.FlexColumnWidth(3),
          5: pw.FlexColumnWidth(2),
        },
      ),
    ],
  ));
  return dok.save();
}

/// Teks untuk XML; karakter kendali yang dilarang XML dibuang.
String amanXml(String s) => s
    .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');

/// Berkas .xlsx minimal: satu lembar, semua sel berupa teks.
Uint8List buatXlsx(
    List<Jurnal> data, String nama, String kelas, String periode) {
  final baris = [
    ['JURNAL MENGAJAR'],
    if (nama.isNotEmpty) ['Guru', nama],
    ['Kelas', kelas],
    ['Periode', periode],
    <String>[],
    judulKolom,
    ...barisLaporan(data),
  ];
  final isi = StringBuffer();
  for (final b in baris) {
    isi.write('<row>');
    for (final s in b) {
      isi.write('<c t="inlineStr"><is><t xml:space="preserve">'
          '${amanXml(s)}</t></is></c>');
    }
    isi.write('</row>');
  }

  const kepala = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
  const ns = 'http://schemas.openxmlformats.org';
  const jenis = 'application/vnd.openxmlformats-officedocument.spreadsheetml';
  final berkas = {
    '[Content_Types].xml': '$kepala<Types xmlns="$ns/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="$jenis.sheet.main+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="$jenis.worksheet+xml"/>'
        '</Types>',
    '_rels/.rels': '$kepala<Relationships xmlns="$ns/package/2006/relationships">'
        '<Relationship Id="rId1" Type="$ns/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>',
    'xl/workbook.xml': '$kepala<workbook xmlns="$ns/spreadsheetml/2006/main" '
        'xmlns:r="$ns/officeDocument/2006/relationships">'
        '<sheets><sheet name="Jurnal" sheetId="1" r:id="rId1"/></sheets></workbook>',
    'xl/_rels/workbook.xml.rels':
        '$kepala<Relationships xmlns="$ns/package/2006/relationships">'
            '<Relationship Id="rId1" Type="$ns/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
            '</Relationships>',
    'xl/worksheets/sheet1.xml':
        '$kepala<worksheet xmlns="$ns/spreadsheetml/2006/main">'
            '<cols><col min="1" max="1" width="9" customWidth="1"/>'
            '<col min="2" max="4" width="16" customWidth="1"/>'
            '<col min="5" max="6" width="45" customWidth="1"/></cols>'
            '<sheetData>$isi</sheetData></worksheet>',
  };
  final arsip = Archive();
  for (final e in berkas.entries) {
    final b = utf8.encode(e.value);
    arsip.addFile(ArchiveFile(e.key, b.length, b));
  }
  return Uint8List.fromList(ZipEncoder().encode(arsip));
}
