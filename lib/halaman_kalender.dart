import 'package:flutter/material.dart';

import 'halaman_beranda.dart';
import 'kegiatan.dart';
import 'pekerjaan.dart';

class HalamanKalender extends StatefulWidget {
  const HalamanKalender(
      {super.key, required this.kegiatan, required this.pekerjaan});

  final SimpananKegiatan kegiatan;
  final SimpananPekerjaan pekerjaan;

  @override
  State<HalamanKalender> createState() => _HalamanKalenderState();
}

class _HalamanKalenderState extends State<HalamanKalender> {
  late final Future<(List<Kegiatan>, List<Pekerjaan>)> _data = _muat();
  DateTime _pilih = DateUtils.dateOnly(DateTime.now());

  Future<(List<Kegiatan>, List<Pekerjaan>)> _muat() async =>
      (await widget.kegiatan.muat(), await widget.pekerjaan.muat());

  void _geser(int bulan) => setState(
      () => _pilih = DateTime(_pilih.year, _pilih.month + bulan, 1));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kalender')),
      body: FutureBuilder(
        future: _data,
        builder: (context, hasil) {
          if (hasil.hasError) {
            return const Center(child: Text('Data tidak bisa dibaca.'));
          }
          if (!hasil.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final (kegiatan, pekerjaan) = hasil.data!;
          return _isi(context, kegiatan, pekerjaan);
        },
      ),
    );
  }

  Widget _isi(BuildContext context, List<Kegiatan> kegiatan,
      List<Pekerjaan> pekerjaan) {
    final l = MaterialLocalizations.of(context);
    final warna = Theme.of(context).colorScheme;
    // Minggu berawal hari Senin.
    final kosong = DateTime(_pilih.year, _pilih.month, 1).weekday - 1;
    final jumlah = DateUtils.getDaysInMonth(_pilih.year, _pilih.month);
    List<Pekerjaan> tenggat(DateTime h) => [
          for (final p in pekerjaan)
            if (DateUtils.isSameDay(p.tenggat, h)) p,
        ];

    return ListView(
      padding: const EdgeInsets.all(8),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Bulan sebelumnya',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _geser(-1),
            ),
            Expanded(
              child: Text(
                l.formatMonthYear(_pilih),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'Bulan berikutnya',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _geser(1),
            ),
          ],
        ),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final h in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'])
              Center(child: Text(h)),
            for (var i = 0; i < kosong; i++) const SizedBox(),
            for (var d = 1; d <= jumlah; d++)
              Builder(builder: (_) {
                final hari = DateTime(_pilih.year, _pilih.month, d);
                final dipilih = d == _pilih.day;
                final adaKegiatan = kegiatanPada(kegiatan, hari).isNotEmpty;
                final adaTenggat = tenggat(hari).isNotEmpty;
                return InkWell(
                  onTap: () => setState(() => _pilih = hari),
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: dipilih ? warna.primaryContainer : null,
                      borderRadius: BorderRadius.circular(8),
                      border: DateUtils.isSameDay(hari, DateTime.now())
                          ? Border.all(color: warna.primary)
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('$d'),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (adaKegiatan)
                              Icon(Icons.circle, size: 7, color: warna.primary),
                            if (adaTenggat)
                              Icon(Icons.circle, size: 7, color: warna.error),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
        const Divider(),
        Text(l.formatFullDate(_pilih),
            style: Theme.of(context).textTheme.titleMedium),
        for (final (k, w) in kegiatanPada(kegiatan, _pilih))
          ListTile(
            leading: Icon(Icons.event_outlined, color: warna.primary),
            title: Text(k.judul),
            subtitle: Text([
              l.formatTimeOfDay(TimeOfDay.fromDateTime(w),
                  alwaysUse24HourFormat: true),
              k.tempat,
            ].where((t) => t.isNotEmpty).join(' • ')),
          ),
        for (final p in tenggat(_pilih))
          ListTile(
            leading: Icon(Icons.task_alt_outlined, color: warna.error),
            title: Text(p.judul),
            subtitle: Text('Tenggat • ${p.status.label}'),
          ),
        if (kegiatanPada(kegiatan, _pilih).isEmpty && tenggat(_pilih).isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Tidak ada agenda.'),
          ),
      ],
    );
  }
}
