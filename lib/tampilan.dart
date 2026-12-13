import 'package:flutter/material.dart';

import 'kegiatan.dart';
import 'pekerjaan.dart';

/// Warna penanda, sama dengan linimasa di Beranda.
const oranye = Color(0xFFEF6C00);
const hijauKegiatan = Color(0xFF00897B);

/// Mengelompokkan [semua] tanpa mengubah urutannya.
List<(String, List<T>)> kelompokkan<T>(
    Iterable<T> semua, String Function(T) nama) {
  final hasil = <String, List<T>>{};
  for (final x in semua) {
    hasil.putIfAbsent(nama(x), () => []).add(x);
  }
  return [for (final e in hasil.entries) (e.key, e.value)];
}

String kelompokKegiatan(Kegiatan k, DateTime sekarang) {
  final w = k.berikutnya(sekarang);
  if (w.isBefore(sekarang)) return 'Sudah lewat';
  bool sebelum(int hari) => w.isBefore(
      DateTime(sekarang.year, sekarang.month, sekarang.day + hari));
  if (sebelum(1)) return 'Hari ini';
  if (sebelum(2)) return 'Besok';
  return sebelum(8) ? '7 hari ke depan' : 'Nanti';
}

String kelompokPekerjaan(Pekerjaan p, DateTime sekarang) {
  if (p.status == Status.selesai) return 'Selesai';
  if (p.terlambat(sekarang)) return 'Terlambat';
  final t = p.tenggat;
  if (t == null) return 'Tanpa tenggat';
  final batas = DateTime(sekarang.year, sekarang.month, sekarang.day + 8);
  return t.isBefore(batas) ? '7 hari ke depan' : 'Nanti';
}

class JudulBagian extends StatelessWidget {
  const JudulBagian(this.teks, {super.key});

  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 4),
        child: Text(teks, style: Theme.of(context).textTheme.titleMedium),
      );
}

/// Kartu satu baris dengan garis warna di kiri.
class KartuBaris extends StatelessWidget {
  const KartuBaris({
    super.key,
    required this.warna,
    required this.judul,
    this.rincian,
    this.depan,
    this.belakang,
    this.ketuk,
  });

  final Color warna;
  final Widget judul;
  final Widget? rincian;
  final Widget? depan;
  final Widget? belakang;
  final VoidCallback? ketuk;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: DecoratedBox(
          decoration: BoxDecoration(
              border: Border(left: BorderSide(color: warna, width: 5))),
          child: ListTile(
            leading: depan,
            title: judul,
            subtitle: rincian,
            trailing: belakang,
            onTap: ketuk,
          ),
        ),
      );
}

/// Kotak kecil berisi dua baris, misalnya tanggal dan bulan.
class Lencana extends StatelessWidget {
  const Lencana(this.atas, this.bawah, {super.key, this.warna = oranye});

  final String atas;
  final String bawah;
  final Color warna;

  @override
  Widget build(BuildContext context) => Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: warna.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(atas,
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: warna)),
              Text(bawah, style: TextStyle(fontSize: 11, color: warna)),
            ],
          ),
        ),
      );
}
