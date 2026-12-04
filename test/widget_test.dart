import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:padayflow/cadangan.dart';
import 'package:padayflow/catatan.dart';
import 'package:padayflow/halaman_beranda.dart';
import 'package:padayflow/kegiatan.dart';
import 'package:padayflow/main.dart';
import 'package:padayflow/pekerjaan.dart';

Catatan buat(String id, String judul,
        {bool sematkan = false, String kategori = ''}) =>
    Catatan(
      id: id,
      judul: judul,
      isi: '',
      kategori: kategori,
      disematkan: sematkan,
      diubah: DateTime(2026, 1, int.parse(id)),
    );

void main() {
  test('pencarian, kategori, dan urutan sematan', () {
    final semua = [
      buat('1', 'Rapat guru', sematkan: true),
      buat('2', 'Belanja', kategori: 'Rumah'),
      buat('3', 'Rapat wali'),
    ];
    expect(saringCatatan(semua, 'RAPAT', null).map((c) => c.id), ['1', '3']);
    expect(saringCatatan(semua, '', 'Rumah').single.id, '2');
  });

  test('catatan tersimpan dan terbaca kembali', () async {
    final folder = await Directory.systemTemp.createTemp();
    addTearDown(() => folder.delete(recursive: true));
    final simpanan = SimpananCatatan(File('${folder.path}/c.json'));
    expect(await simpanan.muat(), isEmpty);
    await simpanan.simpan([buat('1', 'Satu', sematkan: true)]);
    await simpanan.simpan([buat('2', 'Dua')]);
    expect((await simpanan.muat()).single.judul, 'Dua');
  });

  test('urutan, keterlambatan, dan simpanan pekerjaan', () {
    final a = Pekerjaan(id: 'a', judul: 'A');
    final b = Pekerjaan(id: 'b', judul: 'B', tenggat: DateTime(2026, 1, 5));
    final c = b.denganStatus(Status.selesai);
    expect(urutkanPekerjaan([c, a, b]), [b, a, c]);
    expect(b.terlambat(DateTime(2026, 1, 5, 23)), isFalse);
    expect(b.terlambat(DateTime(2026, 1, 6)), isTrue);
    expect(c.terlambat(DateTime(2026, 2)), isFalse);
    expect(Pekerjaan.dariJson(b.keJson().cast()).tenggat, b.tenggat);
  });

  test('urutan dan waktu pengingat kegiatan', () {
    Kegiatan k(int id, int hari) =>
        Kegiatan(id: id, judul: '$id', waktu: DateTime(2026, 1, hari, 8));
    final urut = urutkanKegiatan(
        [k(1, 1), k(2, 9), k(3, 5), k(4, 2)], DateTime(2026, 1, 3));
    expect(urut.map((e) => e.id), [3, 2, 4, 1]);
    final r = Kegiatan(
        id: 5, judul: 'R', waktu: DateTime(2026, 1, 1, 8), ingatMenit: 30);
    expect(r.waktuIngat, DateTime(2026, 1, 1, 7, 30));
    expect(Kegiatan.dariJson(r.keJson().cast()).waktuIngat, r.waktuIngat);
  });

  test('ringkasan beranda', () {
    final sekarang = DateTime(2026, 1, 10, 12);
    Pekerjaan p(String id, int hari) =>
        Pekerjaan(id: id, judul: id, tenggat: DateTime(2026, 1, hari));
    expect(
        pekerjaanMendesak([p('jauh', 18), p('pas', 17), p('telat', 2)], sekarang)
            .map((e) => e.id),
        ['telat', 'pas']);
    Kegiatan k(int id, DateTime w) => Kegiatan(id: id, judul: '$id', waktu: w);
    expect(
        kegiatanHariIni([
          k(1, DateTime(2026, 1, 10, 15)),
          k(2, DateTime(2026, 1, 11)),
          k(3, DateTime(2026, 1, 10, 7)),
        ], sekarang)
            .map((e) => e.id),
        [3, 1]);
  });

  test('cadangan bisa dipulihkan dan berkas asing ditolak', () {
    final teks = IsiCadangan(
      [buat('1', 'Satu')],
      [Pekerjaan(id: 'p', judul: 'P')],
      [Kegiatan(id: 7, judul: 'K', waktu: DateTime(2026, 2, 1, 9))],
    ).keTeks();
    final isi = IsiCadangan.dariTeks(teks);
    expect(isi.catatan.single.judul, 'Satu');
    expect(isi.pekerjaan.single.id, 'p');
    expect(isi.kegiatan.single.id, 7);
    for (final rusak in ['bukan json', '[]', '{"aplikasi":"lain"}',
      '{"aplikasi":"PaDayFlow","versi":1,"catatan":[{}]}']) {
      expect(() => IsiCadangan.dariTeks(rusak), throwsFormatException);
    }
  });

  testWidgets('menu bawah berpindah halaman', (tester) async {
    await tester.pumpWidget(
        PaDayFlowApp(
      simpanan: SimpananCatatan(File('tidak-ada.json')),
      pekerjaan: SimpananPekerjaan(File('tidak-ada-2.json')),
      kegiatan: SimpananKegiatan(File('tidak-ada-3.json')),
    ));
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('PaDayFlow'), findsOneWidget);
    await tester.tap(find.text('Kegiatan'));
    // Bukan pumpAndSettle: indikator memuat berputar terus saat tes.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Kegiatan'), findsNWidgets(2));
  });
}
