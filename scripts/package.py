"""Build an installable forRealsforReals ZIP from a versioned checkout."""

import re
import sys
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo


ROOT = Path(__file__).resolve().parents[1]
ADDON = "UndermineCrateValue"
ADDON_PATH = ROOT / ADDON
MANIFEST = ADDON_PATH / f"{ADDON}.toc"


def package(tag: str) -> Path:
    manifest = MANIFEST.read_text(encoding="utf-8-sig")
    match = re.search(r"^## Version: ([0-9]+\.[0-9]+\.[0-9]+)$", manifest, re.MULTILINE)
    if not match or tag.removeprefix("v") != match[1]:
        raise ValueError(f"Release tag {tag!r} must match the version in {MANIFEST.name}.")
    version = match[1]

    files = [MANIFEST]
    for raw_line in manifest.splitlines():
        line = raw_line.strip()
        if line and not line.startswith("#"):
            path = (ADDON_PATH / line.replace("\\", "/")).resolve()
            if not path.is_relative_to(ADDON_PATH) or not path.is_file():
                raise ValueError(f"Invalid file in {MANIFEST.name}: {line}")
            files.append(path)

    archive = ROOT / "dist" / f"forRealsforReals-{version}.zip"
    archive.parent.mkdir(exist_ok=True)
    with ZipFile(archive, "w", compression=ZIP_DEFLATED) as output:
        for path in files:
            entry = ZipInfo(path.relative_to(ROOT).as_posix())
            output.writestr(entry, path.read_bytes(), compress_type=ZIP_DEFLATED)
    with ZipFile(archive) as output:
        if corrupt := output.testzip():
            raise ValueError(f"Archive integrity check failed for {corrupt}.")
    return archive.relative_to(ROOT)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("Usage: python scripts/package.py vMAJOR.MINOR.PATCH")
    try:
        print(package(sys.argv[1]).as_posix())
    except (OSError, ValueError) as error:
        sys.exit(str(error))
