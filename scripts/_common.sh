# Shared settings for Basket scripts. Sourced, not run.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$ROOT/Basket.xcodeproj"
SCHEME="${SCHEME:-Basket}"
DERIVED="$ROOT/build/DerivedData"
# The Firebase emulators need Java; Homebrew doesn't put it on PATH (the newest one found wins).
for JAVA_DIR in /opt/homebrew/opt/openjdk@21/bin /opt/homebrew/opt/openjdk@25/bin /opt/homebrew/opt/openjdk/bin; do
  [ -d "$JAVA_DIR" ] && export PATH="$JAVA_DIR:$PATH"
done

# One of your own settings, e.g. `local_setting FIREBASE_PROJECT_ID`. Empty if not set.
local_setting() {
  [ -f "$ROOT/Config/Local.xcconfig" ] || return 0
  sed -n -E "s/^$1 = *//p" "$ROOT/Config/Local.xcconfig" | tail -1
}

# A real Firebase file with the example bundle ID would build an app that can't sign in.
if [ -f "$ROOT/Basket/Resources/GoogleService-Info.plist" ] && [ -z "$(local_setting BASKET_BUNDLE_ID)" ]; then
  echo "NOTE: Config/Local.xcconfig is missing, so this isn't using your own app ID. Run scripts/setup.sh"
fi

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
