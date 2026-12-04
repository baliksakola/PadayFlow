import 'package:flutter/material.dart';

import 'catatan.dart';
import 'kegiatan.dart';
import 'pekerjaan.dart';

List<Kegiatan> kegiatanHariIni(List<Kegiatan> semua, DateTime sekarang) =>
    semua
        .where((k) => DateUtils.isSameDay(k.waktu, sekarang))
        .toList()
      ..sort((a, b) => a.waktu.compareTo(b.waktu));

/// Belum selesai dan bertenggat paling lambat 7 hari lagi, termasuk terlambat.
List<Pekerjaan> pekerjaanMendesak(List<Pekerjaan> semua, DateTime sekarang) {
  final batas = DateTime(sekarang.year, sekarang.month, sekarang.day + 7);
  return urutkanPekerjaan(semua.where((p) =>
      p.status != Status.selesai &&
      p.tenggat != null &&
      !p.tenggat!.isAfter(batas)));
}

class HalamanBeranda extends StatefulWidget {
  const HalamanBeranda({
    super.key,
    required this.catatan,
    required this.pekerjaan,
    required this.kegiatan,
    required this.bukaMenu,
  });

  final SimpananCatatan catatan;
  final SimpananPekerjaan pekerjaan;
  final SimpananKegiatan kegiatan;
  final ValueChanged<int> bukaMenu;

  @override
  State<HalamanBeranda> createState() => _HalamanBerandaState();
}

class _HalamanBerandaState extends State<HalamanBeranda> {
  late final Future<(List<Kegiatan>, List<Pekerjaan>, List<Catatan>)> _data =
      _muat();

  Future<(List<Kegiatan>, List<Pekerjaan>, List<Catatan>)> _muat() async => (
        await widget.kegiatan.muat(),
        await widget.pekerjaan.muat(),
        await widget.catatan.muat(),
      );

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
        final (kegiatan, pekerjaan, catatan) = hasil.data!;
        final sekarang = DateTime.now();
        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Text(l.formatFullDate(sekarang),
                  style: Theme.of(context).textTheme.titleLarge),
            ),
            _bagian(
              'Kegiatan hari ini',
              Icons.event_outlined,
              1,
              'Tidak ada kegiatan hari ini.',
              [
                for (final k in kegiatanHariIni(kegiatan, sekarang))
                  (
                    k.judul,
                    [
                      l.formatTimeOfDay(TimeOfDay.fromDateTime(k.waktu),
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
