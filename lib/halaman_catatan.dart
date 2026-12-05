import 'package:flutter/material.dart';

import 'bagian_lampiran.dart';
import 'catatan.dart';
import 'lampiran.dart';

class HalamanCatatan extends StatefulWidget {
  const HalamanCatatan({super.key, required this.simpanan});

  final SimpananCatatan simpanan;

  @override
  State<HalamanCatatan> createState() => _HalamanCatatanState();
}

class _HalamanCatatanState extends State<HalamanCatatan> {
  List<Catatan>? _semua;
  bool _gagalMuat = false;
  String _kata = '';
  String? _kategori;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final data = await widget.simpanan.muat();
      if (mounted) setState(() => _semua = data);
    } catch (_) {
      // Jangan anggap kosong: menyimpan sekarang akan menimpa data lama.
      if (mounted) setState(() => _gagalMuat = true);
    }
  }

  Future<void> _ganti(List<Catatan> baru) async {
    setState(() => _semua = baru);
    try {
      await widget.simpanan.simpan(baru);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan catatan.')),
      );
    }
  }

  Future<void> _buka([Catatan? lama]) async {
    final hasil = await Navigator.push<HasilUbah>(
      context,
      MaterialPageRoute(builder: (_) => HalamanUbahCatatan(catatan: lama)),
    );
    if (hasil == null || !mounted) return;
    await _ganti([
      for (final c in _semua!)
        if (c.id != lama?.id) c,
      if (hasil.catatan != null) hasil.catatan!,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final semua = _semua;
    if (_gagalMuat) {
      return const Center(child: Text('Catatan tidak bisa dibaca.'));
    }
    if (semua == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final kategori = {
      for (final c in semua)
        if (c.kategori.isNotEmpty) c.kategori,
    }.toList()
      ..sort();
    final aktif = kategori.contains(_kategori) ? _kategori : null;
    final tampil = saringCatatan(semua, _kata, aktif);

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah catatan',
        onPressed: _buka,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Cari catatan',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _kata = v),
            ),
          ),
          if (kategori.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  for (final k in kategori)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(k),
                        selected: aktif == k,
                        onSelected: (v) =>
                            setState(() => _kategori = v ? k : null),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: tampil.isEmpty
                ? Center(
                    child: Text(semua.isEmpty
                        ? 'Belum ada catatan.'
                        : 'Tidak ada yang cocok.'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 88),
                    itemCount: tampil.length,
                    itemBuilder: (_, i) {
                      final c = tampil[i];
                      return ListTile(
                        leading: ikonKategori(c.kategori),
                        title: Text(c.judul),
                        subtitle: Text(
                          [c.kategori, c.isi]
                              .where((t) => t.isNotEmpty)
                              .join(' • '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing:
                            c.disematkan ? const Icon(Icons.push_pin) : null,
                        onTap: () => _buka(c),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// `catatan` bernilai null berarti dihapus.
class HasilUbah {
  const HasilUbah(this.catatan);

  final Catatan? catatan;
}

class HalamanUbahCatatan extends StatefulWidget {
  const HalamanUbahCatatan({super.key, this.catatan});

  final Catatan? catatan;

  @override
  State<HalamanUbahCatatan> createState() => _HalamanUbahCatatanState();
}

class _HalamanUbahCatatanState extends State<HalamanUbahCatatan> {
  late final _judul = TextEditingController(text: widget.catatan?.judul);
  late final _isi = TextEditingController(text: widget.catatan?.isi);
  late final _kategori = TextEditingController(text: widget.catatan?.kategori);
  late bool _sematkan = widget.catatan?.disematkan ?? false;
  late final List<Lampiran> _lampiranAwal = widget.catatan?.lampiran ?? const [];
  late List<Lampiran> _lampiran = _lampiranAwal;

  @override
  void dispose() {
    _judul.dispose();
    _isi.dispose();
    _kategori.dispose();
    super.dispose();
  }

  bool get _berubah =>
      _judul.text != (widget.catatan?.judul ?? '') ||
      _isi.text != (widget.catatan?.isi ?? '') ||
      _kategori.text != (widget.catatan?.kategori ?? '') ||
      _sematkan != (widget.catatan?.disematkan ?? false) ||
      !identical(_lampiran, _lampiranAwal);

  void _simpan() {
    final judul = _judul.text.trim();
    if (judul.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Judul wajib diisi.')));
      return;
    }
    Navigator.pop(
      context,
      HasilUbah(Catatan(
        id: widget.catatan?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        judul: judul,
        isi: _isi.text.trim(),
        kategori: _kategori.text.trim(),
        disematkan: _sematkan,
        diubah: DateTime.now(),
        lampiran: _lampiran,
      )),
    );
  }

  Future<bool> _yakin(String tanya, String tombol) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tanya),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(tombol),
          ),
        ],
      ),
    );
    return ya ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<HasilUbah>(
      canPop: false,
      onPopInvokedWithResult: (sudahKeluar, _) async {
        if (sudahKeluar) return;
        if (!_berubah || await _yakin('Buang perubahan?', 'Buang')) {
          if (context.mounted) Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.catatan == null ? 'Catatan baru' : 'Ubah catatan'),
          actions: [
            IconButton(
              tooltip: 'Sematkan',
              icon: Icon(
                  _sematkan ? Icons.push_pin : Icons.push_pin_outlined),
              onPressed: () => setState(() => _sematkan = !_sematkan),
            ),
            if (widget.catatan != null)
              IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await _yakin('Hapus catatan ini?', 'Hapus') &&
                      context.mounted) {
                    Navigator.pop(context, const HasilUbah(null));
                  }
                },
              ),
            IconButton(
              tooltip: 'Simpan',
              icon: const Icon(Icons.check),
              onPressed: _simpan,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _judul,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Judul'),
            ),
            TextField(
              controller: _kategori,
              textCapitalization: TextCapitalization.words,
              decoration:
                  const InputDecoration(labelText: 'Kategori (boleh kosong)'),
            ),
            TextField(
              controller: _isi,
              minLines: 8,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Isi'),
            ),
            BagianLampiran(
              lampiran: _lampiran,
              isian: _isi,
              ubah: (v) => setState(() => _lampiran = v),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ikon dari nama kategori; warnanya tetap untuk nama yang sama.
Widget ikonKategori(String kategori) {
  final k = kategori.toLowerCase();
  const kata = {
    'sekolah': Icons.school,
    'ajar': Icons.school,
    'rumah': Icons.home,
    'keluarga': Icons.family_restroom,
    'kerja': Icons.work,
    'rapat': Icons.groups,
    'belanja': Icons.shopping_cart,
    'uang': Icons.payments,
    'ide': Icons.lightbulb,
  };
  var ikon = Icons.sticky_note_2;
  for (final e in kata.entries) {
    if (k.contains(e.key)) {
      ikon = e.value;
      break;
    }
  }
  const warna = [
    Colors.blue,
    Colors.teal,
    Colors.orange,
    Colors.purple,
    Colors.pink,
    Colors.green,
  ];
  final w = warna[k.codeUnits.fold(0, (a, b) => a + b) % warna.length];
  return CircleAvatar(
    backgroundColor: w,
    foregroundColor: Colors.white,
    child: Icon(ikon),
  );
}
