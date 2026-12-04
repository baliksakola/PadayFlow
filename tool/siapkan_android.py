"""Menyesuaikan folder android/ buatan `flutter create` (dijalankan di CI)."""
import pathlib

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
    <application''')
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

with open('android/app/build.gradle.kts', 'a') as f:
    f.write('''
android {
    compileSdk = 37
    compileOptions { isCoreLibraryDesugaringEnabled = true }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
''')
