import 'dart:io';

import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import 'pengaturan.dart';

enum HasilKunci { berhasil, gagal, tidakAdaKunci }

/// Memakai PIN, pola, atau sidik jari milik HP.
Future<HasilKunci> verifikasiPemilik(String alasan) async {
  try {
    final ya = await LocalAuthentication().authenticate(
      localizedReason: alasan,
      persistAcrossBackgrounding: true,
    );
    return ya ? HasilKunci.berhasil : HasilKunci.gagal;
  } on LocalAuthException catch (e) {
    // Windows melaporkan Windows Hello yang belum diatur dengan kode lain.
    return e.code == LocalAuthExceptionCode.noCredentialsSet ||
            (Platform.isWindows &&
                (e.code == LocalAuthExceptionCode.noBiometricHardware ||
                    e.code == LocalAuthExceptionCode.noBiometricsEnrolled))
        ? HasilKunci.tidakAdaKunci
        : HasilKunci.gagal;
  } catch (_) {
    return HasilKunci.gagal;
  }
}

/// Menutupi seluruh aplikasi sampai pemilik HP terverifikasi. Terkunci lagi
/// bila aplikasi ditinggalkan lebih dari 30 detik.
class KunciAplikasi extends StatefulWidget {
  const KunciAplikasi(
      {super.key, required this.pengaturan, required this.child});

  final Pengaturan pengaturan;
  final Widget child;

  @override
  State<KunciAplikasi> createState() => _KunciAplikasiState();
}

class _KunciAplikasiState extends State<KunciAplikasi> {
  late bool _terkunci = widget.pengaturan.kunci;
  DateTime? _ditinggal;
  bool _memeriksa = false;
  late final AppLifecycleListener _pendengar;

  @override
  void initState() {
    super.initState();
    _pendengar = AppLifecycleListener(
      onHide: () => _ditinggal = DateTime.now(),
      onShow: () {
        final t = _ditinggal;
        _ditinggal = null;
        if (widget.pengaturan.kunci &&
            !_terkunci &&
            t != null &&
            DateTime.now().difference(t).inSeconds > 30) {
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() => _terkunci = true);
          _buka();
        }
      },
    );
    if (_terkunci) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _buka());
    }
  }

  @override
  void dispose() {
    _pendengar.dispose();
    super.dispose();
  }

  Future<void> _buka() async {
    if (_memeriksa || !mounted) return;
    _memeriksa = true;
    final hasil = await verifikasiPemilik('Buka PaDayFlow');
    _memeriksa = false;
    // Bila kunci HP sudah dihapus, jangan sampai data terkunci selamanya.
    if (hasil != HasilKunci.gagal && mounted) {
      setState(() => _terkunci = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Tetap hidup agar isian yang belum disimpan tidak hilang.
        Offstage(offstage: _terkunci, child: widget.child),
        if (_terkunci)
          Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, size: 64),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _buka,
                    child: const Text('Buka kunci'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
