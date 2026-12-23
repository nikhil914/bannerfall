#!/usr/bin/env bash
# Checks the release signing secrets before a build and names the one that is wrong.
# Reads RELEASE_KEYSTORE_BASE64, RELEASE_KEYSTORE_PASSWORD, RELEASE_KEY_ALIAS and
# RELEASE_KEY_PASSWORD from the environment and writes the keystore to the given file.
# Prints only the certificate, which every signed APK shows anyway.
# Usage: tools/check_key.sh out.keystore
set -euo pipefail
ks=$1

fail() {
  echo "$1" >&2
  rm -f "$ks"
  exit 1
}

missing=()
for var in RELEASE_KEYSTORE_BASE64 RELEASE_KEYSTORE_PASSWORD RELEASE_KEY_ALIAS RELEASE_KEY_PASSWORD; do
  if [ -z "${!var:-}" ]; then missing+=("$var"); fi
done
if [ ${#missing[@]} -gt 0 ]; then fail "Missing secrets: ${missing[*]}"; fi

umask 077
if ! tr -d '\r' <<< "$RELEASE_KEYSTORE_BASE64" | base64 -d > "$ks" 2> /dev/null; then
  fail "RELEASE_KEYSTORE_BASE64 is not valid base64"
fi
if ! listing=$(LC_ALL=C keytool -list -keystore "$ks" -storepass:env RELEASE_KEYSTORE_PASSWORD 2>&1); then
  if grep -qi 'password' <<< "$listing"; then
    fail "RELEASE_KEYSTORE_PASSWORD does not open the keystore"
  fi
  fail "RELEASE_KEYSTORE_BASE64 does not decode to a keystore"
fi
if ! cert=$(LC_ALL=C keytool -list -v -keystore "$ks" -storepass:env RELEASE_KEYSTORE_PASSWORD -alias "$RELEASE_KEY_ALIAS" 2> /dev/null); then
  fail "RELEASE_KEY_ALIAS is not in the keystore"
fi

# Signing a small archive is the only way to try the key password.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
echo ok > "$tmp/ok.txt"
(cd "$tmp" && jar cf t.jar ok.txt)
try() {
  jarsigner -keystore "$ks" -storepass:env RELEASE_KEYSTORE_PASSWORD -keypass:env "$1" \
    "$tmp/t.jar" "$RELEASE_KEY_ALIAS" > /dev/null 2>&1
}
if ! try RELEASE_KEY_PASSWORD; then
  if try RELEASE_KEYSTORE_PASSWORD; then
    fail "RELEASE_KEY_PASSWORD is wrong. The key uses the same password as the keystore"
  fi
  fail "RELEASE_KEY_PASSWORD is wrong"
fi
if ! try RELEASE_KEYSTORE_PASSWORD; then
  fail "The key password differs from the keystore password. Godot's bundle export needs them to be the same"
fi
echo "All four signing secrets work."
grep -E '^(Owner|Valid from)|SHA256:' <<< "$cert" | sed 's/^[[:space:]]*//'
