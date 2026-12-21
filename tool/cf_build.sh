#!/usr/bin/env bash
# Build command for Cloudflare Workers Builds (the build server has no Flutter).
#
# Cloudflare → Workers & Pages → pustakadrive → Settings → Build:
#   Build command:   bash tool/cf_build.sh
#   Deploy command:  npx wrangler deploy
#   Build variables (all public values, protected by RLS / API restrictions):
#     SUPABASE_URL              https://<project>.supabase.co
#     SUPABASE_PUBLISHABLE_KEY  sb_publishable_...
#     GOOGLE_WEB_CLIENT_ID      <number>-<id>.apps.googleusercontent.com
#     GOOGLE_API_KEY            browser key for the Google Picker
# Never add the Supabase service_role / secret key or the Google client secret.
set -euo pipefail

FLUTTER_VERSION="3.41.2" # same as CI (.github/workflows/verify.yml)
FLUTTER_HOME="${HOME}/flutter"

missing=()
for name in SUPABASE_URL SUPABASE_PUBLISHABLE_KEY GOOGLE_WEB_CLIENT_ID GOOGLE_API_KEY; do
  if [ -z "${!name:-}" ]; then missing+=("$name"); fi
done
if [ "${#missing[@]}" -gt 0 ]; then
  echo "Build variables belum diisi: ${missing[*]}" >&2
  exit 1
fi

if [ ! -x "${FLUTTER_HOME}/bin/flutter" ]; then
  git clone --depth 1 --branch "${FLUTTER_VERSION}" \
    https://github.com/flutter/flutter.git "${FLUTTER_HOME}"
fi
export PATH="${FLUTTER_HOME}/bin:${PATH}"

flutter config --no-analytics >/dev/null
flutter --version
flutter pub get
flutter build web --release \
  --dart-define=SUPABASE_URL="${SUPABASE_URL}" \
  --dart-define=SUPABASE_PUBLISHABLE_KEY="${SUPABASE_PUBLISHABLE_KEY}" \
  --dart-define=GOOGLE_WEB_CLIENT_ID="${GOOGLE_WEB_CLIENT_ID}" \
  --dart-define=GOOGLE_API_KEY="${GOOGLE_API_KEY}"
