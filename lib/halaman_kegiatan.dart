import 'dart:io';

import 'package:flutter/material.dart';

import 'kegiatan.dart';
import 'pengingat.dart';
import 'rekap.dart';
import 'tampilan.dart';

String _waktu(BuildContext context, DateTime t) {
  final l = MaterialLocalizations.of(context);
  final jam =
      l.formatTimeOfDay(TimeOfDay.fromDateTime(t), alwaysUse24HourFormat: true);
  return '${l.formatMediumDate(t)}, $jam';
}

class HalamanKegiatan extends StatefulWidget {
  const HalamanKegiatan(
      {super.key, required this.simpanan, required this.pengingat});

  final SimpananKegiatan simpanan;
  final Pengingat pengingat;

  @override
  State<HalamanKegiatan> createState() => _HalamanKegiatanState();
}

class _HalamanKegiatanState extends State<HalamanKegiatan> {
  List<Kegiatan>? _semua;
  bool _gagalMuat = false;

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

  Future<void> _buka([Kegiatan? lama]) async {
    final hasil = await Navigator.push<HasilKegiatan>(
      context,
      MaterialPageRoute(builder: (_) => HalamanUbahKegiatan(lama: lama)),
    );
    if (hasil == null || !mounted) return;
    final pesanLayar = ScaffoldMessenger.of(context);
    final baru = [
      for (final k in _semua!)
        if (k.id != lama?.id) k,
      if (hasil.kegiatan != null) hasil.kegiatan!,
    ];
    setState(() => _semua = baru);
    try {
      await widget.simpanan.simpan(baru);
    } catch (_) {
      pesanLayar.showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan kegiatan.')));
      return;
    }
    var pesan = await widget.pengingat.sinkron();
    final k = hasil.kegiatan;
    if (k != null && k.ulang == Ulang.tidak && k.waktuIngat != null) {
      if (!k.waktuIngat!.isAfter(DateTime.now())) {
        pesan = 'Waktu pengingat sudah lewat, jadi tidak dipasang.';
      }
    }
    if (pesan != null) {
      pesanLayar.showSnackBar(SnackBar(content: Text(pesan)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final semua = _semua;
    if (_gagalMuat) {
      return const Center(child: Text('Daftar kegiatan tidak bisa dibaca.'));
    }
    if (semua == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final sekarang = DateTime.now();
    final tampil = urutkanKegiatan(semua, sekarang);

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah kegiatan',
        onPressed: _buka,
        child: const Icon(Icons.add),
      ),
      body: tampil.isEmpty
          ? const Center(child: Text('Belum ada kegiatan.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 88),
              children: [
                for (final (nama, isi) in kelompokkan(
                    tampil, (k) => kelompokKegiatan(k, sekarang))) ...[
                  JudulBagian(nama),
                  for (final k in isi) _kartu(k, sekarang),
                ],
              ],
            ),
    );
  }

  Widget _kartu(Kegiatan k, DateTime sekarang) {
    final berikut = k.berikutnya(sekarang);
    final lewat = berikut.isBefore(sekarang);
    return Opacity(
      opacity: lewat ? 0.5 : 1,
      child: KartuBaris(
        warna: hijauKegiatan,
        depan: Lencana('${berikut.day}',
            namaBulan[berikut.month - 1].substring(0, 3),
            warna: hijauKegiatan),
        judul: Text(k.judul),
        rincian: Text([
          _waktu(context, berikut),
          if (k.ulang != Ulang.tidak) k.ulang.label,
          k.tempat,
        ].where((t) => t.isNotEmpty).join(' • ')),
        belakang: !lewat && k.ingatMenit != null
            ? const Icon(Icons.notifications_active_outlined)
            : null,
        ketuk: () => _buka(k),
      ),
    );
  }
}

/// `kegiatan` bernilai null berarti dihapus.
class HasilKegiatan {
  const HasilKegiatan(this.kegiatan);

  final Kegiatan? kegiatan;
}

class HalamanUbahKegiatan extends StatefulWidget {
  const HalamanUbahKegiatan({super.key, this.lama});

  final Kegiatan? lama;

  @override
  State<HalamanUbahKegiatan> createState() => _HalamanUbahKegiatanState();
}

class _HalamanUbahKegiatanState extends State<HalamanUbahKegiatan> {
  late final _judul = TextEditingController(text: widget.lama?.judul);
  late final _tempat = TextEditingController(text: widget.lama?.tempat);
  late final _ket = TextEditingController(text: widget.lama?.keterangan);
  late final DateTime _awal = widget.lama?.waktu ?? _jamBerikutnya();
  late DateTime _saat = _awal;
  late int? _ingat = widget.lama == null ? 30 : widget.lama!.ingatMenit;

  late Ulang _ulang = widget.lama?.ulang ?? Ulang.tidak;
  late final Set<String> _lewatiAwal = widget.lama?.lewati ?? const {};
  late Set<String> _lewati = _lewatiAwal;

  Future<void> _pilihLewati() async {
    final k = Kegiatan(
        id: 0, judul: '', waktu: _saat, ulang: _ulang, lewati: _lewati);
    final hariIni = DateUtils.dateOnly(DateTime.now());
    final awal = DateUtils.dateOnly(_saat);
    final berikut = DateUtils.dateOnly(
        k.kejadian(hariIni.isAfter(awal) ? hariIni : awal).first);
    final t = await showDatePicker(
      context: context,
      helpText: 'Pilih tanggal yang dilewati',
      initialDate: berikut,
      firstDate: awal,
      lastDate: DateTime(berikut.year + 2, 12, 31),
      selectableDayPredicate: (h) => k.padaHari(h) != null,
    );
    if (t != null && mounted) {
      setState(() => _lewati = {..._lewati, Kegiatan.kunciTanggal(t)});
    }
  }

  static DateTime _jamBerikutnya() {
    final s = DateTime.now();
    return DateTime(s.year, s.month, s.day, s.hour + 2);
  }

  @override
  void dispose() {
    _judul.dispose();
    _tempat.dispose();
    _ket.dispose();
    super.dispose();
  }

  bool get _berubah =>
      _judul.text != (widget.lama?.judul ?? '') ||
      _tempat.text != (widget.lama?.tempat ?? '') ||
      _ket.text != (widget.lama?.keterangan ?? '') ||
      _saat != _awal ||
      _ulang != (widget.lama?.ulang ?? Ulang.tidak) ||
      !identical(_lewati, _lewatiAwal) ||
      _ingat != (widget.lama == null ? 30 : widget.lama!.ingatMenit);

  void _simpan() {
    final judul = _judul.text.trim();
    if (judul.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Judul wajib diisi.')));
      return;
    }
    Navigator.pop(
      context,
      HasilKegiatan(Kegiatan(
        id: widget.lama?.id ??
            DateTime.now().millisecondsSinceEpoch ~/ 1000,
        judul: judul,
        waktu: _saat,
        tempat: _tempat.text.trim(),
        keterangan: _ket.text.trim(),
        ingatMenit: _ingat,
        ulang: _ulang,
        lewati: _ulang == Ulang.tidak ? const {} : _lewati,
      )),
    );
  }

  Future<void> _pilihTanggal() async {
    final t = await showDatePicker(
      context: context,
      initialDate: _saat,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (t == null || !mounted) return;
    setState(() => _saat =
        DateTime(t.year, t.month, t.day, _saat.hour, _saat.minute));
  }

  Future<void> _pilihJam() async {
    final j = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_saat),
      builder: (c, anak) => MediaQuery(
        data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true),
        child: anak!,
      ),
    );
    if (j == null || !mounted) return;
    setState(() => _saat =
        DateTime(_saat.year, _saat.month, _saat.day, j.hour, j.minute));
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
    final l = MaterialLocalizations.of(context);
    return PopScope<HasilKegiatan>(
      canPop: false,
      onPopInvokedWithResult: (sudahKeluar, _) async {
        if (sudahKeluar) return;
        if (!_berubah || await _yakin('Buang perubahan?', 'Buang')) {
          if (context.mounted) Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title:
              Text(widget.lama == null ? 'Kegiatan baru' : 'Ubah kegiatan'),
          actions: [
            if (widget.lama != null)
              IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await _yakin('Hapus kegiatan ini?', 'Hapus') &&
                      context.mounted) {
                    Navigator.pop(context, const HasilKegiatan(null));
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
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text(l.formatFullDate(_saat)),
              onTap: _pilihTanggal,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule),
              title: Text(l.formatTimeOfDay(TimeOfDay.fromDateTime(_saat),
                  alwaysUse24HourFormat: true)),
              onTap: _pilihJam,
            ),
            TextField(
              controller: _tempat,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Tempat'),
            ),
            TextField(
              controller: _ket,
              minLines: 3,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Keterangan'),
            ),
            const SizedBox(height: 12),
            const Text('Ulangi'),
            Wrap(
              spacing: 8,
              children: [
                for (final u in Ulang.values)
                  ChoiceChip(
                    label: Text(u.label),
                    selected: _ulang == u,
                    onSelected: (_) => setState(() => _ulang = u),
                  ),
              ],
            ),
            if (_ulang != Ulang.tidak)
              const Text('Tanggal di atas adalah kejadian pertama. '
                  'Mengubah atau menghapus berlaku untuk semua pengulangan.'),
            if (_ulang != Ulang.tidak) ...[
              OutlinedButton.icon(
                onPressed: _pilihLewati,
                icon: const Icon(Icons.event_busy),
                label: const Text('Lewati satu tanggal'),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final d in _lewati.toList()..sort())
                    InputChip(
                      label: Text('Dilewati ${l.formatMediumDate(DateTime.parse(d))}'),
                      onDeleted: () =>
                          setState(() => _lewati = {..._lewati}..remove(d)),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            const Text('Ingatkan sebelumnya'),
            if (Platform.isWindows)
              const Text('Notifikasi hanya muncul di HP.'),
            Wrap(
              spacing: 8,
              children: [
                for (final p in pilihanIngat.entries)
                  ChoiceChip(
                    label: Text(p.value),
                    selected: _ingat == p.key,
                    onSelected: (_) => setState(() => _ingat = p.key),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
