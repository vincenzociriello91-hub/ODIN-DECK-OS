"""Inspect official Odin2 Portal release metadata without downloading ROM images."""

import argparse
import datetime
import json
import re
import sys
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET

CATALOG = "https://download.lineageos.org/api/v2/devices/odin2portal/builds"
RECOVERY_FILES = ("boot.img", "dtbo.img", "recovery.img", "vbmeta.img", "vendor_boot.img")
PROJECTS = (
    "android_device_ayn_odin2portal",
    "android_device_ayn_qcs8550-common",
    "android_hardware_ayn",
    "android_kernel_ayn_qcs8550",
    "android_kernel_ayn_qcs8550-devicetrees",
    "android_kernel_ayn_qcs8550-modules",
    "android_kernel_ayn_common-modules",
)


def fetch(url):
    with urllib.request.urlopen(url, timeout=20) as response:
        payload = response.read(8 * 1024 * 1024 + 1)
    if len(payload) > 8 * 1024 * 1024:
        raise ValueError("Metadata exceeds 8 MiB")
    return payload


def select_builds(catalog, date):
    result = []
    for row in catalog:
        for file in (row, *row.get("files", [])):
            filename = file.get("filename", "")
            match = re.fullmatch(
                r"lineage-24\.0-(\d{8})-(?:nightly|weekly|monthly)-odin2portal-signed\.zip",
                filename,
            )
            if not match:
                continue
            build_date = datetime.datetime.strptime(match[1], "%Y%m%d").date()
            if date is None or build_date == date:
                result.append((build_date, row, file))
            break
    return sorted(result, key=lambda entry: entry[0], reverse=True)


def inspect_manifest(files):
    url = next((f.get("url") for f in files if f.get("filename") == "build-manifest.xml"), None)
    if not url:
        return None, {}
    parts = urllib.parse.urlsplit(url)
    if parts.scheme != "https" or parts.netloc != "mirrorbits.lineageos.org":
        raise ValueError("Unexpected manifest URL")
    root = ET.fromstring(fetch(url))
    revisions = {}
    for entry in root.findall("project"):
        name = entry.get("name", "").rsplit("/", 1)[-1]
        revision = entry.get("revision", "")
        if name in PROJECTS and re.fullmatch("[a-f0-9]{40}", revision):
            revisions[name] = revision
    return url, revisions


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--date", type=datetime.date.fromisoformat)
    args = parser.parse_args()
    catalog = json.loads(fetch(CATALOG))
    if not isinstance(catalog, list):
        raise ValueError("Unexpected LineageOS catalog format")
    builds = select_builds(catalog, args.date)
    if not builds:
        print(f"No matching signed archive in {len(catalog)} official catalog entries.")
        for record in catalog[:3]:
            print("Catalog entry:", json.dumps({
                "date": record.get("date"),
                "version": record.get("version"),
                "filename": record.get("filename"),
                "files": [file.get("filename") for file in record.get("files", [])],
            }, ensure_ascii=True)[:350])
        return 2

    date, build, archive = builds[0]
    print(f"Official catalog: {date} {archive['filename']}", flush=True)
    checksum = archive.get("sha256") or build.get("sha256")
    if isinstance(checksum, str) and re.fullmatch("[a-fA-F0-9]{64}", checksum):
        print(f"Catalog SHA-256 metadata: {checksum}")
    else:
        print("No SHA-256 metadata found in the selected catalog record.")
    files = build.get("files", [])
    for filename in RECOVERY_FILES:
        image = next((entry for entry in files if entry.get("filename") == filename), None)
        if image is None:
            print(f"Recovery image {filename}: not listed")
            continue
        image_checksum = image.get("sha256")
        if isinstance(image_checksum, str) and re.fullmatch("[a-fA-F0-9]{64}", image_checksum):
            print(f"Recovery image {filename}: catalog SHA-256 {image_checksum}")
        else:
            print(f"Recovery image {filename}: listed without SHA-256")
    url, revisions = inspect_manifest(files)
    if url:
        print(f"Manifest URL: {url}")
    if not revisions:
        print("No Odin project commit resolved in the build manifest.")
    for name in PROJECTS:
        if name in revisions:
            print(f"{name}: {revisions[name]}")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError, ET.ParseError) as error:
        sys.exit(str(error))
