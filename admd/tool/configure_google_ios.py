"""Copy Google OAuth settings from FlutterFire's refreshed plist into Info.plist.

Run after enabling Google in Firebase Auth and rerunning flutterfire configure.
"""

import plistlib
from pathlib import Path

runner = Path(__file__).resolve().parents[1] / "ios" / "Runner"
with (runner / "GoogleService-Info.plist").open("rb") as source:
    google = plistlib.load(source)

required = ("CLIENT_ID", "REVERSED_CLIENT_ID")
if any(not google.get(key) for key in required):
    raise SystemExit(
        "Google OAuth IDs are missing. Enable Google in Firebase Authentication, "
        "then rerun flutterfire configure --project=admdlab6vv --platforms=ios."
    )

path = runner / "Info.plist"
with path.open("rb") as source:
    info = plistlib.load(source)
info["GIDClientID"] = google["CLIENT_ID"]
url_types = info.setdefault("CFBundleURLTypes", [])
google_entry = next(
    (entry for entry in url_types if entry.get("CFBundleURLName") == "google-sign-in"),
    None,
)
if google_entry is None:
    google_entry = {"CFBundleURLName": "google-sign-in", "CFBundleTypeRole": "Editor"}
    url_types.append(google_entry)
google_entry["CFBundleURLSchemes"] = [google["REVERSED_CLIENT_ID"]]
with path.open("wb") as destination:
    plistlib.dump(info, destination, sort_keys=False)
print("Google iOS client ID and callback URL scheme configured.")
