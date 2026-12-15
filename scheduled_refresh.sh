#!/usr/bin/env bash
# Run the source-backed dashboard refresh and publish only validated data changes.
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd "$SCRIPT_DIR"

# Do not overwrite an operator's in-progress data edit.
if ! git diff --quiet -- data.json us_transmission.json; then
  echo "Refusing scheduled refresh: data.json or us_transmission.json has uncommitted changes." >&2
  exit 1
fi

bash run_pipeline.sh > /tmp/vampiric-index-scheduled-refresh.log 2>&1
python3 -m unittest -q test_circulation_v2.py test_country_coverage.py test_fetch_us_transmission.py test_us_history.py

if git diff --quiet -- data.json us_transmission.json; then
  echo "Vampiric Index refresh succeeded; no published data changed."
  exit 0
fi

git add data.json us_transmission.json
git commit -m "data: refresh live Vampiric Index sources"
git push origin HEAD

echo "Vampiric Index refresh succeeded and published updated source data."
