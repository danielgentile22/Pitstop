#!/usr/bin/env -S uv run --no-project --with pyjwt --with cryptography --with requests python3
"""Makes the App Store provisioning profile for one bundle id and installs it for Xcode (adapted from Doorbook and Pidgets).

scripts/testflight.sh signs by hand with one profile per bundle id (ExportOptions.plist).
This registers the bundle id if new, makes an IOS_APP_STORE profile with the export's certificate,
and saves it where Xcode looks; an existing profile of that name is downloaded instead. Uses the
App Store Connect API key in .env (ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH).

    scripts/app-store-profile.py com.danielgentile.GeoPoop.Controls "Pitstop Controls App Store"
    scripts/app-store-profile.py ... --env /path/to/.env
"""
import argparse
import base64
import hashlib
import plistlib
import sys
import time
from pathlib import Path

import jwt
import requests

API = "https://api.appstoreconnect.apple.com/v1"
EXPORT_OPTIONS = Path(__file__).resolve().parent.parent / "Pitstop" / "ExportOptions.plist"
PROFILES = Path.home() / "Library/Developer/Xcode/UserData/Provisioning Profiles"


def env(path):
    values = {}
    for line in Path(path).read_text().splitlines():
        if "=" in line and not line.lstrip().startswith("#"):
            name, value = line.split("=", 1)
            values[name.strip()] = value.strip()
    return values


def session(values):
    key = Path(values["ASC_KEY_PATH"]).expanduser().read_text()
    now = int(time.time())
    token = jwt.encode({"iss": values["ASC_ISSUER_ID"], "iat": now, "exp": now + 1200, "aud": "appstoreconnect-v1"},
                       key, algorithm="ES256", headers={"kid": values["ASC_KEY_ID"]})
    s = requests.Session()
    s.headers["Authorization"] = f"Bearer {token}"
    return s


def call(s, method, path, **kwargs):
    r = s.request(method, API + path, timeout=30, **kwargs)
    if r.status_code >= 400:
        sys.exit(f"error: {method} {path}: {r.status_code} {r.text[:500]}")
    return r.json()


def bundle_id(s, identifier, name):
    found = call(s, "GET", "/bundleIds", params={"filter[identifier]": identifier})["data"]
    found = [b for b in found if b["attributes"]["identifier"] == identifier]
    if found:
        return found[0]["id"]
    body = {"data": {"type": "bundleIds", "attributes": {"identifier": identifier, "name": name, "platform": "IOS"}}}
    print(f"Registering {identifier}")
    return call(s, "POST", "/bundleIds", json=body)["data"]["id"]


def certificate(s, sha1):
    for cert in call(s, "GET", "/certificates", params={"limit": 200})["data"]:
        content = cert["attributes"].get("certificateContent")
        if content and hashlib.sha1(base64.b64decode(content)).hexdigest().upper() == sha1.upper():
            return cert["id"]
    sys.exit(f"error: no certificate with SHA-1 {sha1}")


def profile(s, name, bundle, cert):
    for p in call(s, "GET", "/profiles", params={"filter[name]": name})["data"]:
        if p["attributes"]["name"] == name and p["attributes"]["profileState"] == "ACTIVE":
            return p["attributes"]
    body = {"data": {"type": "profiles", "attributes": {"name": name, "profileType": "IOS_APP_STORE"},
                     "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": bundle}},
                                       "certificates": {"data": [{"type": "certificates", "id": cert}]}}}}
    print(f"Making profile {name}")
    return call(s, "POST", "/profiles", json=body)["data"]["attributes"]


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("identifier")
    parser.add_argument("name")
    parser.add_argument("--env", default=str(Path(__file__).resolve().parent.parent / ".env"))
    args = parser.parse_args()
    s = session(env(args.env))
    sha1 = plistlib.loads(EXPORT_OPTIONS.read_bytes())["signingCertificate"]
    attributes = profile(s, args.name, bundle_id(s, args.identifier, args.name), certificate(s, sha1))
    PROFILES.mkdir(parents=True, exist_ok=True)
    out = PROFILES / f"{attributes['uuid']}.mobileprovision"
    out.write_bytes(base64.b64decode(attributes["profileContent"]))
    print(f"Installed {args.name} ({attributes['uuid']}), expires {attributes['expirationDate']}")


if __name__ == "__main__":
    main()
