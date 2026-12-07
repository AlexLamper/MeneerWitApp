"""Replace App Store screenshots for one app version via the App Store Connect API.

Env: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8 (base64 of the .p8), APP_ID, VERSION.
Uploads store_screenshots/appstore/*.png to the 6.5" iPhone set and
store_screenshots/appstore_ipad/*.png to the 13" iPad set, in every
localization of the version. Old screenshots in other iPhone/iPad sets are
removed so those sizes fall back to the new ones.
"""
import base64, glob, hashlib, os, sys, time
import jwt, requests

API = "https://api.appstoreconnect.apple.com/v1"
KEY = base64.b64decode(os.environ["ASC_KEY_P8"]).decode()
APP_ID = os.environ["APP_ID"]
VERSION = os.environ["VERSION"]
HERE = os.path.dirname(os.path.abspath(__file__))

SETS = {
    "APP_IPHONE_65": sorted(glob.glob(os.path.join(HERE, "appstore", "*.png"))),
    "APP_IPAD_PRO_3GEN_129": sorted(glob.glob(os.path.join(HERE, "appstore_ipad", "*.png"))),
}


def token():
    now = int(time.time())
    return jwt.encode(
        {"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 1000, "aud": "appstoreconnect-v1"},
        KEY, algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"},
    )


def call(method, path, **kw):
    url = path if path.startswith("http") else API + path
    r = requests.request(method, url, headers={"Authorization": f"Bearer {token()}"}, timeout=120, **kw)
    if r.status_code >= 400:
        print(f"!! {method} {url} -> {r.status_code}\n{r.text}")
        r.raise_for_status()
    return r.json() if r.content else {}


def screenshots(set_id):
    return call("GET", f"/appScreenshotSets/{set_id}/appScreenshots?limit=50")["data"]


def upload(set_id, path):
    data = open(path, "rb").read()
    res = call("POST", "/appScreenshots", json={"data": {
        "type": "appScreenshots",
        "attributes": {"fileName": os.path.basename(path), "fileSize": len(data)},
        "relationships": {"appScreenshotSet": {"data": {"type": "appScreenshotSets", "id": set_id}}},
    }})["data"]
    for op in res["attributes"]["uploadOperations"]:
        hdrs = {h["name"]: h["value"] for h in op.get("requestHeaders", [])}
        chunk = data[op["offset"]:op["offset"] + op["length"]]
        r = requests.request(op["method"], op["url"], headers=hdrs, data=chunk, timeout=300)
        r.raise_for_status()
    call("PATCH", f"/appScreenshots/{res['id']}", json={"data": {
        "type": "appScreenshots", "id": res["id"],
        "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()},
    }})
    return res["id"]


def main():
    versions = call("GET", f"/apps/{APP_ID}/appStoreVersions?filter[versionString]={VERSION}&filter[platform]=IOS")["data"]
    if not versions:
        sys.exit(f"Version {VERSION} not found")
    vid = versions[0]["id"]
    print(f"Version {VERSION}: {vid} state={versions[0]['attributes'].get('appStoreState')}")
    locs = call("GET", f"/appStoreVersions/{vid}/appStoreVersionLocalizations")["data"]
    for loc in locs:
        lid, locale = loc["id"], loc["attributes"]["locale"]
        print(f"\n== Localization {locale} ({lid})")
        sets = {s["attributes"]["screenshotDisplayType"]: s["id"]
                for s in call("GET", f"/appStoreVersionLocalizations/{lid}/appScreenshotSets?limit=50")["data"]}
        for dtype, sid in sets.items():
            print(f"   existing set {dtype}: {len(screenshots(sid))} screenshots")

        # Clear old screenshots in other iPhone/iPad sizes so they fall back to the new ones.
        for dtype, sid in sets.items():
            if dtype in SETS or not dtype.startswith(("APP_IPHONE", "APP_IPAD")):
                continue
            for s in screenshots(sid):
                call("DELETE", f"/appScreenshots/{s['id']}")
            print(f"   cleared {dtype}")

        for dtype, files in SETS.items():
            sid = sets.get(dtype)
            if not sid:
                sid = call("POST", "/appScreenshotSets", json={"data": {
                    "type": "appScreenshotSets", "attributes": {"screenshotDisplayType": dtype},
                    "relationships": {"appStoreVersionLocalization": {"data": {"type": "appStoreVersionLocalizations", "id": lid}}},
                }})["data"]["id"]
                print(f"   created set {dtype}")
            for s in screenshots(sid):
                call("DELETE", f"/appScreenshots/{s['id']}")
            ids = [upload(sid, f) for f in files]
            call("PATCH", f"/appScreenshotSets/{sid}/relationships/appScreenshots",
                 json={"data": [{"type": "appScreenshots", "id": i} for i in ids]})
            print(f"   uploaded {len(ids)} to {dtype}")

            for _ in range(30):
                states = [s["attributes"].get("assetDeliveryState", {}).get("state") for s in screenshots(sid)]
                if all(st == "COMPLETE" for st in states):
                    break
                if any(st == "FAILED" for st in states):
                    sys.exit(f"Processing failed in {dtype}: {states}")
                time.sleep(5)
            print(f"   {dtype} processing states: {states}")


if __name__ == "__main__":
    main()
