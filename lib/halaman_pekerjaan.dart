import 'package:flutter/material.dart';

import 'bagian_lampiran.dart';
import 'lampiran.dart';
import 'pekerjaan.dart';
import 'pengingat.dart';

String _tanggal(BuildContext context, DateTime t) =>
    MaterialLocalizations.of(context).formatMediumDate(t);

class HalamanPekerjaan extends StatefulWidget {
  const HalamanPekerjaan(
      {super.key, required this.simpanan, required this.pengingat});

  final Pengingat pengingat;

  final SimpananPekerjaan simpanan;

  @override
  State<HalamanPekerjaan> createState() => _HalamanPekerjaanState();
}

class _HalamanPekerjaanState extends State<HalamanPekerjaan> {
  List<Pekerjaan>? _semua;
  bool _gagalMuat = false;
  Status? _saring;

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

  Future<void> _ganti(List<Pekerjaan> baru) async {
    setState(() => _semua = baru);
    try {
      await widget.simpanan.simpan(baru);
      final pesan = await widget.pengingat.sinkron();
      if (pesan != null && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(pesan)));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan pekerjaan.')),
      );
    }
  }

  Future<void> _buka([Pekerjaan? lama]) async {
    final hasil = await Navigator.push<HasilPekerjaan>(
      context,
      MaterialPageRoute(builder: (_) => HalamanUbahPekerjaan(lama: lama)),
    );
    if (hasil == null || !mounted) return;
    await _ganti([
      for (final p in _semua!)
        if (p.id != lama?.id) p,
      if (hasil.pekerjaan != null) hasil.pekerjaan!,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final semua = _semua;
    if (_gagalMuat) {
      return const Center(child: Text('Daftar pekerjaan tidak bisa dibaca.'));
    }
    if (semua == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final tampil = urutkanPekerjaan(
        semua.where((p) => _saring == null || p.status == _saring));
    final merah = Theme.of(context).colorScheme.error;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah pekerjaan',
        onPressed: _buka,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(
              spacing: 8,
              children: [
                for (final s in <Status?>[null, ...Status.values])
                  ChoiceChip(
                    label: Text(s?.label ?? 'Semua'),
                    selected: _saring == s,
                    onSelected: (_) => setState(() => _saring = s),
                  ),
              ],
            ),
          ),
          Expanded(
            child: tampil.isEmpty
                ? const Center(child: Text('Tidak ada pekerjaan.'))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 88),
                    itemCount: tampil.length,
                    itemBuilder: (_, i) {
                      final p = tampil[i];
                      final selesai = p.status == Status.selesai;
                      final telat = p.terlambat(DateTime.now());
                      return ListTile(
                        leading: Checkbox(
                          value: selesai,
                          onChanged: (v) => _ganti([
                            for (final x in semua)
                              x.id == p.id
                                  ? x.denganStatus(
                                      v! ? Status.selesai : Status.belum)
                                  : x,
                          ]),
                        ),
                        trailing: Icon(Icons.flag,
                            color: switch (p.prioritas) {
                              Prioritas.tinggi => Colors.red,
                              Prioritas.sedang => Colors.orange,
                              Prioritas.rendah => Colors.green,
                            }),
                        title: Text(
                          p.judul,
                          style: selesai
                              ? const TextStyle(
                                  decoration: TextDecoration.lineThrough)
                              : null,
                        ),
                        subtitle: Text(
                          [
                            p.status.label,
                            if (p.sub.isNotEmpty) 'Sub-tugas ${p.kemajuan}',
                            'Prioritas ${p.prioritas.label}',
                            if (p.tenggat != null)
                              _tanggal(context, p.tenggat!),
                            if (telat) 'Terlambat',
                          ].join(' • '),
                          style: telat ? TextStyle(color: merah) : null,
                        ),
                        onTap: () => _buka(p),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// `pekerjaan` bernilai null berarti dihapus.
class HasilPekerjaan {
  const HasilPekerjaan(this.pekerjaan);

  final Pekerjaan? pekerjaan;
}

class HalamanUbahPekerjaan extends StatefulWidget {
  const HalamanUbahPekerjaan({super.key, this.lama});

  final Pekerjaan? lama;

  @override
  State<HalamanUbahPekerjaan> createState() => _HalamanUbahPekerjaanState();
}

class _HalamanUbahPekerjaanState extends State<HalamanUbahPekerjaan> {
  late final _judul = TextEditingController(text: widget.lama?.judul);
  late final _ket = TextEditingController(text: widget.lama?.keterangan);
  late DateTime? _tenggat = widget.lama?.tenggat;
  late Prioritas _prioritas = widget.lama?.prioritas ?? Prioritas.sedang;
  late Status _status = widget.lama?.status ?? Status.belum;
  late bool _ingat = widget.lama?.ingat ?? true;
  late List<SubTugas> _sub = [...?widget.lama?.sub];
  final _subBaru = TextEditingController();
  late final List<Lampiran> _lampiranAwal = widget.lama?.lampiran ?? const [];
  late List<Lampiran> _lampiran = _lampiranAwal;
  late final List<SubTugas> _subAwal = _sub;

  void _tambahSub() {
    final judul = _subBaru.text.trim();
    if (judul.isEmpty) return;
    setState(() => _sub = [..._sub, SubTugas(judul)]);
    _subBaru.clear();
  }

  @override
  void dispose() {
    _judul.dispose();
    _ket.dispose();
    _subBaru.dispose();
    super.dispose();
  }

  bool get _berubah =>
      _judul.text != (widget.lama?.judul ?? '') ||
      _ket.text != (widget.lama?.keterangan ?? '') ||
      _tenggat != widget.lama?.tenggat ||
      _prioritas != (widget.lama?.prioritas ?? Prioritas.sedang) ||
      _status != (widget.lama?.status ?? Status.belum) ||
      _ingat != (widget.lama?.ingat ?? true) ||
      _subBaru.text.trim().isNotEmpty ||
      !identical(_sub, _subAwal) ||
      !identical(_lampiran, _lampiranAwal);

  void _simpan() {
    final judul = _judul.text.trim();
    if (judul.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Judul wajib diisi.')));
      return;
    }
    _tambahSub(); // yang sudah diketik tetapi belum ditambahkan
    Navigator.pop(
      context,
      HasilPekerjaan(Pekerjaan(
        id: widget.lama?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        judul: judul,
        keterangan: _ket.text.trim(),
        tenggat: _tenggat,
        prioritas: _prioritas,
        status: _status,
        selesaiPada: _status != Status.selesai
            ? null
            : widget.lama?.status == Status.selesai
                ? widget.lama?.selesaiPada
                : DateTime.now(),
        ingat: _ingat,
        sub: _sub,
        lampiran: _lampiran,
      )),
    );
  }

  Future<void> _pilihTanggal() async {
    final t = await showDatePicker(
      context: context,
      initialDate: _tenggat ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (t != null && mounted) setState(() => _tenggat = t);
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
    return PopScope<HasilPekerjaan>(
      canPop: false,
      onPopInvokedWithResult: (sudahKeluar, _) async {
        if (sudahKeluar) return;
        if (!_berubah || await _yakin('Buang perubahan?', 'Buang')) {
          if (context.mounted) Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
              widget.lama == null ? 'Pekerjaan baru' : 'Ubah pekerjaan'),
          actions: [
            if (widget.lama != null)
              IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await _yakin('Hapus pekerjaan ini?', 'Hapus') &&
                      context.mounted) {
                    Navigator.pop(context, const HasilPekerjaan(null));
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
              controller: _ket,
              minLines: 3,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Keterangan'),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text('Sub-tugas'),
            ),
            for (final (i, s) in _sub.indexed)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: s.selesai,
                title: Text(s.judul),
                onChanged: (v) => setState(() => _sub = [
                      for (final (n, x) in _sub.indexed)
                        n == i ? SubTugas(x.judul, selesai: v!) : x,
                    ]),
                secondary: IconButton(
                  tooltip: 'Hapus sub-tugas',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _sub = [
                        for (final (n, x) in _sub.indexed)
                          if (n != i) x,
                      ]),
                ),
              ),
            TextField(
              controller: _subBaru,
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (_) => _tambahSub(),
              decoration: InputDecoration(
                labelText: 'Tambah sub-tugas',
                suffixIcon: IconButton(
                  tooltip: 'Tambah',
                  icon: const Icon(Icons.add),
                  onPressed: _tambahSub,
                ),
              ),
            ),
            BagianLampiran(
              lampiran: _lampiran,
              isian: _ket,
              ubah: (v) => setState(() => _lampiran = v),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text(_tenggat == null
                  ? 'Pilih tenggat'
                  : 'Tenggat: ${_tanggal(context, _tenggat!)}'),
              onTap: _pilihTanggal,
              trailing: _tenggat == null
                  ? null
                  : IconButton(
                      tooltip: 'Hapus tenggat',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _tenggat = null),
                    ),
            ),
            if (_tenggat != null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ingatkan tenggat'),
                subtitle: const Text('Pukul 07.00, sehari sebelum dan hari-H'),
                value: _ingat,
                onChanged: (v) => setState(() => _ingat = v),
              ),
            const Text('Prioritas'),
            Wrap(
              spacing: 8,
              children: [
                for (final p in Prioritas.values)
                  ChoiceChip(
                    label: Text(p.label),
                    selected: _prioritas == p,
                    onSelected: (_) => setState(() => _prioritas = p),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Status'),
            Wrap(
              spacing: 8,
              children: [
                for (final s in Status.values)
                  ChoiceChip(
                    label: Text(s.label),
                    selected: _status == s,
                    onSelected: (_) => setState(() => _status = s),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
