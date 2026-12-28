import { readFileSync, writeFileSync } from 'node:fs';

const gradlePath = 'android/app/build.gradle.kts';
const manifestPath = 'android/app/src/main/AndroidManifest.xml';
let gradle = readFileSync(gradlePath, 'utf8');
let manifest = readFileSync(manifestPath, 'utf8');

function add(text, marker, anchor, make) {
  if (text.includes(marker)) return text;
  const found = text.match(anchor);
  if (!found) throw new Error(`Could not find ${anchor}. Nothing was changed.`);
  return text.replace(anchor, make);
}

gradle = add(gradle, 'isCoreLibraryDesugaringEnabled', /compileOptions\s*\{/,
  (m) => `${m}\n        isCoreLibraryDesugaringEnabled = true`);
if (!gradle.includes('desugar_jdk_libs'))
  gradle += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n';
if (!gradle.includes('key.properties')) {
  gradle = 'import java.util.Properties\n\nval keyProps = Properties().apply {\n' +
    '    val f = rootProject.file("key.properties")\n' +
    '    if (f.exists()) f.inputStream().use { load(it) }\n}\n\n' + gradle;
  gradle = add(gradle, 'create("release")', /buildTypes\s*\{/, (m) =>
    'signingConfigs {\n        create("release") {\n' +
    '            keyAlias = keyProps.getProperty("keyAlias")\n' +
    '            keyPassword = keyProps.getProperty("keyPassword")\n' +
    '            storePassword = keyProps.getProperty("storePassword")\n' +
    '            storeFile = keyProps.getProperty("storeFile")?.let { file(it) }\n' +
    `        }\n    }\n\n    ${m}`);
  gradle = add(gradle, 'getByName("release")', /signingConfigs\.getByName\("debug"\)/,
    () => 'signingConfigs.getByName("release")');
}

for (const name of ['INTERNET', 'POST_NOTIFICATIONS', 'RECEIVE_BOOT_COMPLETED'])
  manifest = add(manifest, `permission.${name}"`, /<application/,
    (m) => `<uses-permission android:name="android.permission.${name}"/>\n    ${m}`);
const prefix = 'com.dexterous.flutterlocalnotifications.';
manifest = add(manifest, 'ScheduledNotificationReceiver', /<\/application>/, (m) =>
  `    <receiver android:exported="false" android:name="${prefix}ScheduledNotificationReceiver"/>\n` +
  `        <receiver android:exported="false" android:name="${prefix}ScheduledNotificationBootReceiver">\n` +
  '            <intent-filter>\n' +
  '                <action android:name="android.intent.action.BOOT_COMPLETED"/>\n' +
  '                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>\n' +
  `            </intent-filter>\n        </receiver>\n    ${m}`);
manifest = manifest.replace(/android:label="[^"]*"/, 'android:label="Subscript AI"');

writeFileSync(gradlePath, gradle);
writeFileSync(manifestPath, manifest);
console.log('Android files updated.');
