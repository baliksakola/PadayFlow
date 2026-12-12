import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'mengajar.dart';
import 'pekerjaan.dart';
import 'pengaturan.dart';
import 'rekap.dart';

class HalamanRekap extends StatefulWidget {
  const HalamanRekap(
      {super.key,
      required this.jurnal,
      required this.pekerjaan,
      required this.pengaturan});

  final List<Jurnal> jurnal;
  final SimpananPekerjaan pekerjaan;
  final Pengaturan pengaturan;

  @override
  State<HalamanRekap> createState() => _HalamanRekapState();
}

class _HalamanRekapState extends State<HalamanRekap> {
  late final Future<List<Pekerjaan>> _pekerjaan = widget.pekerjaan.muat();
  DateTime _bulan = DateTime(DateTime.now().year, DateTime.now().month);

  void _geser(int n) =>
      setState(() => _bulan = DateTime(_bulan.year, _bulan.month + n));

  Future<void> _simpan(Rekap r) async {
    final layar = ScaffoldMessenger.of(context);
    try {
      final tujuan = await FilePicker.saveFile(
        fileName: 'Rekap ${r.judul}.pdf',
        bytes: await buatPdfRekap(r, widget.pengaturan.nama),
        mimeType: 'application/pdf',
      );
      if (tujuan != null) {
        layar.showSnackBar(const SnackBar(content: Text('Rekap tersimpan.')));
      }
    } catch (_) {
      layar.showSnackBar(
          const SnackBar(content: Text('Gagal membuat rekap.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rekap bulanan')),
      body: FutureBuilder(
        future: _pekerjaan,
        builder: (context, hasil) {
          if (hasil.hasError) {
            return const Center(child: Text('Data tidak bisa dibaca.'));
          }
          if (!hasil.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final r = susunRekap(widget.jurnal, hasil.data!, _bulan);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Bulan sebelumnya',
                    onPressed: () => _geser(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(r.judul,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge),
                  ),
                  IconButton(
                    tooltip: 'Bulan berikutnya',
                    onPressed: () => _geser(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.schedule),
                  title: Text('${r.jam} jam pelajaran'),
                  subtitle: Text('${r.pertemuan} pertemuan • '
                      '${r.selesai.length} pekerjaan selesai'),
                ),
              ),
              for (final k in r.kelas)
                Card(
                  child: ListTile(
                    title: Text(k.kelas,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text([
                      '${k.pertemuan} pertemuan, ${k.jam} jam',
                      for (final m in k.materi) '• $m',
                    ].join('\n')),
                  ),
                ),
              if (r.selesai.isNotEmpty)
                Card(
                  child: ListTile(
                    title: const Text('Pekerjaan selesai',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                        [for (final p in r.selesai) '• ${p.judul}'].join('\n')),
                  ),
                ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: r.kosong ? null : () => _simpan(r),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Simpan PDF'),
              ),
            ],
          );
        },
      ),
    );
  }
}
