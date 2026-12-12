import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'catatan.dart';
import 'kegiatan.dart';
import 'mengajar.dart';
import 'pekerjaan.dart';
import 'pengaturan.dart';

class RencanaNotif {
  RencanaNotif(this.saat, this.judul, this.isi);

  final DateTime saat;
  final String judul;
  final String isi;
}

String _duaAngka(int n) => n.toString().padLeft(2, '0');

/// Semua notifikasi yang seharusnya terjadwal, terdekat dulu. Android membatasi
/// jumlah alarm, jadi hanya sejumlah kejadian ke depan yang dijadwalkan.
List<RencanaNotif> susunNotifikasi(
  List<Kegiatan> kegiatan,
  List<Pekerjaan> pekerjaan,
  DateTime? cadangan,
  DateTime sekarang, {
  int batas = 200,
}) {
  final hasil = <RencanaNotif>[];
  for (final k in kegiatan) {
    if (k.ingatMenit == null) continue;
    final jumlah = switch (k.ulang) {
      Ulang.tidak => 1,
      Ulang.harian => 30,
      Ulang.mingguan => 12,
      Ulang.bulanan => 12,
    };
    final kejadian = k
        .kejadian(sekarang)
        .where((w) => k.ingatPada(w)!.isAfter(sekarang))
        .take(jumlah);
    for (final w in kejadian) {
      hasil.add(RencanaNotif(
        k.ingatPada(w)!,
        k.judul,
        [
          '${_duaAngka(w.hour)}:${_duaAngka(w.minute)}',
          k.tempat,
        ].where((t) => t.isNotEmpty).join(' • '),
      ));
    }
  }
  for (final p in pekerjaan) {
    final t = p.tenggat;
    if (t == null || !p.ingat || p.status == Status.selesai) continue;
    for (final (mundur, kapan) in [(1, 'besok'), (0, 'hari ini')]) {
      final saat = DateTime(t.year, t.month, t.day - mundur, 7);
      if (saat.isAfter(sekarang)) {
        hasil.add(RencanaNotif(saat, 'Tenggat $kapan: ${p.judul}',
            'Prioritas ${p.prioritas.label}'));
      }
    }
  }
  if (cadangan != null) {
    // Bila sudah lewat, ingatkan pukul 19.00 berikutnya.
    var saat = cadangan;
    if (!saat.isAfter(sekarang)) {
      saat = DateTime(sekarang.year, sekarang.month, sekarang.day, 19);
      if (!saat.isAfter(sekarang)) {
        saat = DateTime(sekarang.year, sekarang.month, sekarang.day + 1, 19);
      }
    }
    hasil.add(RencanaNotif(saat, 'Cadangkan data PaDayFlow',
        'Buka aplikasi lalu pilih Cadangkan ke file.'));
  }
  hasil.sort((a, b) => a.saat.compareTo(b.saat));
  return hasil.take(batas).toList();
}

class Pengingat {
  Pengingat({
    required this.kegiatan,
    required this.pekerjaan,
    required this.catatan,
    required this.pengaturan,
    required this.mengajar,
  });

  final SimpananMengajar mengajar;

  final SimpananKegiatan kegiatan;
  final SimpananPekerjaan pekerjaan;
  final SimpananCatatan catatan;
  final Pengaturan pengaturan;

  final _notif = FlutterLocalNotificationsPlugin();
  bool _siap = false;
  Future<void> _antrean = Future.value();

  /// Menyusun ulang semua jadwal dari data tersimpan. Mengembalikan pesan untuk
  /// pengguna bila ada kendala.
  Future<String?> sinkron() {
    final tugas = _antrean.then((_) => _sinkron()).catchError(
        (Object _) => 'Pengingat gagal diatur.' as String?);
    _antrean = tugas.then((_) {});
    return tugas;
  }

  Future<String?> _sinkron() async {
    if (Platform.isWindows) return null; // pengingat hanya di HP
    if (!_siap) {
      await _notif.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notif'),
          // Izin iPhone baru diminta saat ada pengingat yang perlu dijadwalkan.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _siap = true;
    }
    final daftarKegiatan = await kegiatan.muat();
    final daftarPekerjaan = await pekerjaan.muat();
    final adaData = daftarKegiatan.isNotEmpty ||
        daftarPekerjaan.isNotEmpty ||
        (await catatan.muat()).isNotEmpty ||
        (await mengajar.jurnal.muat()).isNotEmpty;
    final rencana = susunNotifikasi(
      daftarKegiatan,
      daftarPekerjaan,
      adaData ? pengaturan.jatuhTempoCadangan : null,
      DateTime.now(),
      // iPhone hanya menyimpan 64 notifikasi terjadwal.
      batas: Platform.isIOS ? 64 : 200,
    );

    await _notif.cancelAllPendingNotifications();
    if (rencana.isEmpty) return null;
    final android = _notif.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final ios = _notif.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (await android?.requestNotificationsPermission() == false ||
        await ios?.requestPermissions(alert: true, sound: true) == false) {
      return 'Izin notifikasi ditolak. Aktifkan di Pengaturan HP.';
    }

    var mode = AndroidScheduleMode.exactAllowWhileIdle;
    // Id berbeda tiap sinkron agar tidak menimpa notifikasi yang masih tampil.
    var id = DateTime.now().millisecondsSinceEpoch % 1000000 * 1000;
    for (final r in rencana) {
      id++;
      Future<void> jadwalkan() => _notif.zonedSchedule(
            id: id,
            title: r.judul,
            body: r.isi,
            // Saat yang sama dalam UTC; tidak perlu zona waktu HP.
            scheduledDate: tz.TZDateTime.from(r.saat, tz.UTC),
            notificationDetails: const NotificationDetails(
              android: AndroidNotificationDetails(
                'kegiatan',
                'Pengingat',
                importance: Importance.high,
                priority: Priority.high,
              ),
              iOS: DarwinNotificationDetails(),
            ),
            androidScheduleMode: mode,
          );
      try {
        await jadwalkan();
      } on PlatformException {
        mode = AndroidScheduleMode.inexactAllowWhileIdle;
        await jadwalkan();
      }
    }
    return mode == AndroidScheduleMode.inexactAllowWhileIdle
        ? 'Pengingat bisa terlambat beberapa menit.'
        : null;
  }
}
