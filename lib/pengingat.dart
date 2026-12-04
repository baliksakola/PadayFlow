import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'kegiatan.dart';

class Pengingat {
  final _notif = FlutterLocalNotificationsPlugin();
  bool _siap = false;

  Future<void> _siapkan() async {
    if (_siap) return;
    await _notif.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notif'),
      ),
    );
    _siap = true;
  }

  Future<void> batalkan(int id) async {
    await _siapkan();
    await _notif.cancel(id: id);
  }

  /// Mengembalikan pesan untuk pengguna bila pengingat tidak bisa dipasang.
  Future<String?> pasang(Kegiatan k) async {
    await batalkan(k.id);
    final saat = k.waktuIngat;
    if (saat == null) return null;
    if (!saat.isAfter(DateTime.now())) {
      return 'Waktu pengingat sudah lewat, jadi tidak dipasang.';
    }
    final android = _notif.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (await android?.requestNotificationsPermission() == false) {
      return 'Izin notifikasi ditolak. Aktifkan di Pengaturan HP.';
    }

    Future<void> jadwalkan(AndroidScheduleMode mode) => _notif.zonedSchedule(
          id: k.id,
          title: k.judul,
          body: [
            '${k.waktu.hour.toString().padLeft(2, '0')}:'
                '${k.waktu.minute.toString().padLeft(2, '0')}',
            k.tempat,
          ].where((t) => t.isNotEmpty).join(' • '),
          // Saat yang sama dalam UTC; tidak perlu mengetahui zona waktu HP.
          scheduledDate: tz.TZDateTime.from(saat, tz.UTC),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'kegiatan',
              'Pengingat kegiatan',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: mode,
        );

    try {
      await jadwalkan(AndroidScheduleMode.exactAllowWhileIdle);
    } on PlatformException {
      await jadwalkan(AndroidScheduleMode.inexactAllowWhileIdle);
      return 'Pengingat dipasang, tetapi bisa terlambat beberapa menit.';
    }
    return null;
  }
}
