#!/usr/bin/env python3
"""Make android/app/build.gradle.kts read android/key.properties for release.

Idempotent. If key.properties is missing, release builds keep the debug key
(fine for CI checks; NOT for distribution).
"""
import pathlib
import sys

gradle = pathlib.Path("android/app/build.gradle.kts")
if not gradle.exists():
    print("android/app/build.gradle.kts not found - skipping signing patch "
          "(see README: Android signing).")
    sys.exit(0)

text = gradle.read_text()
if "keystoreProperties" in text:
    print("signing already patched")
    sys.exit(0)

imports = "import java.io.FileInputStream\nimport java.util.Properties\n\n"
block = '''    val keystoreProperties = Properties()
    val keystorePropertiesFile = rootProject.file("key.properties")
    if (keystorePropertiesFile.exists()) {
        keystoreProperties.load(FileInputStream(keystorePropertiesFile))
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

'''
if "buildTypes {" not in text or 'signingConfigs.getByName("debug")' not in text:
    print("Unexpected build.gradle.kts layout - patch signing manually (see README).")
    sys.exit(0)

text = text.replace("buildTypes {", block + "    buildTypes {", 1)
text = text.replace(
    'signingConfig = signingConfigs.getByName("debug")',
    'signingConfig = if (keystorePropertiesFile.exists()) '
    'signingConfigs.getByName("release") else signingConfigs.getByName("debug")',
    1,
)
gradle.write_text(imports + text)
print("patched release signing")
