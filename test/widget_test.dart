import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padayflow/cadangan.dart';
import 'package:padayflow/cadangan_otomatis.dart';
import 'package:padayflow/cadangan_zip.dart';
import 'package:padayflow/lampiran.dart';
import 'package:padayflow/halaman_mengajar.dart';
import 'package:padayflow/halaman_catatan.dart';
import 'package:padayflow/halaman_pekerjaan.dart';
import 'package:padayflow/halaman_kegiatan.dart';
import 'package:padayflow/tampilan.dart';
import 'package:padayflow/rekap.dart';
import 'package:padayflow/halaman_pencarian.dart';
import 'package:padayflow/catatan.dart';
import 'package:padayflow/halaman_beranda.dart';
import 'package:padayflow/kegiatan.dart';
import 'package:padayflow/laporan.dart';
import 'package:padayflow/mengajar.dart';
import 'package:padayflow/simpanan.dart';
import 'package:padayflow/main.dart';
import 'package:padayflow/pekerjaan.dart';
import 'package:padayflow/pengaturan.dart';
import 'package:padayflow/pengingat.dart';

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
        kegiatanPada([
          k(1, DateTime(2026, 1, 10, 15)),
          k(2, DateTime(2026, 1, 11)),
          k(3, DateTime(2026, 1, 10, 7)),
        ], sekarang)
            .map((e) => e.$1.id),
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

  test('pengulangan kegiatan', () {
    Kegiatan k(Ulang u, DateTime w) =>
        Kegiatan(id: 1, judul: 'k', waktu: w, ulang: u, ingatMenit: 10);
    final bulanan = k(Ulang.bulanan, DateTime(2026, 1, 31, 8));
    expect(bulanan.kejadian(DateTime(2026)).take(3), [
      DateTime(2026, 1, 31, 8),
      DateTime(2026, 2, 28, 8),
      DateTime(2026, 3, 31, 8),
    ]);
    final mingguan = k(Ulang.mingguan, DateTime(2026, 1, 5, 7));
    expect(mingguan.berikutnya(DateTime(2026, 1, 6)), DateTime(2026, 1, 12, 7));
    expect(mingguan.padaHari(DateTime(2026, 1, 19)), DateTime(2026, 1, 19, 7));
    expect(mingguan.padaHari(DateTime(2026, 1, 20)), isNull);
    expect(mingguan.padaHari(DateTime(2025, 12, 29)), isNull);
    expect(Kegiatan.dariJson(mingguan.keJson().cast()).ulang, Ulang.mingguan);
  });

  test('rencana notifikasi dan pengingat cadangan', () {
    final sekarang = DateTime(2026, 1, 10, 12);
    final rencana = susunNotifikasi(
      [
        Kegiatan(
            id: 1,
            judul: 'harian',
            waktu: DateTime(2026, 1, 1, 8),
            ulang: Ulang.harian,
            ingatMenit: 0),
      ],
      [
        Pekerjaan(id: 'p', judul: 'tugas', tenggat: DateTime(2026, 1, 12)),
        Pekerjaan(
            id: 'q',
            judul: 'selesai',
            tenggat: DateTime(2026, 1, 12),
            status: Status.selesai),
      ],
      DateTime(2026, 1, 15, 19),
      sekarang,
    );
    expect(rencana.where((r) => r.judul == 'harian').length, 30);
    expect(rencana.first.saat, DateTime(2026, 1, 11, 7));
    expect(rencana.where((r) => r.judul.contains('tugas')).length, 2);
    expect(rencana.where((r) => r.judul.contains('selesai')), isEmpty);
    expect(rencana.where((r) => r.judul.contains('Cadangkan')).length, 1);
    expect(rencana.every((r) => r.saat.isAfter(sekarang)), isTrue);

    final p = Pengaturan(File('x'))..mulai = DateTime(2026, 1, 1);
    expect(perluCadangan(p, true, sekarang), isTrue);
    expect(perluCadangan(p, false, sekarang), isFalse);
    p.cadanganTerakhir = DateTime(2026, 1, 9);
    expect(perluCadangan(p, true, sekarang), isFalse);
  });

  test('laporan jurnal PDF dan Excel', () async {
    Jurnal j(String id, int hari, String kelas) => Jurnal(
        id: id,
        tanggal: DateTime(2026, 12, hari),
        kelas: kelas,
        materi: 'Aljabar “dasar” <x> & y — √');
    final semua = [j('b', 7, 'A'), j('a', 1, 'A'), j('c', 8, 'A'), j('d', 2, 'B')];
    final data = saringJurnal(
        semua, DateTime(2026, 12, 1), DateTime(2026, 12, 7), 'A');
    expect(data.map((e) => e.id), ['a', 'b']);
    final pdf = await buatPdf(data, 'Guru', 'A', '01/12 - 07/12');
    expect(String.fromCharCodes(pdf.take(4)), '%PDF');
    final xlsx = buatXlsx(data, 'Guru', 'A', '01/12 - 07/12');
    expect(String.fromCharCodes(xlsx.take(2)), 'PK');
    expect(amanXml('<a&b>\u0001'), '&lt;a&amp;b&gt;');
  });

  test('cadangan lama tidak menghapus data mengajar', () {
    final lama = IsiCadangan.dariTeks(IsiCadangan([], [], []).keTeks());
    expect(lama.jurnal, isNull);
    final baru = IsiCadangan.dariTeks(IsiCadangan([], [], [],
        jadwal: [SlotJadwal(id: '1', hari: 2, kelas: 'A')],
        jurnal: []).keTeks());
    expect(baru.jadwal!.single.hari, 2);
    expect(baru.jurnal, isEmpty);
  });

  test('sub-tugas dan lewati satu kali', () {
    final p = Pekerjaan(
        id: 'p',
        judul: 'P',
        sub: const [SubTugas('a', selesai: true), SubTugas('b')]);
    final balik = Pekerjaan.dariJson(p.keJson().cast());
    expect(balik.kemajuan, '1/2');
    expect(balik.denganStatus(Status.selesai).sub.length, 2);

    final k = Kegiatan(
        id: 1,
        judul: 'rapat',
        waktu: DateTime(2026, 1, 5, 8),
        ulang: Ulang.mingguan,
        lewati: {'2026-01-12'});
    expect(k.padaHari(DateTime(2026, 1, 12)), isNull);
    expect(k.berikutnya(DateTime(2026, 1, 6)), DateTime(2026, 1, 19, 8));
    expect(Kegiatan.dariJson(k.keJson().cast()).lewati, k.lewati);
  });

  test('cadangan otomatis menyimpan 7 hari terakhir', () async {
    final folder = await Directory.systemTemp.createTemp();
    addTearDown(() => folder.delete(recursive: true));
    final c = CadanganOtomatis(Directory('${folder.path}/oto'));
    await c.simpan(IsiCadangan([], [], []), DateTime(2026, 1, 1));
    expect(await c.daftar(), isEmpty);
    for (var d = 1; d <= 9; d++) {
      await c.simpan(
          IsiCadangan([buat('1', 'x')], [], []), DateTime(2026, 1, d));
    }
    final daftar = await c.daftar();
    expect(daftar.length, 7);
    expect(daftar.first.path, endsWith('2026-01-09.json'));
    expect(daftar.last.path, endsWith('2026-01-03.json'));
  });

  test('pencarian semua data', () {
    final hasil = cariSemua(
      'ALJABAR',
      [buat('1', 'Soal aljabar')],
      [Pekerjaan(id: 'p', judul: 'Koreksi', sub: const [SubTugas('aljabar')])],
      [Kegiatan(id: 1, judul: 'Rapat', waktu: DateTime(2026))],
      [Jurnal(id: 'j', tanggal: DateTime(2026), kelas: 'A', materi: 'Aljabar')],
    );
    expect(hasil.map((h) => h.jenis), ['Pekerjaan', 'Catatan', 'Jurnal']);
    expect(cariSemua('  ', [buat('1', 'x')], [], [], []), isEmpty);
  });

  test('cadangan ZIP membawa lampiran dan menolak nama berbahaya', () async {
    final akar = await Directory.systemTemp.createTemp();
    addTearDown(() => akar.delete(recursive: true));
    Lampiran.folder = Directory('${akar.path}/lampiran');
    final sumber = File('${akar.path}/asli.jpg')..writeAsBytesSync([1, 2, 3]);
    final l = await Lampiran.salin(sumber, 'asli.jpg', JenisLampiran.foto);
    final catatan = Catatan(
        id: '1',
        judul: 'j',
        isi: '',
        kategori: '',
        disematkan: false,
        diubah: DateTime(2026),
        lampiran: [l]);
    final zip = await buatZip(IsiCadangan([catatan], [], []));

    await l.lokasi.delete();
    final baca = bacaCadangan(zip);
    await baca.tulisLampiran();
    expect(await l.lokasi.readAsBytes(), [1, 2, 3]);
    expect(baca.isi.catatan.single.lampiran.single.nama, 'asli.jpg');

    // Cadangan JSON versi lama masih bisa dibaca.
    final lama = bacaCadangan(IsiCadangan([], [], []).keTeks().codeUnits);
    expect(lama.isi.catatan, isEmpty);
    expect(() => bacaCadangan([0x50, 0x4B, 1, 2]), throwsFormatException);
    for (final n in ['../x', 'a/b', '..', '']) {
      expect(
          () => Lampiran.dariJson({'berkas': n, 'nama': 'n', 'jenis': 'foto'}),
          throwsFormatException);
    }

    // Hanya lampiran tak terpakai dan sudah lama yang dihapus.
    final besok = DateTime.now().add(const Duration(days: 2));
    await bersihkanLampiran(Lampiran.folder, ['"${l.berkas}"'], besok);
    expect(l.lokasi.existsSync(), isTrue);
    await bersihkanLampiran(Lampiran.folder, [], DateTime.now());
    expect(l.lokasi.existsSync(), isTrue);
    await bersihkanLampiran(Lampiran.folder, [], besok);
    expect(l.lokasi.existsSync(), isFalse);
  });

  test('jurnal terlewat, salin materi, dan kelas lain', () {
    // 14 Desember 2026 hari Senin.
    final jadwal = [
      SlotJadwal(id: 'a', hari: 1, kelas: 'TKR 3', jamKe: '1-2'),
      SlotJadwal(id: 'b', hari: 1, kelas: 'TKR 4', jamKe: '3-4'),
    ];
    final jurnal = [
      Jurnal(
          id: '1',
          tanggal: DateTime(2026, 12, 7),
          kelas: 'TKR 3',
          jamKe: '1-2',
          materi: 'Aljabar'),
    ];
    final terlewat = jurnalTerlewat(jadwal, jurnal, DateTime(2026, 12, 15));
    expect([for (final (t, s) in terlewat) '${t.day} ${s.kelas}'],
        ['14 TKR 3', '14 TKR 4', '7 TKR 4']);
    expect(jurnalTerlewat(jadwal, [], DateTime(2026, 12, 15)), isEmpty);
    expect(
        slotLain(jadwal, jurnal, DateTime(2026, 12, 14), 'TKR 3', '1-2')
            .map((s) => s.kelas),
        ['TKR 4']);
    expect(materiTerakhir([...jurnal, ...jurnal]).length, 1);
  });

  test('rekap bulanan', () async {
    expect(['1-3', '1,2', '4', '', 'pagi'].map(jumlahJam), [3, 2, 1, 1, 1]);
    Jurnal j(String id, DateTime t) =>
        Jurnal(id: id, tanggal: t, kelas: 'A', jamKe: '1-2', materi: 'Aljabar');
    final selesai = Pekerjaan(id: 'p', judul: 'Koreksi')
        .denganStatus(Status.selesai);
    expect(selesai.selesaiPada, isNotNull);
    expect(Pekerjaan.dariJson(selesai.keJson().cast()).selesaiPada,
        selesai.selesaiPada);
    expect(selesai.denganStatus(Status.belum).selesaiPada, isNull);
    final r = susunRekap(
        [j('1', DateTime(2026, 12, 1)), j('2', DateTime(2026, 11, 30))],
        [
          Pekerjaan(
              id: 'q',
              judul: 'Soal',
              status: Status.selesai,
              selesaiPada: DateTime(2026, 12, 5)),
        ],
        DateTime(2026, 12));
    expect([r.pertemuan, r.jam, r.selesai.length], [1, 2, 1]);
    final pdf = await buatPdfRekap(r, 'Guru');
    expect(String.fromCharCodes(pdf.take(4)), '%PDF');
  });

  test('pengelompokan daftar', () {
    final sekarang = DateTime(2026, 12, 14, 10);
    String p(DateTime? t, [Status st = Status.belum]) => kelompokPekerjaan(
        Pekerjaan(id: 'p', judul: 'p', tenggat: t, status: st), sekarang);
    expect(p(DateTime(2026, 12, 13)), 'Terlambat');
    expect(p(DateTime(2026, 12, 21)), '7 hari ke depan');
    expect(p(DateTime(2026, 12, 22)), 'Nanti');
    expect(p(null), 'Tanpa tenggat');
    expect(p(null, Status.selesai), 'Selesai');
    String k(DateTime w) => kelompokKegiatan(
        Kegiatan(id: 1, judul: 'k', waktu: w), sekarang);
    expect(k(DateTime(2026, 12, 14, 9)), 'Sudah lewat');
    expect(k(DateTime(2026, 12, 14, 11)), 'Hari ini');
    expect(k(DateTime(2026, 12, 15, 7)), 'Besok');
    expect(k(DateTime(2027)), 'Nanti');
  });

  testWidgets('setiap halaman tampil dengan data tanpa galat', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final folder =
        (await tester.runAsync(() => Directory.systemTemp.createTemp()))!;
    addTearDown(() => folder.deleteSync(recursive: true));
    File f(String n) => File('${folder.path}/$n.json');

    final catatan = SimpananCatatan(f('c'));
    final pekerjaan = SimpananPekerjaan(f('p'));
    final kegiatan = SimpananKegiatan(f('k'));
    final pengaturan = Pengaturan(f('s'));
    final mengajar = SimpananMengajar(
      Simpanan(f('j'),
          dariJson: SlotJadwal.dariJson, keJson: (s) => s.keJson()),
      Simpanan(f('r'), dariJson: Jurnal.dariJson, keJson: (j) => j.keJson()),
    );
    final kini = DateTime.now();
    // Ditulis langsung: simpan() yang ditunggu di dalam runAsync akan macet.
    void tulis<T>(String nama, List<T> data, Map<String, Object?> Function(T) ke) =>
        f(nama).writeAsStringSync(jsonEncode([for (final d in data) ke(d)]));
    tulis<Catatan>('c', [
        Catatan(
            id: '1',
            judul: 'Catatan uji',
            isi: 'isi',
            kategori: 'Sekolah',
            disematkan: true,
            diubah: kini),
    ], (c) => c.keJson());
    tulis<Pekerjaan>('p', [
        Pekerjaan(
            id: 'p',
            judul: 'Tugas uji',
            tenggat: kini,
            sub: const [SubTugas('a')]),
    ], (p) => p.keJson());
    tulis<Kegiatan>('k', [Kegiatan(id: 1, judul: 'Rapat uji', waktu: kini)],
        (k) => k.keJson());
    tulis<SlotJadwal>('j', [
        SlotJadwal(
            id: 'a',
            hari: kini.weekday,
            kelas: 'X TKR 3',
            jamKe: '1-2',
            mulai: '07:00',
            selesai: '08:20'),
    ], (s) => s.keJson());
    tulis<Jurnal>('r', [
        Jurnal(
            id: 'j',
            tanggal: kini.subtract(const Duration(days: 8)),
            kelas: 'X TKR 3',
            jamKe: '1-2',
            materi: 'Aljabar'),
    ], (j) => j.keJson());
    final pengingat = Pengingat(
        kegiatan: kegiatan,
        pekerjaan: pekerjaan,
        catatan: catatan,
        pengaturan: pengaturan,
        mengajar: mengajar);

    Future<void> tampilkan(Widget halaman, String teks) async {
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('id'),
        supportedLocales: const [Locale('id')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(key: UniqueKey(), body: halaman),
      ));
      // Membaca berkas butuh waktu nyata, bukan waktu tiruan.
      for (var i = 0; i < 200 && find.text(teks).evaluate().isEmpty; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      final terlihat = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data)
          .join(' | ');
      expect(find.text(teks), findsWidgets,
          reason: '${halaman.runtimeType}: $terlihat');
      expect(tester.takeException(), isNull);
    }

    await tampilkan(
        HalamanBeranda(
          catatan: catatan,
          pekerjaan: pekerjaan,
          kegiatan: kegiatan,
          pengaturan: pengaturan,
          mengajar: mengajar,
          bukaMenu: (_) {},
          cadangkan: () {},
        ),
        'X TKR 3');
    await tampilkan(
        HalamanKegiatan(simpanan: kegiatan, pengingat: pengingat),
        'Rapat uji');
    await tampilkan(
        HalamanPekerjaan(simpanan: pekerjaan, pengingat: pengingat),
        'Tugas uji');
    await tampilkan(HalamanCatatan(simpanan: catatan), 'Catatan uji');
    await tampilkan(
        HalamanMengajar(
            simpanan: mengajar,
            pengaturan: pengaturan,
            pekerjaan: pekerjaan),
        'X TKR 3');
  });

  testWidgets('menu bawah berpindah halaman', (tester) async {
    await tester.pumpWidget(
        PaDayFlowApp(
      simpanan: SimpananCatatan(File('tidak-ada.json')),
      pekerjaan: SimpananPekerjaan(File('tidak-ada-2.json')),
      kegiatan: SimpananKegiatan(File('tidak-ada-3.json')),
      pengaturan: Pengaturan(File('tidak-ada-4.json')),
      mengajar: SimpananMengajar(
        Simpanan(File('tidak-ada-5.json'),
            dariJson: SlotJadwal.dariJson, keJson: (s) => s.keJson()),
        Simpanan(File('tidak-ada-6.json'),
            dariJson: Jurnal.dariJson, keJson: (j) => j.keJson()),
      ),
    ));
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('PaDayFlow'), findsOneWidget);
    await tester.tap(find.text('Kegiatan'));
    // Bukan pumpAndSettle: indikator memuat berputar terus saat tes.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Kegiatan'), findsNWidgets(2));

    // Dari menu lain, tombol kembali menuju Beranda.
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('PaDayFlow'), findsOneWidget);

    bool bisaKeluar() => (tester.widget(
            find.byWidgetPredicate((w) => w is PopScope)) as PopScope)
        .canPop;

    // Di Beranda, tekan pertama hanya memberi peringatan.
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Tekan sekali lagi untuk keluar'), findsOneWidget);
    expect(bisaKeluar(), isTrue);

    // Setelah 2 detik harus dua kali lagi.
    await tester.pump(const Duration(seconds: 2));
    expect(bisaKeluar(), isFalse);
  });
}
