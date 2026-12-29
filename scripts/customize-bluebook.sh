#!/usr/bin/env bash
set -euo pipefail

UPSTREAM_DIR="${1:-.}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCHES_DIR="$(cd "${SCRIPT_DIR}/../patches" && pwd)"

if [[ ! -d "${UPSTREAM_DIR}" ]]; then
  echo "ERROR: Upstream directory not found: ${UPSTREAM_DIR}" >&2
  exit 1
fi

UPSTREAM_DIR="$(cd "${UPSTREAM_DIR}" && pwd)"

BUILD_GRADLE="${UPSTREAM_DIR}/app/build.gradle"
if [[ ! -f "${BUILD_GRADLE}" ]]; then
  echo "ERROR: app/build.gradle not found in ${UPSTREAM_DIR}" >&2
  exit 1
fi

echo "==> [1/4] Updating app/build.gradle (applicationId, sharedUserId, deepLinkScheme, arm64-v8a only)"
sed -i -E \
  -e 's|applicationId "io\.github\.forkmaintainers"|applicationId "io.github.vanheesu"|g' \
  -e 's|applicationIdSuffix "\.iceraven\.debug"|applicationIdSuffix ".bluebook.debug"|g' \
  -e 's|applicationIdSuffix "\.iceraven"|applicationIdSuffix ".bluebook"|g' \
  -e 's|"sharedUserId": "io\.github\.forkmaintainers\.iceraven\.sharedID"|"sharedUserId": "io.github.vanheesu.bluebook.sharedID"|g' \
  -e 's|def deepLinkSchemeValue = "iceraven-debug"|def deepLinkSchemeValue = "bluebook-debug"|g' \
  -e 's|def deepLinkSchemeValue = "iceraven"|def deepLinkSchemeValue = "bluebook"|g' \
  -e 's|include "armeabi-v7a", "arm64-v8a", "x86_64"|include "arm64-v8a"|g' \
  "${BUILD_GRADLE}"

echo "==> [2/4] Updating launcher shortcuts targetPackage"
for shortcuts_file in \
  "${UPSTREAM_DIR}/app/src/forkRelease/res/xml/shortcuts.xml" \
  "${UPSTREAM_DIR}/app/src/forkDebug/res/xml/shortcuts.xml"; do
  if [[ -f "${shortcuts_file}" ]]; then
    sed -i \
      -e 's|io\.github\.forkmaintainers\.iceraven\.debug|io.github.vanheesu.bluebook.debug|g' \
      -e 's|io\.github\.forkmaintainers\.iceraven|io.github.vanheesu.bluebook|g' \
      "${shortcuts_file}"
  else
    echo "WARN: Shortcuts file not found (skipping): ${shortcuts_file}" >&2
  fi
done

echo "==> [3/4] Updating app display name and branding strings"
# 1) Apply upstream Iceraven format-specifier fix required by aapt2
# 2) Replace Iceraven / Firefox branding with Bluebook
# 3) Update about_content attribution
find "${UPSTREAM_DIR}/app/src" -path '*/res/values*/*strings.xml' -type f -print0 \
  | xargs -0 sed -i \
      -e '/<string name="trackers_blocked_panel_categorical_num_trackers_blocked">/s/%s/%1$s/g' \
      -e '/<string name="trackers_blocked_panel_categorical_num_trackers_blocked">/s/%d/%2$d/g' \
      -e 's/Iceraven Fenix/Bluebook/g' \
      -e 's/Iceraven/Bluebook/g' \
      -e 's/Firefox/Bluebook/g' \
      -e '/about_content/s/Mozilla/@vanheesu (based on Iceraven)/'

echo "==> [4/4] Applying Bluebook patches from ${PATCHES_DIR}"
shopt -s nullglob
patches=("${PATCHES_DIR}"/*.patch)
if [[ ${#patches[@]} -eq 0 ]]; then
  echo "ERROR: No patch files found in ${PATCHES_DIR}" >&2
  exit 1
fi

for patch in "${patches[@]}"; do
  echo "    - Checking $(basename "${patch}")"
  git -C "${UPSTREAM_DIR}" apply --check "${patch}"
  echo "    - Applying $(basename "${patch}")"
  git -C "${UPSTREAM_DIR}" apply "${patch}"
done

echo "==> Running post-customization assertions"
assert_contains() {
  local file="$1"
  local pattern="$2"
  local desc="$3"
  if ! grep -Fq -- "${pattern}" "${file}"; then
    echo "ASSERTION FAILED: ${desc} (expected '${pattern}' in ${file})" >&2
    exit 1
  fi
}

assert_not_contains() {
  local file="$1"
  local pattern="$2"
  local desc="$3"
  if grep -Fq -- "${pattern}" "${file}"; then
    echo "ASSERTION FAILED: ${desc} (unexpected '${pattern}' in ${file})" >&2
    exit 1
  fi
}

assert_contains "${BUILD_GRADLE}" 'applicationId "io.github.vanheesu"' "base applicationId"
assert_contains "${BUILD_GRADLE}" 'applicationIdSuffix ".bluebook"' "forkRelease applicationIdSuffix"
assert_contains "${BUILD_GRADLE}" 'applicationIdSuffix ".bluebook.debug"' "forkDebug applicationIdSuffix"
assert_contains "${BUILD_GRADLE}" '"sharedUserId": "io.github.vanheesu.bluebook.sharedID"' "sharedUserId"
assert_contains "${BUILD_GRADLE}" 'def deepLinkSchemeValue = "bluebook"' "forkRelease deepLinkSchemeValue"
assert_contains "${BUILD_GRADLE}" 'def deepLinkSchemeValue = "bluebook-debug"' "forkDebug deepLinkSchemeValue"
assert_contains "${BUILD_GRADLE}" 'include "arm64-v8a"' "arm64-v8a ABI inclusion"
assert_not_contains "${BUILD_GRADLE}" 'armeabi-v7a' "armeabi-v7a excluded"
assert_not_contains "${BUILD_GRADLE}" 'x86_64' "x86_64 excluded"
assert_contains "${BUILD_GRADLE}" 'AMO_COLLECTION_NAME", "\"Iceraven_Addon_Collection\""' "Iceraven addon collection preserved"
assert_contains "${BUILD_GRADLE}" 'AMO_COLLECTION_USER", "\"18187371\""' "Iceraven addon user preserved"

RELEASE_STATIC_STRINGS="${UPSTREAM_DIR}/app/src/forkRelease/res/values/static_strings.xml"
assert_contains "${RELEASE_STATIC_STRINGS}" '>Bluebook<' "forkRelease app_name"

RELEASE_SHORTCUTS="${UPSTREAM_DIR}/app/src/forkRelease/res/xml/shortcuts.xml"
assert_contains "${RELEASE_SHORTCUTS}" 'io.github.vanheesu.bluebook' "forkRelease shortcuts targetPackage"
assert_not_contains "${RELEASE_SHORTCUTS}" 'io.github.forkmaintainers' "no leftover forkmaintainers in forkRelease shortcuts"

DEBUG_SHORTCUTS="${UPSTREAM_DIR}/app/src/forkDebug/res/xml/shortcuts.xml"
assert_contains "${DEBUG_SHORTCUTS}" 'io.github.vanheesu.bluebook.debug' "forkDebug shortcuts targetPackage"
assert_not_contains "${DEBUG_SHORTCUTS}" 'io.github.forkmaintainers' "no leftover forkmaintainers in forkDebug shortcuts"

if [[ ! -f "${UPSTREAM_DIR}/app/src/main/java/org/mozilla/fenix/browser/StatusBarVisibilityHelper.kt" ]]; then
  echo "ASSERTION FAILED: StatusBarVisibilityHelper.kt was not created by patch" >&2
  exit 1
fi

echo "==> Bluebook customization completed and verified successfully!"
