#!/usr/bin/env python3
"""Add background audio + display name to ios/Runner/Info.plist. Idempotent."""
import pathlib
import re
import sys

plist = pathlib.Path("ios/Runner/Info.plist")
if not plist.exists():
    print("ios/Runner/Info.plist not found - skipping")
    sys.exit(0)

t = plist.read_text()

if "UIBackgroundModes" not in t:
    extra = (
        "\t<key>UIBackgroundModes</key>\n\t<array>\n\t\t<string>audio</string>\n\t</array>\n"
    )
    t = t.replace("</dict>\n</plist>", extra + "</dict>\n</plist>")

if "ITSAppUsesNonExemptEncryption" not in t:
    t = t.replace(
        "</dict>\n</plist>",
        "\t<key>ITSAppUsesNonExemptEncryption</key>\n\t<false/>\n</dict>\n</plist>",
    )

t = re.sub(
    r"(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)",
    r"\1Nocturne\2",
    t,
)
plist.write_text(t)
print("Info.plist patched")
