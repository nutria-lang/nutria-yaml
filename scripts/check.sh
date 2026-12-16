#!/usr/bin/env bash
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
nutria_bin="${NUTRIA_BIN:-nutria}"

# The smoke entry point imports the complete YAML package and owns its tests.
"$nutria_bin" --check smoke.nutria
"$nutria_bin" test smoke.nutria

# This version of fmt writes canonical output to stdout without --write.
# NUL delimiters preserve spaces and other special characters in paths.
temp_dir="$(mktemp -d)"
trap 'rm -rf "$temp_dir"' EXIT
git ls-files -z -- '*.nutria' > "$temp_dir/sources"

status=0
while IFS= read -r -d '' source; do
    "$nutria_bin" fmt "./$source" > "$temp_dir/formatted"
    if ! diff -u -- "./$source" "$temp_dir/formatted"; then
        printf 'Run nutria fmt --write %q\n' "$source" >&2
        status=1
    fi
done < "$temp_dir/sources"
exit "$status"
