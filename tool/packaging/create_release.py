#!/usr/bin/env python3
"""Create a source release from Git-tracked files only."""

from __future__ import annotations

import argparse
import hashlib
import re
import subprocess
import sys
import zipfile
from datetime import datetime, timezone
from pathlib import Path, PurePosixPath


ROOT = Path(__file__).resolve().parents[2]
DIST_ROOT = ROOT / "dist" / "releases"

EXCLUDED_PREFIXES = (
    ".git/",
    ".dart_tool/",
    "build/",
    "dist/",
    "android/.gradle/",
)
EXCLUDED_PATHS = {
    "android/local.properties",
    "android/key.properties",
}
EXCLUDED_SUFFIXES = (".jks", ".keystore")


def run_git(*args: str) -> str:
    result = subprocess.run(
        ["git", "-C", str(ROOT), *args],
        check=True,
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    return result.stdout


def read_version() -> str:
    pubspec = (ROOT / "pubspec.yaml").read_text(encoding="utf-8")
    match = re.search(r"^version:\s*([^\s]+)\s*$", pubspec, re.MULTILINE)
    if match is None:
        raise RuntimeError("pubspec.yaml does not contain a version")
    return match.group(1).replace("+", "-")


def tracked_paths() -> list[PurePosixPath]:
    output = subprocess.run(
        ["git", "-C", str(ROOT), "ls-files", "-z"],
        check=True,
        capture_output=True,
    ).stdout
    result: list[PurePosixPath] = []
    for raw_path in output.split(b"\0"):
        if not raw_path:
            continue
        path = PurePosixPath(raw_path.decode("utf-8"))
        normalized = path.as_posix()
        if normalized in EXCLUDED_PATHS:
            continue
        if normalized.endswith(EXCLUDED_SUFFIXES):
            continue
        if normalized.startswith(EXCLUDED_PREFIXES):
            continue
        result.append(path)
    return sorted(result, key=lambda item: item.as_posix())


def validate_paths(paths: list[PurePosixPath]) -> None:
    if not paths:
        raise RuntimeError("Git file list is empty")
    root = ROOT.resolve()
    for relative in paths:
        source = (ROOT / Path(relative.as_posix())).resolve()
        if not source.is_relative_to(root):
            raise RuntimeError(f"path escapes repository: {relative}")
        if not source.is_file():
            raise RuntimeError(f"tracked file is missing: {relative}")


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def write_release(paths: list[PurePosixPath], version: str, commit: str) -> Path:
    release_name = f"{version}-{commit[:8]}"
    output_dir = DIST_ROOT / release_name
    if output_dir.exists():
        raise RuntimeError(f"release directory already exists: {output_dir}")
    output_dir.mkdir(parents=True)

    archive_name = f"Qinghe-Ledger-Flutter-{release_name}.zip"
    archive_path = output_dir / archive_name
    manifest_lines: list[str] = []
    checksum_lines: list[str] = []

    with zipfile.ZipFile(
        archive_path,
        mode="x",
        compression=zipfile.ZIP_DEFLATED,
        compresslevel=9,
    ) as archive:
        for relative in paths:
            source = ROOT / Path(relative.as_posix())
            archive.write(source, relative.as_posix())
            digest = sha256(source)
            size = source.stat().st_size
            manifest_lines.append(f"{relative.as_posix()}\t{size}\t{digest}")
            checksum_lines.append(f"{digest}  {relative.as_posix()}")

    archive_hash = sha256(archive_path)
    generated_at = datetime.now(timezone.utc).isoformat()
    (output_dir / "FILE_MANIFEST.txt").write_text(
        "path\tbytes\tsha256\n" + "\n".join(manifest_lines) + "\n",
        encoding="utf-8",
        newline="\n",
    )
    (output_dir / "CHECKSUMS_SHA256.txt").write_text(
        "\n".join(checksum_lines)
        + f"\n{archive_hash}  {archive_name}\n",
        encoding="utf-8",
        newline="\n",
    )
    (output_dir / "RELEASE_INFO.md").write_text(
        "\n".join(
            [
                "# Qinghe Ledger source release",
                "",
                f"- Version: `{version}`",
                f"- Commit: `{commit}`",
                f"- Generated at: `{generated_at}`",
                f"- Tracked files: `{len(paths)}`",
                f"- Archive: `{archive_name}`",
                f"- Archive SHA-256: `{archive_hash}`",
                "",
                "The archive contains Git-tracked files only. Signing keys,",
                "machine-local properties and build caches are excluded.",
                "",
            ]
        ),
        encoding="utf-8",
        newline="\n",
    )
    return output_dir


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--allow-dirty",
        action="store_true",
        help="allow local verification from a dirty worktree",
    )
    args = parser.parse_args()

    status = run_git("status", "--porcelain")
    if status and not args.allow_dirty:
        print("error: Git worktree is not clean", file=sys.stderr)
        return 2

    try:
        version = read_version()
        commit = run_git("rev-parse", "HEAD").strip()
        paths = tracked_paths()
        validate_paths(paths)
        output_dir = write_release(paths, version, commit)
    except (OSError, RuntimeError, subprocess.CalledProcessError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1

    print(output_dir)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
