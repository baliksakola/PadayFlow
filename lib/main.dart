import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path_provider/path_provider.dart';

import 'catatan.dart';
import 'halaman_beranda.dart';
import 'halaman_kalender.dart';
import 'halaman_catatan.dart';
import 'halaman_kegiatan.dart';
import 'halaman_mengajar.dart';
import 'halaman_pencarian.dart';
import 'halaman_pekerjaan.dart';
import 'kegiatan.dart';
import 'kunci.dart';
import 'lampiran.dart';
import 'mengajar.dart';
import 'menu_cadangan.dart';
import 'pekerjaan.dart';
import 'pengaturan.dart';
import 'pengingat.dart';
import 'simpanan.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Di Windows, folder Dokumen milik pengguna tidak dipakai menyimpan data.
  final folder = Platform.isWindows
      ? await getApplicationSupportDirectory()
      : await getApplicationDocumentsDirectory();
  await folder.create(recursive: true);
  final simpanan = SimpananCatatan(File('${folder.path}/catatan.json'));
  final pekerjaan = SimpananPekerjaan(File('${folder.path}/pekerjaan.json'));
  final kegiatan = SimpananKegiatan(File('${folder.path}/kegiatan.json'));
  final mengajar = SimpananMengajar(
    Simpanan(File('${folder.path}/jadwal.json'),
        dariJson: SlotJadwal.dariJson, keJson: (s) => s.keJson()),
    Simpanan(File('${folder.path}/jurnal.json'),
        dariJson: Jurnal.dariJson, keJson: (j) => j.keJson()),
  );
  Lampiran.folder = Directory('${folder.path}/lampiran');
  bersihkanDariDokumen(folder);
  final pengaturan = Pengaturan(File('${folder.path}/pengaturan.json'));
  await pengaturan.muat();
  runApp(PaDayFlowApp(
      simpanan: simpanan,
      pekerjaan: pekerjaan,
      kegiatan: kegiatan,
      pengaturan: pengaturan,
      mengajar: mengajar));
}

class PaDayFlowApp extends StatelessWidget {
  const PaDayFlowApp({super.key, required this.simpanan,
      required this.pekerjaan,
      required this.kegiatan,
      required this.pengaturan,
      required this.mengajar});

  final SimpananCatatan simpanan;
  final SimpananPekerjaan pekerjaan;
  final SimpananKegiatan kegiatan;
  final Pengaturan pengaturan;
  final SimpananMengajar mengajar;

  static ThemeData _tema(Brightness terang) => ThemeData(
        colorSchemeSeed: const Color(0xFFEF6C00),
        brightness: terang,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFEF6C00),
          foregroundColor: Colors.white,
        ),
        inputDecorationTheme: const InputDecorationTheme(filled: true),
      );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PaDayFlow',
      debugShowCheckedModeBanner: false,
      theme: _tema(Brightness.light),
      darkTheme: _tema(Brightness.dark),
      builder: (context, anak) =>
          KunciAplikasi(pengaturan: pengaturan, child: anak!),
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: HalamanUtama(
          simpanan: simpanan,
          pekerjaan: pekerjaan,
          kegiatan: kegiatan,
          pengaturan: pengaturan,
          mengajar: mengajar),
    );
  }
}

class HalamanUtama extends StatefulWidget {
  const HalamanUtama({super.key, required this.simpanan,
      required this.pekerjaan,
      required this.kegiatan,
      required this.pengaturan,
      required this.mengajar});

  final SimpananCatatan simpanan;
  final SimpananPekerjaan pekerjaan;
  final SimpananKegiatan kegiatan;
  final Pengaturan pengaturan;
  final SimpananMengajar mengajar;

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama>
    with WidgetsBindingObserver {
  int _indeks = 0;
  late final _pengingat = Pengingat(
    kegiatan: widget.kegiatan,
    pekerjaan: widget.pekerjaan,
    catatan: widget.simpanan,
    pengaturan: widget.pengaturan,
    mengajar: widget.mengajar,
  );
  int _pemulihan = 0;
  bool _siapKeluar = false;
  Timer? _batasKeluar;

  /// Kembali dari menu lain menuju Beranda; di Beranda tekan dua kali.
  void _kembali() {
    if (_indeks != 0) {
      setState(() => _indeks = 0);
      return;
    }
    setState(() => _siapKeluar = true);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text('Tekan sekali lagi untuk keluar'),
        duration: Duration(seconds: 2),
      ));
    _batasKeluar?.cancel();
    _batasKeluar = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _siapKeluar = false);
    });
  }

  static const _menu = [
    (judul: 'Beranda', ikon: Icons.home_outlined),
    (judul: 'Kegiatan', ikon: Icons.event_outlined),
    (judul: 'Pekerjaan', ikon: Icons.task_alt_outlined),
    (judul: 'Catatan', ikon: Icons.sticky_note_2_outlined),
    (judul: 'Mengajar', ikon: Icons.school_outlined),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pengingat.sinkron();
    _cadangan.cadangkanOtomatis();
  }

  late final _cadangan = MenuCadangan(
    catatan: widget.simpanan,
    pekerjaan: widget.pekerjaan,
    kegiatan: widget.kegiatan,
    pengingat: _pengingat,
    pengaturan: widget.pengaturan,
    mengajar: widget.mengajar,
    selesaiPulih: () {
      if (mounted) setState(() => _pemulihan++);
    },
  );

  @override
  void dispose() {
    _batasKeluar?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Jadwal pengingat berulang diisi ulang tiap aplikasi dibuka kembali.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _pengingat.sinkron();
    if (state == AppLifecycleState.resumed ||
        state == AppLifecycleState.paused) {
      _cadangan.cadangkanOtomatis();
    }
  }

  @override
  Widget build(BuildContext context) {
    final menu = _menu[_indeks];
    return PopScope(
      canPop: _siapKeluar && _indeks == 0,
      onPopInvokedWithResult: (sudahKeluar, _) {
        if (!sudahKeluar) _kembali();
      },
      child: Scaffold(
      appBar: AppBar(
        title: Text(_indeks == 0 ? 'PaDayFlow' : menu.judul),
        actions: [
          // Hanya di Beranda, agar halaman daftar tidak menimpa hasil pulihan.
          if (_indeks == 0) ...[
            IconButton(
              tooltip: 'Kalender',
              icon: const Icon(Icons.calendar_month),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HalamanKalender(
                    kegiatan: widget.kegiatan,
                    pekerjaan: widget.pekerjaan,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Cari',
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HalamanPencarian(
                    catatan: widget.simpanan,
                    pekerjaan: widget.pekerjaan,
                    kegiatan: widget.kegiatan,
                    mengajar: widget.mengajar,
                  ),
                ),
              ),
            ),
            _cadangan,
          ],
        ],
      ),
      body: switch (_indeks) {
        1 => HalamanKegiatan(
            simpanan: widget.kegiatan, pengingat: _pengingat),
        2 => HalamanPekerjaan(
            simpanan: widget.pekerjaan, pengingat: _pengingat),
        3 => HalamanCatatan(simpanan: widget.simpanan),
        4 => HalamanMengajar(
            simpanan: widget.mengajar,
            pengaturan: widget.pengaturan,
            pekerjaan: widget.pekerjaan),
        _ => HalamanBeranda(
            key: ValueKey(_pemulihan),
            catatan: widget.simpanan,
            pekerjaan: widget.pekerjaan,
            kegiatan: widget.kegiatan,
            pengaturan: widget.pengaturan,
            mengajar: widget.mengajar,
            bukaMenu: (i) => setState(() => _indeks = i),
            cadangkan: () => _cadangan.cadangkan(ScaffoldMessenger.of(context)),
          ),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indeks,
        onDestinationSelected: (i) => setState(() => _indeks = i),
        destinations: [
          for (final m in _menu)
            NavigationDestination(icon: Icon(m.ikon), label: m.judul),
        ],
      ),
    ));
  }
}
