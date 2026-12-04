import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'catatan.dart';
import 'halaman_catatan.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final folder = await getApplicationDocumentsDirectory();
  final simpanan = SimpananCatatan(File('${folder.path}/catatan.json'));
  runApp(PaDayFlowApp(simpanan: simpanan));
}

class PaDayFlowApp extends StatelessWidget {
  const PaDayFlowApp({super.key, required this.simpanan});

  final SimpananCatatan simpanan;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PaDayFlow',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1565C0)),
      home: HalamanUtama(simpanan: simpanan),
    );
  }
}

class HalamanUtama extends StatefulWidget {
  const HalamanUtama({super.key, required this.simpanan});

  final SimpananCatatan simpanan;

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama> {
  int _indeks = 0;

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
      appBar: AppBar(title: Text(menu.judul)),
      body: _indeks == 3
          ? HalamanCatatan(simpanan: widget.simpanan)
          : Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(menu.ikon, size: 64),
            const SizedBox(height: 12),
            const Text('Fitur ini sedang dikerjakan.'),
          ],
        ),
      ),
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
