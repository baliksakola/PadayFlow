import 'package:flutter/material.dart';

import 'halaman_mengajar.dart';
import 'mengajar.dart';

/// Jadwal 14 hari terakhir yang jurnalnya belum ditulis.
class HalamanTerlewat extends StatefulWidget {
  const HalamanTerlewat({super.key, required this.simpanan});

  final SimpananMengajar simpanan;

  @override
  State<HalamanTerlewat> createState() => _HalamanTerlewatState();
}

class _HalamanTerlewatState extends State<HalamanTerlewat> {
  late Future<(List<SlotJadwal>, List<Jurnal>)> _data = _muat();

  Future<(List<SlotJadwal>, List<Jurnal>)> _muat() async => (
        await widget.simpanan.jadwal.muat(),
        await widget.simpanan.jurnal.muat(),
      );

  Future<void> _isi(DateTime tanggal, SlotJadwal slot,
      List<SlotJadwal> jadwal, List<Jurnal> jurnal) async {
    final layar = ScaffoldMessenger.of(context);
    final hasil = await Navigator.push<HasilJurnal>(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanUbahJurnal(
          slot: slot,
          tanggal: tanggal,
          jadwal: jadwal,
          semuaJurnal: jurnal,
        ),
      ),
    );
    final baru = hasil?.$1;
    if (baru == null) return;
    try {
      await widget.simpanan.tambahJurnal([baru, ...hasil!.$2]);
      layar.showSnackBar(const SnackBar(content: Text('Jurnal tersimpan.')));
    } catch (_) {
      layar.showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan jurnal.')));
    }
    if (mounted) {
      setState(() {
        _data = _muat();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = MaterialLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Jurnal belum diisi')),
      body: FutureBuilder(
        future: _data,
        builder: (context, hasil) {
          if (hasil.hasError) {
            return const Center(child: Text('Data tidak bisa dibaca.'));
          }
          if (!hasil.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final (jadwal, jurnal) = hasil.data!;
          final daftar = jurnalTerlewat(jadwal, jurnal, DateTime.now());
          if (daftar.isEmpty) {
            return const Center(
                child: Text('Tidak ada jurnal yang terlewat.'));
          }
          return ListView(
            children: [
              for (final (t, s) in daftar)
                ListTile(
                  leading: const Icon(Icons.edit_note),
                  title: Text(s.kelas),
                  subtitle: Text([l.formatFullDate(t), s.waktu]
                      .where((x) => x.isNotEmpty)
                      .join(' • ')),
                  onTap: () => _isi(t, s, jadwal, jurnal),
                ),
            ],
          );
        },
      ),
    );
  }
}
