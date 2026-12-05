#!/usr/bin/env python3
"""Force a minimum compileSdk on every Android plugin module.

Why: pub.dev plugins are often compiled against an older Android API than the
androidx libraries pulled in next to them (e.g. flutter_plugin_android_lifecycle
now needs API 36), which fails with "checkReleaseAarMetadata". Raising
compileSdk for plugin modules is safe: it only unlocks newer APIs, it does not
change targetSdk or runtime behaviour.

Idempotent. Edits android/build.gradle.kts (or android/build.gradle).
"""
import pathlib
import sys

MIN_SDK = 36
MARKER = "nocturne-compilesdk"

KTS = f'''// {MARKER}: raise compileSdk of plugin modules (see scripts/patch_android_compilesdk.py)
subprojects {{
    afterEvaluate {{
        if (project.plugins.hasPlugin("com.android.library")) {{
            project.extensions.configure<com.android.build.gradle.LibraryExtension> {{
                if ((compileSdk ?: 0) < {MIN_SDK}) {{
                    compileSdk = {MIN_SDK}
                }}
            }}
        }}
    }}
}}

'''

GROOVY = f'''// {MARKER}: raise compileSdk of plugin modules (see scripts/patch_android_compilesdk.py)
subprojects {{
    afterEvaluate {{ p ->
        if (p.plugins.hasPlugin("com.android.library")) {{
            p.android {{
                if ((compileSdkVersion ?: "").replace("android-", "").isInteger() &&
                        compileSdkVersion.replace("android-", "").toInteger() < {MIN_SDK}) {{
                    compileSdkVersion {MIN_SDK}
                }}
            }}
        }}
    }}
}}

'''


def patch(path: pathlib.Path, snippet: str) -> bool:
    text = path.read_text()
    if MARKER in text:
        print(f"{path}: already patched")
        return True
    # Must be registered BEFORE `project.evaluationDependsOn(":app")` runs,
    # otherwise Gradle reports "project already evaluated".
    anchor = "subprojects {"
    i = text.find(anchor)
    if i < 0:
        print(f"{path}: no 'subprojects {{' block found - add the snippet manually:\n{snippet}")
        return False
    path.write_text(text[:i] + snippet + text[i:])
    print(f"{path}: compileSdk >= {MIN_SDK} enforced for plugins")
    return True


kts = pathlib.Path("android/build.gradle.kts")
groovy = pathlib.Path("android/build.gradle")
if kts.exists():
    patch(kts, KTS)
elif groovy.exists():
    patch(groovy, GROOVY)
else:
    print("android/build.gradle(.kts) not found - skipping")
