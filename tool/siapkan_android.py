"""Menyesuaikan folder android/ buatan `flutter create` (dijalankan di CI)."""
import pathlib
import re

def ganti(berkas, lama, baru):
    p = pathlib.Path(berkas)
    s = p.read_text()
    if lama not in s:
        raise SystemExit(f'{berkas}: "{lama}" tidak ditemukan')
    p.write_text(s.replace(lama, baru, 1))

manifest = 'android/app/src/main/AndroidManifest.xml'
ganti(manifest, 'android:label="padayflow"', 'android:label="PaDayFlow"')
ganti(manifest, '<application', '''<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" android:maxSdkVersion="32"/>
    <uses-permission android:name="android.permission.USE_EXACT_ALARM"/>
    <uses-permission android:name="android.permission.USE_BIOMETRIC"/>
    <uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <uses-permission android:name="android.permission.INTERNET"/>
    <application''')
ganti(manifest, '<queries>', '''<queries>
        <intent>
            <action android:name="android.speech.RecognitionService"/>
        </intent>''')
paket = 'com.dexterous.flutterlocalnotifications'
ganti(manifest, '</application>', f'''    <receiver android:exported="false" android:name="{paket}.ScheduledNotificationReceiver"/>
        <receiver android:exported="false" android:name="{paket}.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
    </application>''')

# Kunci aplikasi (local_auth) butuh FragmentActivity dan tema AppCompat.
utama = 'android/app/src/main/kotlin/id/paday/padayflow/MainActivity.kt'
ganti(utama, 'import io.flutter.embedding.android.FlutterActivity',
      'import io.flutter.embedding.android.FlutterFragmentActivity')
ganti(utama, 'FlutterActivity()', 'FlutterFragmentActivity()')
for folder in ('values', 'values-night'):
    gaya = pathlib.Path(f'android/app/src/main/res/{folder}/styles.xml')
    baru, n = re.subn(r'(name="LaunchTheme" parent=")[^"]+',
                      r'\1Theme.AppCompat.DayNight.NoActionBar', gaya.read_text())
    if n != 1:
        raise SystemExit(f'{gaya}: LaunchTheme tidak ditemukan')
    gaya.write_text(baru)

with open('android/app/build.gradle.kts', 'a') as f:
    f.write('''
android {
    compileSdk = 37
    compileOptions { isCoreLibraryDesugaringEnabled = true }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("androidx.appcompat:appcompat:1.7.0")
}
''')

# Android Lint crash saat memeriksa pustaka pihak ketiga (bug di lint), jadi
# pemeriksaan lintVital saat build rilis dimatikan.
with open('android/build.gradle.kts', 'a') as f:
    f.write('''
subprojects {
    tasks.configureEach {
        if (name.startsWith("lintVital")) enabled = false
    }
}
''')
