"""Menyesuaikan folder ios/ buatan `flutter create` (dijalankan di CI, macOS)."""
import pathlib
import plistlib
import subprocess

plist = pathlib.Path('ios/Runner/Info.plist')
data = plistlib.loads(plist.read_bytes())
data.update({
    'CFBundleDisplayName': 'PaDayFlow',
    'NSFaceIDUsageDescription': 'Face ID dipakai untuk membuka PaDayFlow.',
    'NSCameraUsageDescription': 'Kamera dipakai untuk melampirkan foto.',
    'NSPhotoLibraryUsageDescription': 'Galeri dipakai untuk melampirkan foto.',
    'NSMicrophoneUsageDescription': 'Mikrofon dipakai untuk rekaman dan dikte.',
    'NSSpeechRecognitionUsageDescription': 'Dipakai untuk mengubah ucapan jadi tulisan.',
})
plist.write_bytes(plistlib.dumps(data))

# Agar notifikasi tetap muncul saat aplikasi sedang dibuka.
delegate = pathlib.Path('ios/Runner/AppDelegate.swift')
code = delegate.read_text()
tanda = 'return super.application('
if tanda not in code:
    raise SystemExit(f'{delegate}: "{tanda}" tidak ditemukan')
code = code.replace(
    tanda,
    'UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate\n    ' + tanda,
    1)
delegate.write_text('import UserNotifications\n' + code)

# Ikon: setiap ukuran bawaan diganti dengan ikon PaDayFlow berukuran sama.
ikon = list(pathlib.Path('ios/Runner/Assets.xcassets/AppIcon.appiconset').glob('*.png'))
if not ikon:
    raise SystemExit('Ikon bawaan iOS tidak ditemukan')
for berkas in ikon:
    lebar = int.from_bytes(berkas.read_bytes()[16:20], 'big')
    subprocess.run(['sips', '-z', str(lebar), str(lebar), 'ios_res/ikon.png',
                    '--out', str(berkas)], check=True, stdout=subprocess.DEVNULL)
