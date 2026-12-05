import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'cadangan.dart';
import 'cadangan_otomatis.dart';
import 'cadangan_zip.dart';
import 'catatan.dart';
import 'kegiatan.dart';
import 'kunci.dart';
import 'mengajar.dart';
import 'pekerjaan.dart';
import 'pengaturan.dart';
import 'pengingat.dart';

class MenuCadangan extends StatelessWidget {
  const MenuCadangan({
    super.key,
    required this.catatan,
    required this.pekerjaan,
    required this.kegiatan,
    required this.pengingat,
    required this.pengaturan,
    required this.mengajar,
    required this.selesaiPulih,
  });

  final Pengaturan pengaturan;
  final SimpananMengajar mengajar;

  final SimpananCatatan catatan;
  final SimpananPekerjaan pekerjaan;
  final SimpananKegiatan kegiatan;
  final Pengingat pengingat;
  final VoidCallback selesaiPulih;

  Future<IsiCadangan> _kumpulkan() async => IsiCadangan(
        await catatan.muat(),
        await pekerjaan.muat(),
        await kegiatan.muat(),
        jadwal: await mengajar.jadwal.muat(),
        jurnal: await mengajar.jurnal.muat(),
      );

  CadanganOtomatis get _otomatis => CadanganOtomatis(
      Directory('${pengaturan.berkas.parent.path}/cadangan_otomatis'));

  /// Dipanggil saat aplikasi dibuka atau ditinggalkan; kegagalan diabaikan.
  Future<void> cadangkanOtomatis() async {
    try {
      await _otomatis.simpan(await _kumpulkan(), DateTime.now());
    } catch (_) {}
  }

  Future<void> cadangkan(ScaffoldMessengerState layar) async {
    try {
      final isi = await _kumpulkan();
      final tanggal = DateTime.now().toIso8601String().substring(0, 10);
      final tujuan = await FilePicker.saveFile(
        fileName: 'PaDayFlow-cadangan-$tanggal.zip',
        bytes: await buatZip(isi),
        mimeType: 'application/zip',
      );
      if (tujuan == null) return; // dibatalkan
      await pengaturan.catatCadangan(DateTime.now());
      selesaiPulih();
      await pengingat.sinkron();
      layar.showSnackBar(
          const SnackBar(content: Text('Cadangan tersimpan.')));
    } catch (_) {
      layar.showSnackBar(
          const SnackBar(content: Text('Gagal membuat cadangan.')));
    }
  }

  Future<void> _pulihkan(BuildContext context) async {
    final layar = ScaffoldMessenger.of(context);
    void pesan(String teks) =>
        layar.showSnackBar(SnackBar(content: Text(teks)));

    final CadanganTerbaca baca;
    try {
      final berkas = await FilePicker.pickFile();
      if (berkas == null) return;
      baca = bacaCadangan(await berkas.readAsBytes());
    } catch (_) {
      pesan('Berkas bukan cadangan PaDayFlow yang utuh.');
      return;
    }
    if (!context.mounted) return;
    await _terapkan(context, baca.isi, baca.tulisLampiran);
  }

  Future<void> _pilihOtomatis(BuildContext context) async {
    final layar = ScaffoldMessenger.of(context);
    final daftar = await _otomatis.daftar();
    if (!context.mounted) return;
    if (daftar.isEmpty) {
      layar.showSnackBar(
          const SnackBar(content: Text('Belum ada cadangan otomatis.')));
      return;
    }
    final pilih = await showDialog<File>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('Cadangan otomatis'),
        children: [
          for (final f in daftar)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, f),
              child: Text(MaterialLocalizations.of(c).formatFullDate(
                  DateTime.parse(
                      f.uri.pathSegments.last.replaceAll('.json', '')))),
            ),
        ],
      ),
    );
    if (pilih == null) return;
    final IsiCadangan isi;
    try {
      isi = IsiCadangan.dariTeks(await pilih.readAsString());
    } catch (_) {
      layar.showSnackBar(
          const SnackBar(content: Text('Cadangan ini tidak bisa dibaca.')));
      return;
    }
    if (context.mounted) await _terapkan(context, isi);
  }

  Future<void> _terapkan(BuildContext context, IsiCadangan isi,
      [Future<void> Function()? siapkanLampiran]) async {
    final layar = ScaffoldMessenger.of(context);
    void pesan(String teks) =>
        layar.showSnackBar(SnackBar(content: Text(teks)));

    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Pulihkan cadangan?'),
        content: Text(
          'Semua data di HP akan DIGANTI dengan isi cadangan: '
          '${isi.kegiatan.length} kegiatan, '
          '${isi.pekerjaan.length} pekerjaan, '
          '${isi.catatan.length} catatan'
          '${isi.jurnal == null ? '. Data mengajar tidak diubah.' : ', ${isi.jurnal!.length} jurnal.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Ganti data'),
          ),
        ],
      ),
    );
    if (ya != true) return;

    try {
      await siapkanLampiran?.call();
      await catatan.simpan(isi.catatan);
      await pekerjaan.simpan(isi.pekerjaan);
      await kegiatan.simpan(isi.kegiatan);
      if (isi.jadwal != null) await mengajar.jadwal.simpan(isi.jadwal!);
      if (isi.jurnal != null) await mengajar.jurnal.simpan(isi.jurnal!);
    } catch (_) {
      pesan('Gagal memulihkan. Coba pulihkan sekali lagi.');
      selesaiPulih();
      return;
    }
    selesaiPulih();
    final peringatan = await pengingat.sinkron();
    pesan(peringatan == null
        ? 'Data berhasil dipulihkan.'
        : 'Data dipulihkan. $peringatan');
  }

  Future<void> _gantiKunci(ScaffoldMessengerState layar) async {
    final aktif = !pengaturan.kunci;
    final hasil = await verifikasiPemilik(
        aktif ? 'Aktifkan kunci aplikasi' : 'Matikan kunci aplikasi');
    if (hasil == HasilKunci.tidakAdaKunci && aktif) {
      layar.showSnackBar(const SnackBar(
          content: Text('Pasang dulu PIN, pola, atau sidik jari di HP.')));
      return;
    }
    if (hasil == HasilKunci.gagal) return;
    await pengaturan.aturKunci(aktif);
    layar.showSnackBar(SnackBar(
        content: Text(
            aktif ? 'Kunci aplikasi aktif.' : 'Kunci aplikasi dimatikan.')));
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      tooltip: 'Menu lain',
      onSelected: (pilihan) {
        final layar = ScaffoldMessenger.of(context);
        switch (pilihan) {
          case 0:
            cadangkan(layar);
          case 1:
            _pulihkan(context);
          case 3:
            _pilihOtomatis(context);
          default:
            _gantiKunci(layar);
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: 0, child: Text('Cadangkan ke file')),
        const PopupMenuItem(value: 1, child: Text('Pulihkan dari file')),
        const PopupMenuItem(
            value: 3, child: Text('Pulihkan cadangan otomatis')),
        CheckedPopupMenuItem(
          value: 2,
          checked: pengaturan.kunci,
          child: const Text('Kunci aplikasi'),
        ),
      ],
    );
  }
}
