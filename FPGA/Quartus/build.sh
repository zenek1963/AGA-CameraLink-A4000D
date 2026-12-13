#!/usr/bin/env bash
set -eu
cd -- "$(dirname -- "$0")"
if ! command -v quartus_sh >/dev/null; then
    echo "Ustaw PATH do quartus/bin. Add quartus/bin to PATH." >&2
    exit 127
fi
# Retain partial reports if any compilation stage fails. Never bundle stale files.
out=output_files
archive=cameralink_reports.zip
if [[ -e "$archive" || -e "$out" ]]; then
    suffix=$(mktemp -d previous-build.XXXXXX)
    for old in "$out" "$archive"; do
        if [[ -e "$old" ]]; then mv "$old" "$suffix/"; fi
    done
fi
quartus_sh --version > quartus-version.txt
rc=0
quartus_sh --flow compile cameralink > compile.log 2>&1 || rc=$?
tail -n 12 compile.log
python3 - <<'PY'
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
reports = [Path('quartus-version.txt'), Path('compile.log')]
for ext in ('*.rpt','*.summary','*.smsg','*.pin'):
    reports.extend(sorted(Path('output_files').glob(ext)))
with ZipFile('cameralink_reports.zip','w',ZIP_DEFLATED) as z:
    for f in reports:
        if f.is_file(): z.write(f)
PY
exit "$rc"
