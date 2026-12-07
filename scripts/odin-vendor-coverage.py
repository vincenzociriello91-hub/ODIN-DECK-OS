"""Check whether an unpacked OTA contains the files named by LineageOS lists."""

import argparse
from pathlib import Path, PurePosixPath


def destinations(list_path):
    for line in list_path.read_text(encoding="utf-8").splitlines():
        entry = line.strip()
        if not entry or entry.startswith("#"):
            continue
        file_spec = entry.lstrip("-").split("|", 1)[0].split(";", 1)[0]
        path = PurePosixPath(file_spec.split(":")[-1])
        if path.is_absolute() or ".." in path.parts or not path.parts:
            raise ValueError(f"{list_path}: invalid destination {file_spec!r}")
        yield path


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
            paths = tuple(dict.fromkeys(destinations(list_path)))
            if not paths:
                raise ValueError(f"{list_path}: no destinations")
            missing = [path for path in paths if not (args.dump / path).is_file()]
            print(f"{list_path}: {len(paths) - len(missing)}/{len(paths)} destinations present")
            for path in missing:
                print(f"  missing {path}")
            incomplete |= bool(missing)
    except (OSError, ValueError) as error:
        parser.error(str(error))
    return int(incomplete)


if __name__ == "__main__":
    raise SystemExit(main())
