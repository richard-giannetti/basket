# Shared settings for Basket scripts. Sourced, not run.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$ROOT/Basket.xcodeproj"
SCHEME="${SCHEME:-Basket}"
DERIVED="$ROOT/build/DerivedData"
export PATH="/opt/homebrew/opt/openjdk@21/bin:$PATH"

# First available iPhone simulator unless SIM_NAME is set.
sim_name() {
  if [ -n "${SIM_NAME:-}" ]; then echo "$SIM_NAME"; return; fi
  xcrun simctl list devices available | grep -E '^\s+iPhone' | grep -v 'Plus\|Max\|e (' | tail -1 \
    | sed -E 's/^ +//; s/ \([0-9A-F-]{36}\).*//'
}

# Keep only our own errors/warnings (skip third-party packages), de-duplicated.
filter_issues() {
  grep -E '(error|warning):|\*\* (BUILD|TEST) (FAILED|SUCCEEDED)|Test case .* failed|✘|failed \(' \
    | grep -v '/SourcePackages/' | grep -v 'appintentsmetadataprocessor' | awk '!seen[$0]++' | head -60
}
