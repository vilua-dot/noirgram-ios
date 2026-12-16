"""Prepares a Swiftgram checkout for an unsigned-for-distribution CI build.

Run from the repository root. Creates, under build-input/ci:
  config.json   build configuration, with api_id/api_hash taken from the environment
  signing/      placeholder provisioning profiles for our own bundle id

The profiles only satisfy the build rules. iOS will not accept them: the finished
IPA has to be signed again with a real Apple ID (Sideloadly, AltStore).
"""
import datetime
import json
import os
import pathlib
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile

OLD_TEAM, OLD_BUNDLE = "C67CF9S4VU", "ph.telegra.Telegraph"
TEAM = "SELFSIGNED"  # placeholder, the same length as a real team id
FAKE = pathlib.Path("build-system/fake-codesigning")
OUT = pathlib.Path("build-input/ci")


def required(name, pattern):
    value = os.environ.get(name, "").strip()
    if not re.fullmatch(pattern, value):
        sys.exit(f"{name} is missing or has the wrong format")
    return value


def openssl(*args, data=None):
    return subprocess.run(["openssl", *map(str, args)], input=data, check=True,
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE).stdout


def rewrite(value, bundle):
    if isinstance(value, str):
        return value.replace(OLD_TEAM, TEAM).replace(OLD_BUNDLE, bundle)
    if isinstance(value, list):
        return [rewrite(v, bundle) for v in value]
    if isinstance(value, dict):
        return {k: rewrite(v, bundle) for k, v in value.items()}
    return value


def make_profiles(bundle):
    target = OUT / "signing" / "profiles"
    target.mkdir(parents=True)
    shutil.copytree(FAKE / "certs", OUT / "signing" / "certs")
    certificate = (FAKE / "certs" / "Public.cer").read_bytes()
    if certificate.startswith(b"-----"):
        certificate = openssl("x509", "-outform", "DER", data=certificate)
    now = datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None, microsecond=0)
    with tempfile.TemporaryDirectory() as tmp:
        key, cert = pathlib.Path(tmp, "key.pem"), pathlib.Path(tmp, "cert.pem")
        conf = pathlib.Path(tmp, "req.cnf")
        conf.write_text("[req]\nprompt=no\ndistinguished_name=dn\n[dn]\nCN=CI placeholder\n")
        openssl("req", "-x509", "-newkey", "rsa:2048", "-nodes", "-days", "2",
                "-config", conf, "-keyout", key, "-out", cert)
        for source in sorted((FAKE / "profiles").glob("*.mobileprovision")):
            raw = source.read_bytes()
            start = raw.index(b"<?xml")
            end = raw.index(b"</plist>", start) + len(b"</plist>")
            profile = rewrite(plistlib.loads(raw[start:end]), bundle)
            profile.pop("DER-Encoded-Profile", None)
            profile["DeveloperCertificates"] = [certificate]
            profile["CreationDate"] = now
            profile["ExpirationDate"] = now + datetime.timedelta(days=365)
            signed = openssl("smime", "-sign", "-binary", "-nodetach", "-outform", "DER",
                             "-signer", cert, "-inkey", key, data=plistlib.dumps(profile))
            (target / source.name).write_bytes(signed)
            print("profile", source.name, profile["Entitlements"]["application-identifier"])


def patch(path, replacements):
    text = pathlib.Path(path).read_text(encoding="utf-8")
    for old, new in replacements:
        if text.count(old) != 1:
            sys.exit(f"{path}: expected exactly one match for {old!r}; the upstream file has changed")
        text = text.replace(old, new)
    pathlib.Path(path).write_text(text, encoding="utf-8", newline="\n")


def main():
    api_id = required("TG_API_ID", r"\d+")
    api_hash = required("TG_API_HASH", r"[0-9a-f]{32}")
    bundle = required("BUNDLE_ID", r"[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+")
    name = required("APP_NAME", r"[^<>&{}\"\\]{1,30}")

    shutil.rmtree(OUT, ignore_errors=True)
    OUT.mkdir(parents=True)
    make_profiles(bundle)
    (OUT / "config.json").write_text(json.dumps({
        "sg_config": "", "bundle_id": bundle, "api_id": api_id, "api_hash": api_hash,
        "team_id": TEAM, "is_internal_build": "false", "is_appstore_build": "false",
        "appstore_id": "0", "app_specific_url_scheme": "tg", "premium_iap_product_id": "",
        "enable_siri": False, "enable_icloud": False,
    }, indent=2))

    # Debug symbols need a lot of disk space and are not used by this build.
    patch("build-system/Make/Make.py", [
        ("                '--apple_generate_dsym',\n", ""),
        ("                '--output_groups=+dsyms',\n", ""),
    ])
    patch("Telegram/BUILD", [(
        "    <key>CFBundleDisplayName</key>\n    <string>Swiftgram</string>\n    <key>CFBundleIdentifier</key>",
        f"    <key>CFBundleDisplayName</key>\n    <string>{name}</string>\n    <key>CFBundleIdentifier</key>",
    )])
    # Without extensions a free Apple ID needs one App ID instead of seven.
    if os.environ.get("WITH_EXTENSIONS", "false") != "true":
        with open(".bazelrc", "a", encoding="utf-8", newline="\n") as file:
            file.write("\nbuild --//Telegram:disableExtensions\n")


main()
