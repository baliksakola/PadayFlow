import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'lampiran.dart';

/// Tombol dan daftar lampiran di formulir. [isian] menerima hasil dikte.
class BagianLampiran extends StatefulWidget {
  const BagianLampiran({
    super.key,
    required this.lampiran,
    required this.ubah,
    required this.isian,
  });

  final List<Lampiran> lampiran;
  final ValueChanged<List<Lampiran>> ubah;
  final TextEditingController isian;

  @override
  State<BagianLampiran> createState() => _BagianLampiranState();
}

class _BagianLampiranState extends State<BagianLampiran> {
  final _pemutar = AudioPlayer();
  String? _diputar;

  @override
  void initState() {
    super.initState();
    _pemutar.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _diputar = null);
    });
  }

  @override
  void dispose() {
    _pemutar.dispose();
    super.dispose();
  }

  void _pesan(String teks) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(teks)));

  Future<void> _tambah(
      String sumber, String nama, JenisLampiran jenis) async {
    try {
      final l = await Lampiran.salin(File(sumber), nama, jenis);
      if (mounted) widget.ubah([...widget.lampiran, l]);
    } on FileSystemException catch (e) {
      if (mounted) _pesan(e.message);
    }
  }

  Future<void> _foto(ImageSource dari) async {
    try {
      final f = await ImagePicker()
          .pickImage(source: dari, maxWidth: 1600, imageQuality: 75);
      if (f != null) await _tambah(f.path, f.name, JenisLampiran.foto);
    } catch (_) {
      if (mounted) _pesan('Foto tidak bisa diambil.');
    }
  }

  Future<void> _berkas() async {
    try {
      final f = await FilePicker.pickFile();
      final jalur = f?.path;
      if (f == null) return;
      if (jalur == null) {
        _pesan('File ini tidak bisa dibaca.');
        return;
      }
      await _tambah(jalur, f.name, JenisLampiran.berkas);
    } catch (_) {
      if (mounted) _pesan('File tidak bisa dilampirkan.');
    }
  }

  Future<void> _rekam() async {
    await _pemutar.stop();
    if (!mounted) return;
    setState(() => _diputar = null);
    final jalur = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _DialogRekam(),
    );
    if (jalur == null || !mounted) return;
    final s = DateTime.now();
    String dua(int n) => n.toString().padLeft(2, '0');
    await _tambah(
        jalur,
        'Rekaman ${dua(s.day)}-${dua(s.month)} ${dua(s.hour)}.${dua(s.minute)}.m4a',
        JenisLampiran.suara);
    try {
      await File(jalur).delete();
    } catch (_) {}
  }

  Future<void> _dikte() async {
    final teks = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _DialogDikte(),
    );
    if (teks == null || teks.isEmpty) return;
    final c = widget.isian;
    c.text = c.text.isEmpty ? teks : '${c.text.trimRight()} $teks';
  }

  Future<void> _buka(Lampiran l) async {
    if (!await l.lokasi.exists()) {
      if (mounted) _pesan('File lampiran tidak ditemukan.');
      return;
    }
    if (!mounted) return;
    try {
      switch (l.jenis) {
        case JenisLampiran.foto:
          await showDialog<void>(
            context: context,
            builder: (_) => Dialog(
              child: InteractiveViewer(child: Image.file(l.lokasi)),
            ),
          );
        case JenisLampiran.suara:
          if (_diputar == l.berkas) {
            await _pemutar.stop();
            if (mounted) setState(() => _diputar = null);
          } else {
            setState(() => _diputar = l.berkas);
            await _pemutar.play(DeviceFileSource(l.lokasi.path));
          }
        case JenisLampiran.berkas:
          final tujuan = await FilePicker.saveFile(
              fileName: l.nama, bytes: await l.lokasi.readAsBytes());
          if (tujuan != null && mounted) _pesan('Salinan tersimpan.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _diputar = null);
        _pesan('Lampiran tidak bisa dibuka.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget tombol(IconData ikon, String label, VoidCallback aksi) =>
        ActionChip(avatar: Icon(ikon), label: Text(label), onPressed: aksi);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        const Text('Lampiran dan suara'),
        Wrap(
          spacing: 8,
          children: [
            if (!Platform.isWindows)
              tombol(Icons.photo_camera, 'Kamera',
                  () => _foto(ImageSource.camera)),
            tombol(Icons.photo, 'Galeri', () => _foto(ImageSource.gallery)),
            tombol(Icons.attach_file, 'File', _berkas),
            tombol(Icons.mic, 'Rekam', _rekam),
            if (!Platform.isWindows)
              tombol(Icons.keyboard_voice, 'Bicara jadi tulisan', _dikte),
          ],
        ),
        if (Platform.isWindows)
          const Text('Untuk dikte di laptop: klik isian, lalu tekan '
              'tombol Windows + H.'),
        for (final l in widget.lampiran)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: switch (l.jenis) {
              JenisLampiran.foto => Image.file(
                  l.lokasi,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                  cacheWidth: 144,
                  errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
                ),
              JenisLampiran.suara => Icon(_diputar == l.berkas
                  ? Icons.stop_circle
                  : Icons.play_circle),
              JenisLampiran.berkas => const Icon(Icons.insert_drive_file),
            },
            title: Text(l.nama),
            subtitle: l.jenis == JenisLampiran.berkas
                ? const Text('Ketuk untuk menyimpan salinan')
                : null,
            onTap: () => _buka(l),
            trailing: IconButton(
              tooltip: 'Hapus lampiran',
              icon: const Icon(Icons.close),
              onPressed: () => widget.ubah([
                for (final x in widget.lampiran)
                  if (x.berkas != l.berkas) x,
              ]),
            ),
          ),
      ],
    );
  }
}

class _DialogRekam extends StatefulWidget {
  const _DialogRekam();

  @override
  State<_DialogRekam> createState() => _DialogRekamState();
}

class _DialogRekamState extends State<_DialogRekam> {
  final _perekam = AudioRecorder();
  String _status = 'Menyiapkan mikrofon...';
  bool _merekam = false;

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  Future<void> _mulai() async {
    try {
      if (!await _perekam.hasPermission()) {
        if (mounted) setState(() => _status = 'Izin mikrofon ditolak.');
        return;
      }
      if (!mounted) return;
      final jalur = '${Directory.systemTemp.path}/rekaman_'
          '${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _perekam.start(const RecordConfig(), path: jalur);
      if (mounted) {
        setState(() {
          _merekam = true;
          _status = 'Sedang merekam...';
        });
      }
    } catch (_) {
      if (mounted) setState(() => _status = 'Tidak bisa merekam.');
    }
  }

  @override
  void dispose() {
    _perekam.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text('Rekam suara'),
        content: Text(_status),
        actions: [
          TextButton(
            onPressed: () async {
              if (_merekam) await _perekam.cancel();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Batal'),
          ),
          if (_merekam)
            FilledButton(
              onPressed: () async {
                final jalur = await _perekam.stop();
                if (context.mounted) Navigator.pop(context, jalur);
              },
              child: const Text('Selesai'),
            ),
        ],
      ),
    );
  }
}

class _DialogDikte extends StatefulWidget {
  const _DialogDikte();

  @override
  State<_DialogDikte> createState() => _DialogDikteState();
}

class _DialogDikteState extends State<_DialogDikte> {
  final _suara = SpeechToText();
  String _tetap = '';
  String _sementara = '';
  String _status = 'Menyiapkan...';
  bool _siap = false;
  bool _mendengar = false;

  String get _gabungan =>
      [_tetap, _sementara].where((t) => t.isNotEmpty).join(' ');

  @override
  void initState() {
    super.initState();
    _siapkan();
  }

  Future<void> _siapkan() async {
    try {
      _siap = await _suara.initialize(
        onStatus: (s) {
          if (mounted) setState(() => _mendengar = s == 'listening');
        },
        onError: (_) {
          if (mounted) {
            setState(() {
              _mendengar = false;
              _status = 'Suara tidak tertangkap. Ketuk Bicara lagi.';
            });
          }
        },
      );
    } catch (_) {
      _siap = false;
    }
    if (!mounted) return;
    if (!_siap) {
      setState(() => _status =
          'Pengenal suara tidak tersedia atau izin mikrofon ditolak.');
      return;
    }
    await _dengar();
  }

  Future<void> _dengar() async {
    // Simpan hasil sebelumnya agar tidak tertimpa sesi baru.
    setState(() {
      _tetap = _gabungan;
      _sementara = '';
      _status = 'Silakan bicara.';
    });
    try {
      await _suara.listen(
        onResult: (r) {
          if (mounted) setState(() => _sementara = r.recognizedWords);
        },
        listenOptions: SpeechListenOptions(
          localeId: 'id_ID',
          listenMode: ListenMode.dictation,
        ),
      );
    } catch (_) {
      if (mounted) setState(() => _status = 'Tidak bisa mendengarkan.');
    }
  }

  @override
  void dispose() {
    _suara.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Bicara jadi tulisan'),
      content: SingleChildScrollView(
        child: Text(_gabungan.isEmpty ? _status : _gabungan),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        if (_siap && !_mendengar)
          TextButton(onPressed: _dengar, child: const Text('Bicara lagi')),
        FilledButton(
          onPressed: _gabungan.isEmpty
              ? null
              : () => Navigator.pop(context, _gabungan),
          child: const Text('Masukkan'),
        ),
      ],
    );
  }
}
