#!/bin/sh

set -eu

project_root="$(cd "${SRCROOT}/.." && pwd)"
# 서버를 적지 않으면 TEST에 연결합니다. packages/game_kit의 FirebaseBackend와 같습니다.
backend="test"
explicit="no"

old_ifs="$IFS"
IFS=','
for encoded in ${DART_DEFINES:-}; do
  decoded="$(printf '%s' "$encoded" | /usr/bin/base64 -D 2>/dev/null || true)"
  case "$decoded" in
    MOSIGAME_BACKEND=*)
      backend="${decoded#MOSIGAME_BACKEND=}"
      explicit="yes"
      ;;
  esac
done
IFS="$old_ifs"

# 출시용 빌드가 서버를 빠뜨린 채 TEST에 연결되지 않도록 멈춥니다.
case "${CONFIGURATION:-}" in
  Release*)
    if [ "$explicit" = "no" ]; then
      echo "error: Release builds must set --dart-define=MOSIGAME_BACKEND=server (store) or test." >&2
      exit 1
    fi
    ;;
esac

case "$backend" in
  server) config_name="server" ;;
  test|local) config_name="test" ;;
  *)
    echo "error: MOSIGAME_BACKEND must be server, test or local." >&2
    exit 1
    ;;
esac

source_plist="${project_root}/ios/Firebase/GoogleService-Info-${config_name}.plist"
destination_plist="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/GoogleService-Info.plist"

/usr/bin/plutil -lint "$source_plist" >/dev/null
/bin/cp "$source_plist" "$destination_plist"
echo "Mosigame Firebase native backend: ${backend} (${config_name})"
