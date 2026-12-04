import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path_provider/path_provider.dart';

import 'catatan.dart';
import 'halaman_beranda.dart';
import 'halaman_catatan.dart';
import 'halaman_kegiatan.dart';
import 'halaman_pekerjaan.dart';
import 'kegiatan.dart';
import 'menu_cadangan.dart';
import 'pekerjaan.dart';
import 'pengingat.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final folder = await getApplicationDocumentsDirectory();
  final simpanan = SimpananCatatan(File('${folder.path}/catatan.json'));
  final pekerjaan = SimpananPekerjaan(File('${folder.path}/pekerjaan.json'));
  final kegiatan = SimpananKegiatan(File('${folder.path}/kegiatan.json'));
  runApp(PaDayFlowApp(
      simpanan: simpanan, pekerjaan: pekerjaan, kegiatan: kegiatan));
}

class PaDayFlowApp extends StatelessWidget {
  const PaDayFlowApp({super.key, required this.simpanan,
      required this.pekerjaan,
      required this.kegiatan});

  final SimpananCatatan simpanan;
  final SimpananPekerjaan pekerjaan;
  final SimpananKegiatan kegiatan;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PaDayFlow',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1565C0)),
      darkTheme: ThemeData(
          colorSchemeSeed: const Color(0xFF1565C0),
          brightness: Brightness.dark),
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: HalamanUtama(
          simpanan: simpanan, pekerjaan: pekerjaan, kegiatan: kegiatan),
    );
  }
}

class HalamanUtama extends StatefulWidget {
  const HalamanUtama({super.key, required this.simpanan,
      required this.pekerjaan,
      required this.kegiatan});

  final SimpananCatatan simpanan;
  final SimpananPekerjaan pekerjaan;
  final SimpananKegiatan kegiatan;

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama> {
  int _indeks = 0;
  final _pengingat = Pengingat();
  int _pemulihan = 0;

  static const _menu = [
    (judul: 'Beranda', ikon: Icons.home_outlined),
    (judul: 'Kegiatan', ikon: Icons.event_outlined),
    (judul: 'Pekerjaan', ikon: Icons.task_alt_outlined),
    (judul: 'Catatan', ikon: Icons.sticky_note_2_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final menu = _menu[_indeks];
    return Scaffold(
      appBar: AppBar(
        title: Text(_indeks == 0 ? 'PaDayFlow' : menu.judul),
        actions: [
          // Hanya di Beranda, agar halaman daftar tidak menimpa hasil pulihan.
          if (_indeks == 0)
            MenuCadangan(
              catatan: widget.simpanan,
              pekerjaan: widget.pekerjaan,
              kegiatan: widget.kegiatan,
              pengingat: _pengingat,
              selesaiPulih: () {
                if (mounted) setState(() => _pemulihan++);
              },
            ),
        ],
      ),
      body: switch (_indeks) {
        1 => HalamanKegiatan(
            simpanan: widget.kegiatan, pengingat: _pengingat),
        2 => HalamanPekerjaan(simpanan: widget.pekerjaan),
        3 => HalamanCatatan(simpanan: widget.simpanan),
        _ => HalamanBeranda(
            key: ValueKey(_pemulihan),
            catatan: widget.simpanan,
            pekerjaan: widget.pekerjaan,
            kegiatan: widget.kegiatan,
            bukaMenu: (i) => setState(() => _indeks = i),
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
    );
  }
}
