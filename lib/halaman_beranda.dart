import 'package:flutter/material.dart';

import 'catatan.dart';
import 'halaman_mengajar.dart';
import 'kegiatan.dart';
import 'mengajar.dart';
import 'pekerjaan.dart';
import 'pengaturan.dart';

/// Kegiatan pada tanggal [hari] beserta jamnya, termasuk yang berulang.
List<(Kegiatan, DateTime)> kegiatanPada(List<Kegiatan> semua, DateTime hari) {
  final hasil = <(Kegiatan, DateTime)>[];
  for (final k in semua) {
    final w = k.padaHari(hari);
    if (w != null) hasil.add((k, w));
  }
  return hasil..sort((a, b) => a.$2.compareTo(b.$2));
}

/// Belum selesai dan bertenggat paling lambat 7 hari lagi, termasuk terlambat.
List<Pekerjaan> pekerjaanMendesak(List<Pekerjaan> semua, DateTime sekarang) {
  final batas = DateTime(sekarang.year, sekarang.month, sekarang.day + 7);
  return urutkanPekerjaan(semua.where((p) =>
      p.status != Status.selesai &&
      p.tenggat != null &&
      !p.tenggat!.isAfter(batas)));
}

typedef _Data = (
  List<Kegiatan>,
  List<Pekerjaan>,
  List<Catatan>,
  List<SlotJadwal>,
  List<Jurnal>
);

class HalamanBeranda extends StatefulWidget {
  const HalamanBeranda({
    super.key,
    required this.catatan,
    required this.pekerjaan,
    required this.kegiatan,
    required this.pengaturan,
    required this.mengajar,
    required this.bukaMenu,
    required this.cadangkan,
  });

  final Pengaturan pengaturan;
  final SimpananMengajar mengajar;
  final VoidCallback cadangkan;

  final SimpananCatatan catatan;
  final SimpananPekerjaan pekerjaan;
  final SimpananKegiatan kegiatan;
  final ValueChanged<int> bukaMenu;

  @override
  State<HalamanBeranda> createState() => _HalamanBerandaState();
}

class _HalamanBerandaState extends State<HalamanBeranda> {
  late Future<_Data> _data = _muat();

  Future<_Data> _muat() async => (
        await widget.kegiatan.muat(),
        await widget.pekerjaan.muat(),
        await widget.catatan.muat(),
        await widget.mengajar.jadwal.muat(),
        await widget.mengajar.jurnal.muat(),
      );

  Future<void> _tulisJurnal(SlotJadwal slot) async {
    final layar = ScaffoldMessenger.of(context);
    final hasil = await Navigator.push<(Jurnal?,)>(
      context,
      MaterialPageRoute(builder: (_) => HalamanUbahJurnal(slot: slot)),
    );
    final baru = hasil?.$1;
    if (baru == null) return;
    try {
      final semua = await widget.mengajar.jurnal.muat();
      await widget.mengajar.jurnal.simpan([...semua, baru]);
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

  Widget _mengajarHariIni(
      List<SlotJadwal> jadwal, List<Jurnal> jurnal, DateTime sekarang) {
    final hari = urutkanJadwal(
        jadwal.where((s) => s.hari == sekarang.weekday));
    bool terisi(SlotJadwal s) => jurnal.any((j) =>
        j.kelas == s.kelas &&
        j.jamKe == s.jamKe &&
        DateUtils.isSameDay(j.tanggal, sekarang));
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: const Icon(Icons.school_outlined),
            title: const Text('Mengajar hari ini',
                style: TextStyle(fontWeight: FontWeight.bold)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => widget.bukaMenu(4),
          ),
          if (hari.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text('Tidak ada jadwal mengajar.'),
            ),
          for (final s in hari)
            ListTile(
              title: Text(s.kelas),
              subtitle: Text(s.waktu),
              trailing: terisi(s)
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : const Text('Isi jurnal'),
              onTap: terisi(s)
                  ? () => widget.bukaMenu(4)
                  : () => _tulisJurnal(s),
            ),
        ],
      ),
    );
  }

  Widget _bagian(String judul, IconData ikon, int menu, String kosong,
      List<(String, String)> isi) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => widget.bukaMenu(menu),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: Icon(ikon),
              title: Text('$judul (${isi.length})',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              trailing: const Icon(Icons.chevron_right),
            ),
            if (isi.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Text(kosong),
              ),
            for (final (utama, rincian) in isi.take(5))
              ListTile(
                dense: true,
                title: Text(utama),
                subtitle: rincian.isEmpty
                    ? null
                    : Text(rincian,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            if (isi.length > 5)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Text('dan ${isi.length - 5} lainnya'),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = MaterialLocalizations.of(context);
    return FutureBuilder(
      future: _data,
      builder: (context, hasil) {
        if (hasil.hasError) {
          return const Center(child: Text('Data tidak bisa dibaca.'));
        }
        if (!hasil.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final (kegiatan, pekerjaan, catatan, jadwal, jurnal) = hasil.data!;
        final sekarang = DateTime.now();
        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Text(l.formatFullDate(sekarang),
                  style: Theme.of(context).textTheme.titleLarge),
            ),
            if (perluCadangan(
                widget.pengaturan,
                kegiatan.isNotEmpty ||
                    pekerjaan.isNotEmpty ||
                    catatan.isNotEmpty ||
                    jurnal.isNotEmpty,
                sekarang))
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: ListTile(
                  leading: const Icon(Icons.backup_outlined),
                  title: const Text('Sudah waktunya mencadangkan data'),
                  subtitle: const Text('Ketuk untuk menyimpan cadangan.'),
                  onTap: widget.cadangkan,
                ),
              ),
            _mengajarHariIni(jadwal, jurnal, sekarang),
            _bagian(
              'Kegiatan hari ini',
              Icons.event_outlined,
              1,
              'Tidak ada kegiatan hari ini.',
              [
                for (final (k, w) in kegiatanPada(kegiatan, sekarang))
                  (
                    k.judul,
                    [
                      l.formatTimeOfDay(TimeOfDay.fromDateTime(w),
                          alwaysUse24HourFormat: true),
                      k.tempat,
                    ].where((t) => t.isNotEmpty).join(' • '),
                  ),
              ],
            ),
            _bagian(
              'Tenggat 7 hari ke depan',
              Icons.task_alt_outlined,
              2,
              'Tidak ada pekerjaan mendesak.',
              [
                for (final p in pekerjaanMendesak(pekerjaan, sekarang))
                  (
                    p.judul,
                    [
                      l.formatMediumDate(p.tenggat!),
                      if (p.terlambat(sekarang)) 'Terlambat',
                    ].join(' • '),
                  ),
              ],
            ),
            _bagian(
              'Catatan tersemat',
              Icons.push_pin_outlined,
              3,
              'Belum ada catatan tersemat.',
              [
                for (final c in saringCatatan(catatan, '', null))
                  if (c.disematkan) (c.judul, c.isi),
              ],
            ),
          ],
        );
      },
    );
  }
}
