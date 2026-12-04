import 'package:flutter/material.dart';

import 'catatan.dart';
import 'kegiatan.dart';
import 'laporan.dart';
import 'mengajar.dart';
import 'pekerjaan.dart';

class HasilCari {
  HasilCari(this.jenis, this.ikon, this.judul, this.rincian);

  final String jenis;
  final IconData ikon;
  final String judul;
  final String rincian;
}

List<HasilCari> cariSemua(
  String kata,
  List<Catatan> catatan,
  List<Pekerjaan> pekerjaan,
  List<Kegiatan> kegiatan,
  List<Jurnal> jurnal,
) {
  final k = kata.trim().toLowerCase();
  if (k.isEmpty) return [];
  bool cocok(List<String> isi) => isi.join('\n').toLowerCase().contains(k);
  String gabung(List<String> isi) =>
      isi.where((t) => t.isNotEmpty).join('\n');

  return [
    for (final e in kegiatan)
      if (cocok([e.judul, e.tempat, e.keterangan]))
        HasilCari(
          'Kegiatan',
          Icons.event_outlined,
          e.judul,
          gabung([
            tanggalPendek(e.waktu),
            if (e.ulang != Ulang.tidak) 'Berulang: ${e.ulang.label}',
            e.tempat,
            e.keterangan,
          ]),
        ),
    for (final p in pekerjaan)
      if (cocok([p.judul, p.keterangan, for (final s in p.sub) s.judul]))
        HasilCari(
          'Pekerjaan',
          Icons.task_alt_outlined,
          p.judul,
          gabung([
            p.status.label,
            if (p.tenggat != null) 'Tenggat ${tanggalPendek(p.tenggat!)}',
            p.keterangan,
            for (final s in p.sub) '${s.selesai ? '[x]' : '[ ]'} ${s.judul}',
          ]),
        ),
    for (final c in catatan)
      if (cocok([c.judul, c.isi, c.kategori]))
        HasilCari('Catatan', Icons.sticky_note_2_outlined, c.judul,
            gabung([c.kategori, c.isi])),
    for (final j in jurnal)
      if (cocok([j.kelas, j.materi, j.catatan]))
        HasilCari(
          'Jurnal',
          Icons.school_outlined,
          '${j.kelas} • ${j.materi}',
          gabung([tanggalPendek(j.tanggal), j.materi, j.catatan]),
        ),
  ];
}

/// Hanya untuk mencari dan membaca; mengubah data lewat menunya.
class HalamanPencarian extends StatefulWidget {
  const HalamanPencarian({
    super.key,
    required this.catatan,
    required this.pekerjaan,
    required this.kegiatan,
    required this.mengajar,
  });

  final SimpananCatatan catatan;
  final SimpananPekerjaan pekerjaan;
  final SimpananKegiatan kegiatan;
  final SimpananMengajar mengajar;

  @override
  State<HalamanPencarian> createState() => _HalamanPencarianState();
}

class _HalamanPencarianState extends State<HalamanPencarian> {
  late final Future<
      (List<Catatan>, List<Pekerjaan>, List<Kegiatan>, List<Jurnal>)> _data =
      _muat();
  String _kata = '';

  Future<(List<Catatan>, List<Pekerjaan>, List<Kegiatan>, List<Jurnal>)>
      _muat() async => (
            await widget.catatan.muat(),
            await widget.pekerjaan.muat(),
            await widget.kegiatan.muat(),
            await widget.mengajar.jurnal.muat(),
          );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cari semua data')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Ketik kata yang dicari',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _kata = v),
            ),
          ),
          Expanded(
            child: FutureBuilder(
              future: _data,
              builder: (context, snap) {
                if (snap.hasError) {
                  return const Center(child: Text('Data tidak bisa dibaca.'));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final (c, p, k, j) = snap.data!;
                final hasil = cariSemua(_kata, c, p, k, j);
                if (hasil.isEmpty) {
                  return Center(
                    child: Text(_kata.trim().isEmpty
                        ? 'Kegiatan, pekerjaan, catatan, dan jurnal.'
                        : 'Tidak ada yang cocok.'),
                  );
                }
                return ListView.builder(
                  itemCount: hasil.length,
                  itemBuilder: (_, i) {
                    final h = hasil[i];
                    return ListTile(
                      leading: Icon(h.ikon),
                      title: Text(h.judul,
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text(h.jenis),
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (d) => AlertDialog(
                          title: Text(h.judul),
                          content: SingleChildScrollView(
                              child: SelectableText(h.rincian)),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(d),
                              child: const Text('Tutup'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
