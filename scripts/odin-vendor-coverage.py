"""Check whether an unpacked OTA contains the files named by LineageOS lists."""

import argparse
import hashlib
import re
from pathlib import Path, PurePosixPath


def entries(list_path):
    for line in list_path.read_text(encoding="utf-8").splitlines():
        entry = line.strip()
        if not entry or entry.startswith("#"):
            continue
        spec, *hashes = entry.lstrip("-").split("|")
        if len(hashes) > 2 or any(not re.fullmatch(r"[a-fA-F0-9]{40}", digest) for digest in hashes):
            raise ValueError(f"{list_path}: invalid upstream SHA-1 in {entry!r}")
        file_spec = spec.split(";", 1)[0]
        path = PurePosixPath(file_spec.split(":")[-1])
        if path.is_absolute() or ".." in path.parts or not path.parts:
            raise ValueError(f"{list_path}: invalid destination {file_spec!r}")
        # Upstream lists put the post-fixup hash second, when one is declared.
        yield path, hashes[-1].lower() if hashes else None


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dump", type=Path, help="Local root with unpacked partition paths")
    parser.add_argument("lists", type=Path, nargs="+", help="Upstream proprietary file lists")
    args = parser.parse_args()
    if not args.dump.is_dir():
        parser.error("dump must be a directory")
    incomplete = False
    try:
        for list_path in args.lists:
            paths = dict(entries(list_path))
            if not paths:
                raise ValueError(f"{list_path}: no destinations")
            missing = [path for path in paths if not (args.dump / path).is_file()]
            print(f"{list_path}: {len(paths) - len(missing)}/{len(paths)} destinations present")
            for path in missing:
                print(f"  missing {path}")
            missing_set = set(missing)
            checked = 0
            mismatches = 0
            for path, digest in paths.items():
                if digest is None or path in missing_set:
                    continue
                with (args.dump / path).open("rb") as stream:
                    actual = hashlib.file_digest(stream, "sha1").hexdigest()
                checked += 1
                if actual != digest:
                    mismatches += 1
                    print(f"  SHA-1 mismatch {path}")
            print(f"  {checked - mismatches}/{checked} checked upstream SHA-1 values match")
            incomplete |= bool(missing or mismatches)
    except (OSError, ValueError) as error:
        parser.error(str(error))
    return int(incomplete)


if __name__ == "__main__":
    raise SystemExit(main())
