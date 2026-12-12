import 'package:flutter/material.dart';

import 'catatan.dart';
import 'halaman_mengajar.dart';
import 'halaman_terlewat.dart';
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

/// Satu baris pada linimasa.
class _Acara {
  _Acara(this.jam, this.warna, this.judul, this.rincian, this.ketuk,
      [this.aksi]);

  /// "HH:mm", atau kosong bila tanpa jam.
  final String jam;
  final Color warna;
  final String judul;
  final String rincian;
  final VoidCallback ketuk;
  final Widget? aksi;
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
  DateTime _dipilih = DateUtils.dateOnly(DateTime.now());

  Future<_Data> _muat() async => (
        await widget.kegiatan.muat(),
        await widget.pekerjaan.muat(),
        await widget.catatan.muat(),
        await widget.mengajar.jadwal.muat(),
        await widget.mengajar.jurnal.muat(),
      );

  void _segarkan() {
    if (mounted) {
      setState(() {
        _data = _muat();
      });
    }
  }

  Future<void> _tulisJurnal(SlotJadwal slot, DateTime tanggal,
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
      await widget.mengajar.tambahJurnal([baru, ...hasil!.$2]);
      layar.showSnackBar(const SnackBar(content: Text('Jurnal tersimpan.')));
    } catch (_) {
      layar.showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan jurnal.')));
    }
    _segarkan();
  }

  Widget _tanggalGeser(DateTime hariIni) {
    final skema = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (var i = -3; i <= 3; i++)
          () {
            final t =
                DateTime(hariIni.year, hariIni.month, hariIni.day + i);
            final aktif = DateUtils.isSameDay(t, _dipilih);
            final warna = aktif ? Colors.white : skema.onSurface;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Material(
                  color: aktif
                      ? const Color(0xFFEF6C00)
                      : skema.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _dipilih = t),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: [
                          Text(namaHari[t.weekday - 1].substring(0, 3),
                              style: TextStyle(fontSize: 11, color: warna)),
                          Text('${t.day}',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: warna)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }(),
      ],
    );
  }

  Widget _baris(_Acara a) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 48,
            child: Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Text(a.jam.isEmpty ? '—' : a.jam,
                  style: Theme.of(context).textTheme.labelMedium),
            ),
          ),
          Container(
            width: 4,
            margin: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
                color: a.warna, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Card(
              child: ListTile(
                title: Text(a.judul),
                subtitle: a.rincian.isEmpty ? null : Text(a.rincian),
                trailing: a.aksi,
                onTap: a.ketuk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<_Acara> _acara(_Data data, DateTime hari, DateTime hariIni) {
    final (kegiatan, pekerjaan, _, jadwal, jurnal) = data;
    final l = MaterialLocalizations.of(context);
    final hasil = <_Acara>[];
    for (final s in urutkanJadwal(jadwal.where((s) => s.hari == hari.weekday))) {
      final terisi = sudahTerisi(jurnal, s, hari);
      // Jurnal hanya bisa diisi untuk hari ini dan yang sudah lewat.
      final bisaIsi = !terisi && !hari.isAfter(hariIni);
      void isi() => _tulisJurnal(s, hari, jadwal, jurnal);
      hasil.add(_Acara(
        s.mulai,
        const Color(0xFFEF6C00),
        s.kelas,
        [
          'Mengajar',
          if (s.jamKe.isNotEmpty) 'jam ${s.jamKe}',
          if (s.selesai.isNotEmpty) 's.d. ${s.selesai}',
        ].join(' • '),
        bisaIsi ? isi : () => widget.bukaMenu(4),
        terisi
            ? const Icon(Icons.check_circle, color: Colors.green)
            : bisaIsi
                ? FilledButton(onPressed: isi, child: const Text('Isi'))
                : null,
      ));
    }
    for (final (k, w) in kegiatanPada(kegiatan, hari)) {
      hasil.add(_Acara(
        l.formatTimeOfDay(TimeOfDay.fromDateTime(w),
            alwaysUse24HourFormat: true),
        const Color(0xFF00897B),
        k.judul,
        ['Kegiatan', k.tempat].where((t) => t.isNotEmpty).join(' • '),
        () => widget.bukaMenu(1),
      ));
    }
    for (final p in urutkanPekerjaan(pekerjaan)) {
      if (p.status == Status.selesai ||
          !DateUtils.isSameDay(p.tenggat, hari)) {
        continue;
      }
      hasil.add(_Acara(
        '',
        const Color(0xFF5E35B1),
        p.judul,
        'Tenggat pekerjaan',
        () => widget.bukaMenu(2),
      ));
    }
    // Berurutan menurut jam; yang tanpa jam di bawah.
    hasil.sort((a, b) => (a.jam.isEmpty ? '99' : a.jam)
        .compareTo(b.jam.isEmpty ? '99' : b.jam));
    return hasil;
  }

  Widget _judul(String teks) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
        child: Text(teks, style: Theme.of(context).textTheme.titleMedium),
      );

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
        final hariIni = DateUtils.dateOnly(sekarang);
        final diHariIni = DateUtils.isSameDay(_dipilih, hariIni);
        final acara = _acara(hasil.data!, _dipilih, hariIni);
        final terlewat = jurnalTerlewat(jadwal, jurnal, sekarang);
        // Yang jatuh tempo hari ini sudah tampil di linimasa.
        final mendesak = [
          for (final p in pekerjaanMendesak(pekerjaan, sekarang))
            if (!DateUtils.isSameDay(p.tenggat, hariIni)) p,
        ];
        final tersemat = [
          for (final c in saringCatatan(catatan, '', null))
            if (c.disematkan) c,
        ];
        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Text(
                  diHariIni
                      ? 'Hari ini • ${l.formatMediumDate(hariIni)}'
                      : l.formatFullDate(_dipilih),
                  style: Theme.of(context).textTheme.titleLarge),
            ),
            _tanggalGeser(hariIni),
            const SizedBox(height: 8),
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
            if (terlewat.isNotEmpty)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.pending_actions,
                      color: Color(0xFFEF6C00)),
                  title: Text('${terlewat.length} jurnal belum diisi'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            HalamanTerlewat(simpanan: widget.mengajar),
                      ),
                    );
                    _segarkan();
                  },
                ),
              ),
            if (acara.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('Tidak ada agenda.')),
              ),
            for (final a in acara) _baris(a),
            if (diHariIni && mendesak.isNotEmpty) ...[
              _judul('Tenggat lainnya'),
              for (final p in mendesak)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.task_alt_outlined),
                    title: Text(p.judul),
                    subtitle: Text([
                      l.formatMediumDate(p.tenggat!),
                      if (p.terlambat(sekarang)) 'Terlambat',
                    ].join(' • ')),
                    onTap: () => widget.bukaMenu(2),
                  ),
                ),
            ],
            if (diHariIni && tersemat.isNotEmpty) ...[
              _judul('Catatan tersemat'),
              for (final c in tersemat.take(5))
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.push_pin_outlined),
                    title: Text(c.judul),
                    subtitle: c.isi.isEmpty
                        ? null
                        : Text(c.isi,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                    onTap: () => widget.bukaMenu(3),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}
