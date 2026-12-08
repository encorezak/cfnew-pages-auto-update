#!/usr/bin/env bash

set -euo pipefail

TARGET_DIR="${TARGET_DIR:-site}"
VERSION_FILE="${VERSION_FILE:-.cfnew-release-version}"
release_tag="${RELEASE_TAG:-}"

if [[ -z "$release_tag" ]]; then
  curl_args=(-fsSL --retry 2 --max-time 30)
  if [[ -n "${GITHUB_TOKEN:-}" ]]; then
    curl_args+=(-H "Authorization: Bearer $GITHUB_TOKEN")
  fi
  release_tag="$(curl "${curl_args[@]}" https://api.github.com/repos/byJoey/cfnew/releases/latest \
    | python3 -c 'import json, sys; print(json.load(sys.stdin)["tag_name"])')"
fi

if [[ ! "$release_tag" =~ ^v[0-9][a-zA-Z0-9._-]*$ ]]; then
  echo "Invalid CFnew release tag." >&2
  exit 1
fi

if [[ -f "$VERSION_FILE" && "$(tr -d '\r' < "$VERSION_FILE")" == "$release_tag" ]]; then
  echo "CFnew $release_tag is already synced."
  exit 0
fi

work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

release_url="https://github.com/byJoey/cfnew/releases/download/$release_tag"
curl -fsSL --retry 2 --max-time 60 "$release_url/Pages.zip" -o "$work_dir/Pages.zip"
curl -fsSL --retry 2 --max-time 30 "$release_url/SHA256SUMS.txt" -o "$work_dir/SHA256SUMS.txt"

verify_file() {
  local manifest="$1" file="$2" expected
  expected="$(awk -v name="${file##*/}" '$2 == name || $2 == "*" name { print $1 }' "$manifest")"
  if [[ ! "$expected" =~ ^[a-fA-F0-9]{64}$ ]]; then
    echo "Missing or invalid SHA-256 for ${file##*/}." >&2
    return 1
  fi
  printf '%s  %s\n' "$expected" "$file" | sha256sum -c -
}

verify_file "$work_dir/SHA256SUMS.txt" "$work_dir/Pages.zip"
unzip -q "$work_dir/Pages.zip" -d "$work_dir/extracted"
verify_file "$work_dir/SHA256SUMS.txt" "$work_dir/extracted/_worker.js"

mkdir -p "$TARGET_DIR"
rsync -a --delete "$work_dir/extracted/" "$TARGET_DIR/"
printf '%s\n' "$release_tag" > "$VERSION_FILE"
echo "Synced verified CFnew $release_tag into $TARGET_DIR."
