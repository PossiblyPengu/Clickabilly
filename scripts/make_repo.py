"""Writes the AltStore-format repo file that FlareStore reads. Run by the Build IPA workflow."""
import datetime, json, os, plistlib, sys, zipfile

ipa, out = sys.argv[1:3]
github = os.environ["GITHUB_REPOSITORY"]
info = plistlib.loads(zipfile.ZipFile(ipa).read("Payload/RetroPlayer.app/Info.plist"))
version = info["CFBundleShortVersionString"]
raw = f"https://raw.githubusercontent.com/{github}/{os.environ['GITHUB_SHA']}"
icon = f"{raw}/RetroPlayer/App/Assets.xcassets/AppIcon.appiconset/icon.png"
release = {
    "version": version,
    "buildVersion": info["CFBundleVersion"],
    "date": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "localizedDescription": os.environ.get("NOTES") or "New test build.",
    "downloadURL": f"https://github.com/{github}/releases/download/v{version}/RetroPlayer.ipa",
    "size": os.path.getsize(ipa),
    "minOSVersion": info["MinimumOSVersion"],
}
app = {
    "name": info["CFBundleDisplayName"],
    "bundleIdentifier": info["CFBundleIdentifier"],
    "developerName": github.split("/")[0],
    "subtitle": "An old-school music player for Spotify",
    "localizedDescription": "Control Spotify with a scroll wheel, like an old MP3 player. "
                            "Needs the Spotify app and Spotify Premium. Test build for invited testers.",
    "iconURL": icon,
    "tintColor": "E2703A",
    "category": "entertainment",
    "screenshotURLs": [],
    "versions": [release],
    "appPermissions": {"entitlements": [], "privacy": {key: text for key, text in info.items() if key.endswith("UsageDescription")}},
    # The same details again, for apps that read the older format.
    "version": version,
    "versionDate": release["date"],
    "versionDescription": release["localizedDescription"],
    "downloadURL": release["downloadURL"],
    "size": release["size"],
}
repo = {"name": "Clickabilly", "identifier": info["CFBundleIdentifier"] + ".repo", "iconURL": icon,
        "website": f"https://github.com/{github}", "tintColor": "E2703A", "apps": [app], "news": []}
with open(out, "w") as file:
    json.dump(repo, file, indent=2)
