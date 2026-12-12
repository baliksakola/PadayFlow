import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'halaman_rekap.dart';
import 'halaman_terlewat.dart';
import 'laporan.dart';
import 'mengajar.dart';
import 'pekerjaan.dart';
import 'pengaturan.dart';
import 'rekap.dart';
import 'tampilan.dart';

/// Jurnal yang diisi (null berarti dihapus) beserta salinannya ke kelas lain.
typedef HasilJurnal = (Jurnal?, List<Jurnal>);

class HalamanMengajar extends StatefulWidget {
  const HalamanMengajar(
      {super.key,
      required this.simpanan,
      required this.pengaturan,
      required this.pekerjaan});

  final SimpananMengajar simpanan;
  final Pengaturan pengaturan;
  final SimpananPekerjaan pekerjaan;

  @override
  State<HalamanMengajar> createState() => _HalamanMengajarState();
}

class _HalamanMengajarState extends State<HalamanMengajar> {
  List<SlotJadwal>? _jadwal;
  List<Jurnal>? _jurnal;
  bool _gagalMuat = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final a = await widget.simpanan.jadwal.muat();
      final b = await widget.simpanan.jurnal.muat();
      if (mounted) {
        setState(() {
          _jadwal = a;
          _jurnal = b;
        });
      }
    } catch (_) {
      // Jangan anggap kosong: menyimpan sekarang akan menimpa data lama.
      if (mounted) setState(() => _gagalMuat = true);
    }
  }

  void _pesan(String teks) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(teks)));

  Future<void> _simpanJadwal(List<SlotJadwal> baru) async {
    setState(() => _jadwal = baru);
    try {
      await widget.simpanan.jadwal.simpan(baru);
    } catch (_) {
      if (mounted) _pesan('Gagal menyimpan jadwal.');
    }
  }

  Future<void> _simpanJurnal(List<Jurnal> baru) async {
    setState(() => _jurnal = baru);
    try {
      await widget.simpanan.jurnal.simpan(baru);
    } catch (_) {
      if (mounted) _pesan('Gagal menyimpan jurnal.');
    }
  }

  Future<void> _bukaSlot([SlotJadwal? lama]) async {
    final hasil = await Navigator.push<(SlotJadwal?,)>(
      context,
      MaterialPageRoute(builder: (_) => HalamanUbahSlot(lama: lama)),
    );
    if (hasil == null || !mounted) return;
    await _simpanJadwal([
      for (final s in _jadwal!)
        if (s.id != lama?.id) s,
      if (hasil.$1 != null) hasil.$1!,
    ]);
  }

  Future<void> _bukaJurnal([Jurnal? lama]) async {
    final hasil = await Navigator.push<HasilJurnal>(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanUbahJurnal(
          lama: lama,
          jadwal: _jadwal!,
          semuaJurnal: _jurnal!,
          daftarKelas: {for (final s in _jadwal!) s.kelas}.toList()..sort(),
        ),
      ),
    );
    if (hasil == null || !mounted) return;
    await _simpanJurnal([
      for (final j in _jurnal!)
        if (j.id != lama?.id) j,
      if (hasil.$1 != null) hasil.$1!,
      ...hasil.$2,
    ]);
  }

  Future<void> _impor() async {
    try {
      final berkas = await FilePicker.pickFile();
      if (berkas == null) return;
      final data = jsonDecode(utf8.decode(await berkas.readAsBytes()))
          as Map<String, dynamic>;
      final baru = [
        for (final s in data['jadwal'] as List<dynamic>)
          SlotJadwal.dariJson(s as Map<String, dynamic>),
      ];
      if (!mounted) return;
      final nama = data['nama'] as String?;
      if (nama != null && widget.pengaturan.nama.isEmpty) {
        await widget.pengaturan.aturNama(nama);
      }
      // Slot dengan id sama diganti, sisanya dipertahankan.
      final ids = {for (final s in baru) s.id};
      await _simpanJadwal([
        for (final s in _jadwal!)
          if (!ids.contains(s.id)) s,
        ...baru,
      ]);
      if (mounted) _pesan('${baru.length} jadwal diimpor.');
    } catch (_) {
      if (mounted) _pesan('Berkas jadwal tidak bisa dibaca.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final jadwal = _jadwal;
    final jurnal = _jurnal;
    if (_gagalMuat) {
      return const Center(child: Text('Data mengajar tidak bisa dibaca.'));
    }
    if (jadwal == null || jurnal == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final l = MaterialLocalizations.of(context);
    final riwayat = jurnal.toList()
      ..sort((a, b) => b.tanggal.compareTo(a.tanggal));

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(tabs: [Tab(text: 'Jadwal'), Tab(text: 'Jurnal')]),
          Expanded(
            child: TabBarView(
              children: [
                ListView(
                  padding: const EdgeInsets.all(8),
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: _bukaSlot,
                          icon: const Icon(Icons.add),
                          label: const Text('Tambah jadwal'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _impor,
                          icon: const Icon(Icons.file_open_outlined),
                          label: const Text('Impor jadwal'),
                        ),
                      ],
                    ),
                    for (final (hari, isi) in kelompokkan(
                        urutkanJadwal(jadwal), (s) => namaHari[s.hari - 1])) ...[
                      JudulBagian(hari),
                      for (final s in isi)
                        KartuBaris(
                          warna: oranye,
                          depan: Lencana(
                              s.jamKe.isEmpty ? '–' : s.jamKe, 'jam'),
                          judul: Text(s.kelas),
                          rincian: s.mulai.isEmpty
                              ? null
                              : Text('${s.mulai} - ${s.selesai}'),
                          ketuk: () => _bukaSlot(s),
                        ),
                    ],
                  ],
                ),
                ListView(
                  padding: const EdgeInsets.all(8),
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: _bukaJurnal,
                          icon: const Icon(Icons.add),
                          label: const Text('Tulis jurnal'),
                        ),
                        OutlinedButton.icon(
                          onPressed: jurnal.isEmpty
                              ? null
                              : () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => HalamanLaporan(
                                        jurnal: jurnal,
                                        pengaturan: widget.pengaturan,
                                      ),
                                    ),
                                  ),
                          icon: const Icon(Icons.description_outlined),
                          label: const Text('Laporan'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => HalamanRekap(
                                jurnal: jurnal,
                                pekerjaan: widget.pekerjaan,
                                pengaturan: widget.pengaturan,
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.bar_chart),
                          label: const Text('Rekap bulanan'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => HalamanTerlewat(
                                    simpanan: widget.simpanan),
                              ),
                            );
                            if (mounted) await _muat();
                          },
                          icon: const Icon(Icons.pending_actions),
                          label: Text('Belum diisi ('
                              '${jurnalTerlewat(jadwal, jurnal, DateTime.now()).length})'),
                        ),
                      ],
                    ),
                    if (jurnal.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: Text('Belum ada jurnal.')),
                      ),
                    for (final (bulan, isi) in kelompokkan(
                        riwayat,
                        (j) => '${namaBulan[j.tanggal.month - 1]} '
                            '${j.tanggal.year}')) ...[
                      JudulBagian(bulan),
                      for (final j in isi)
                        KartuBaris(
                          warna: oranye,
                          depan: Lencana(
                              '${j.tanggal.day}',
                              namaHari[j.tanggal.weekday - 1]
                                  .substring(0, 3)),
                          judul: Text(j.kelas),
                          rincian: Text(j.materi,
                              maxLines: 2, overflow: TextOverflow.ellipsis),
                          ketuk: () => _bukaJurnal(j),
                        ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> _yakin(BuildContext context, String tanya, String tombol) async {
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

/// Kerangka formulir: tombol simpan, hapus, dan konfirmasi saat kembali.
class _Formulir extends StatelessWidget {
  const _Formulir({
    required this.judul,
    required this.berubah,
    required this.simpan,
    required this.hapus,
    required this.isi,
  });

  final String judul;
  final bool Function() berubah;
  final VoidCallback simpan;
  final VoidCallback? hapus;
  final List<Widget> isi;

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (sudahKeluar, _) async {
        if (sudahKeluar) return;
        if (!berubah() ||
            await _yakin(context, 'Buang perubahan?', 'Buang')) {
          if (context.mounted) Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(judul),
          actions: [
            if (hapus != null)
              IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await _yakin(context, 'Hapus data ini?', 'Hapus')) {
                    hapus!();
                  }
                },
              ),
            IconButton(
              tooltip: 'Simpan',
              icon: const Icon(Icons.check),
              onPressed: simpan,
            ),
          ],
        ),
        body: ListView(padding: const EdgeInsets.all(16), children: isi),
      ),
    );
  }
}

Widget _isian(TextEditingController c, String label, {int baris = 1}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        controller: c,
        minLines: baris,
        maxLines: baris == 1 ? 1 : null,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: label),
      ),
    );

class HalamanUbahSlot extends StatefulWidget {
  const HalamanUbahSlot({super.key, this.lama});

  final SlotJadwal? lama;

  @override
  State<HalamanUbahSlot> createState() => _HalamanUbahSlotState();
}

class _HalamanUbahSlotState extends State<HalamanUbahSlot> {
  late int _hari = widget.lama?.hari ?? 1;
  late final _kelas = TextEditingController(text: widget.lama?.kelas);
  late final _jamKe = TextEditingController(text: widget.lama?.jamKe);
  late String _mulai = widget.lama?.mulai ?? '';
  late String _selesai = widget.lama?.selesai ?? '';

  @override
  void dispose() {
    _kelas.dispose();
    _jamKe.dispose();
    super.dispose();
  }

  Future<String?> _pilihJam(String awal) async {
    final bagian = awal.split(':');
    final j = await showTimePicker(
      context: context,
      initialTime: bagian.length == 2
          ? TimeOfDay(
              hour: int.tryParse(bagian[0]) ?? 7,
              minute: int.tryParse(bagian[1]) ?? 0)
          : const TimeOfDay(hour: 7, minute: 0),
      builder: (c, anak) => MediaQuery(
        data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true),
        child: anak!,
      ),
    );
    if (j == null) return null;
    return '${j.hour.toString().padLeft(2, '0')}:'
        '${j.minute.toString().padLeft(2, '0')}';
  }

  Widget _barisJam(String label, String nilai, ValueChanged<String> ubah) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.schedule),
        title: Text(nilai.isEmpty ? label : '$label: $nilai'),
        onTap: () async {
          final j = await _pilihJam(nilai);
          if (j != null && mounted) setState(() => ubah(j));
        },
      );

  @override
  Widget build(BuildContext context) {
    final lama = widget.lama;
    return _Formulir(
      judul: lama == null ? 'Jadwal baru' : 'Ubah jadwal',
      berubah: () =>
          _hari != (lama?.hari ?? 1) ||
          _kelas.text != (lama?.kelas ?? '') ||
          _jamKe.text != (lama?.jamKe ?? '') ||
          _mulai != (lama?.mulai ?? '') ||
          _selesai != (lama?.selesai ?? ''),
      hapus: lama == null
          ? null
          : () => Navigator.pop<(SlotJadwal?,)>(context, (null,)),
      simpan: () {
        if (_kelas.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Kelas wajib diisi.')));
          return;
        }
        Navigator.pop<(SlotJadwal?,)>(context, (
          SlotJadwal(
            id: lama?.id ?? idBaru(),
            hari: _hari,
            kelas: _kelas.text.trim(),
            jamKe: _jamKe.text.trim(),
            mulai: _mulai,
            selesai: _selesai,
          ),
        ));
      },
      isi: [
        Wrap(
          spacing: 8,
          children: [
            for (var h = 1; h <= 7; h++)
              ChoiceChip(
                label: Text(namaHari[h - 1]),
                selected: _hari == h,
                onSelected: (_) => setState(() => _hari = h),
              ),
          ],
        ),
        const SizedBox(height: 8),
        _isian(_kelas, 'Kelas'),
        _isian(_jamKe, 'Jam ke (misalnya 1-3)'),
        _barisJam('Mulai', _mulai, (v) => _mulai = v),
        _barisJam('Selesai', _selesai, (v) => _selesai = v),
      ],
    );
  }
}

/// [slot] mengisi kelas dan jam dari jadwal untuk jurnal baru, dan [tanggal]
/// mengisi tanggalnya bila bukan hari ini.
class HalamanUbahJurnal extends StatefulWidget {
  const HalamanUbahJurnal(
      {super.key,
      this.lama,
      this.slot,
      this.tanggal,
      this.daftarKelas = const [],
      this.jadwal = const [],
      this.semuaJurnal = const []});

  final DateTime? tanggal;
  final List<SlotJadwal> jadwal;
  final List<Jurnal> semuaJurnal;
  final Jurnal? lama;
  final SlotJadwal? slot;
  final List<String> daftarKelas;

  @override
  State<HalamanUbahJurnal> createState() => _HalamanUbahJurnalState();
}

class _HalamanUbahJurnalState extends State<HalamanUbahJurnal> {
  late final DateTime _awal = widget.lama?.tanggal ??
      DateUtils.dateOnly(widget.tanggal ?? DateTime.now());
  final _juga = <String>{};
  late DateTime _tanggal = _awal;
  late final String _kelasAwal =
      widget.lama?.kelas ?? widget.slot?.kelas ?? '';
  late final String _jamAwal = widget.lama?.jamKe ?? widget.slot?.jamKe ?? '';
  late final _kelas = TextEditingController(text: _kelasAwal);
  late final _jamKe = TextEditingController(text: _jamAwal);
  late final _materi = TextEditingController(text: widget.lama?.materi);
  late final _catatan = TextEditingController(text: widget.lama?.catatan);

  @override
  void initState() {
    super.initState();
    // Pilihan kelas lain bergantung pada kelas dan jam yang sedang diisi.
    _kelas.addListener(_segarkan);
    _jamKe.addListener(_segarkan);
  }

  void _segarkan() => setState(() {});

  Future<void> _salinMateri() async {
    final l = MaterialLocalizations.of(context);
    final dipilih = await showModalBottomSheet<Jurnal>(
      context: context,
      builder: (c) => ListView(
        children: [
          for (final j in materiTerakhir(widget.semuaJurnal))
            ListTile(
              title: Text(j.materi,
                  maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text('${j.kelas} • ${l.formatMediumDate(j.tanggal)}'),
              onTap: () => Navigator.pop(c, j),
            ),
        ],
      ),
    );
    if (dipilih == null || !mounted) return;
    _materi.text = dipilih.materi;
    _catatan.text = dipilih.catatan;
  }

  @override
  void dispose() {
    _kelas.dispose();
    _jamKe.dispose();
    _materi.dispose();
    _catatan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lama = widget.lama;
    final l = MaterialLocalizations.of(context);
    final lain = lama == null
        ? slotLain(widget.jadwal, widget.semuaJurnal, _tanggal,
            _kelas.text.trim(), _jamKe.text.trim())
        : <SlotJadwal>[];
    return _Formulir(
      judul: lama == null ? 'Jurnal baru' : 'Ubah jurnal',
      berubah: () =>
          _tanggal != _awal ||
          _kelas.text != _kelasAwal ||
          _jamKe.text != _jamAwal ||
          _juga.isNotEmpty ||
          _materi.text != (lama?.materi ?? '') ||
          _catatan.text != (lama?.catatan ?? ''),
      hapus: lama == null
          ? null
          : () => Navigator.pop<HasilJurnal>(context, (null, const [])),
      simpan: () {
        if (_kelas.text.trim().isEmpty || _materi.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Kelas dan materi wajib diisi.')));
          return;
        }
        final id = idBaru();
        Navigator.pop<HasilJurnal>(context, (
          Jurnal(
            id: lama?.id ?? id,
            tanggal: _tanggal,
            kelas: _kelas.text.trim(),
            jamKe: _jamKe.text.trim(),
            materi: _materi.text.trim(),
            catatan: _catatan.text.trim(),
          ),
          [
            for (final s in lain)
              if (_juga.contains(s.id))
                Jurnal(
                  id: '$id-${s.id}',
                  tanggal: _tanggal,
                  kelas: s.kelas,
                  jamKe: s.jamKe,
                  materi: _materi.text.trim(),
                  catatan: _catatan.text.trim(),
                ),
          ],
        ));
      },
      isi: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event_outlined),
          title: Text(l.formatFullDate(_tanggal)),
          onTap: () async {
            final t = await showDatePicker(
              context: context,
              initialDate: _tanggal,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
            );
            if (t != null && mounted) setState(() => _tanggal = t);
          },
        ),
        if (widget.daftarKelas.isNotEmpty)
          Wrap(
            spacing: 8,
            children: [
              for (final k in widget.daftarKelas)
                ActionChip(
                  label: Text(k),
                  onPressed: () => _kelas.text = k,
                ),
            ],
          ),
        _isian(_kelas, 'Kelas'),
        _isian(_jamKe, 'Jam ke'),
        if (widget.semuaJurnal.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _salinMateri,
              icon: const Icon(Icons.copy_all_outlined),
              label: const Text('Salin materi sebelumnya'),
            ),
          ),
        _isian(_materi, 'Materi', baris: 3),
        _isian(_catatan, 'Catatan', baris: 3),
        if (lain.isNotEmpty) ...[
          const Text('Terapkan juga ke kelas lain di hari ini:'),
          Wrap(
            spacing: 8,
            children: [
              for (final s in lain)
                FilterChip(
                  label: Text(s.jamKe.isEmpty
                      ? s.kelas
                      : '${s.kelas} (jam ${s.jamKe})'),
                  selected: _juga.contains(s.id),
                  onSelected: (v) => setState(
                      () => v ? _juga.add(s.id) : _juga.remove(s.id)),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class HalamanLaporan extends StatefulWidget {
  const HalamanLaporan(
      {super.key, required this.jurnal, required this.pengaturan});

  final List<Jurnal> jurnal;
  final Pengaturan pengaturan;

  @override
  State<HalamanLaporan> createState() => _HalamanLaporanState();
}

class _HalamanLaporanState extends State<HalamanLaporan> {
  late DateTimeRange _periode = () {
    final s = DateTime.now();
    return DateTimeRange(
        start: DateTime(s.year, s.month, 1),
        end: DateUtils.dateOnly(s));
  }();
  String? _kelas;
  late final _nama = TextEditingController(text: widget.pengaturan.nama);

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  Future<void> _buat(bool pdf) async {
    final layar = ScaffoldMessenger.of(context);
    try {
      final data = saringJurnal(
          widget.jurnal, _periode.start, _periode.end, _kelas);
      final nama = _nama.text.trim();
      await widget.pengaturan.aturNama(nama);
      final kelas = _kelas ?? 'Semua kelas';
      final periode = '${tanggalPendek(_periode.start)} - '
          '${tanggalPendek(_periode.end)}';
      final bytes = pdf
          ? await buatPdf(data, nama, kelas, periode)
          : buatXlsx(data, nama, kelas, periode);
      final label = kelas.replaceAll(RegExp(r'[^A-Za-z0-9 ]'), '');
      final tujuan = await FilePicker.saveFile(
        fileName: 'Jurnal $label ${_periode.start.toIso8601String().substring(0, 10)}'
            '.${pdf ? 'pdf' : 'xlsx'}',
        bytes: bytes,
        mimeType: pdf
            ? 'application/pdf'
            : 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      if (tujuan != null) {
        layar.showSnackBar(const SnackBar(content: Text('Laporan tersimpan.')));
      }
    } catch (_) {
      layar.showSnackBar(
          const SnackBar(content: Text('Gagal membuat laporan.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final kelas = {for (final j in widget.jurnal) j.kelas}.toList()..sort();
    final jumlah =
        saringJurnal(widget.jurnal, _periode.start, _periode.end, _kelas)
            .length;
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan jurnal')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _isian(_nama, 'Nama guru di laporan'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.date_range),
            title: Text('${tanggalPendek(_periode.start)} - '
                '${tanggalPendek(_periode.end)}'),
            subtitle: const Text('Ketuk untuk mengganti periode'),
            onTap: () async {
              final p = await showDateRangePicker(
                context: context,
                initialDateRange: _periode,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (p != null && mounted) setState(() => _periode = p);
            },
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final k in <String?>[null, ...kelas])
                ChoiceChip(
                  label: Text(k ?? 'Semua kelas'),
                  selected: _kelas == k,
                  onSelected: (_) => setState(() => _kelas = k),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text('$jumlah jurnal akan dimasukkan.'),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: jumlah == 0 ? null : () => _buat(true),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Simpan PDF'),
          ),
          OutlinedButton.icon(
            onPressed: jumlah == 0 ? null : () => _buat(false),
            icon: const Icon(Icons.table_chart_outlined),
            label: const Text('Simpan Excel'),
          ),
        ],
      ),
    );
  }
}
