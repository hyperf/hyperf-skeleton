#!/usr/bin/env sh
set -eu

# Locate version-matched Hyperf documentation.
#
# The Chinese docs are the primary source. Set HYPERF_DOCS_LANG to another
# language directory (for example `en`) when needed.
#
# Resolution order:
#   1. HYPERF_DOCS points at a local docs directory.
#   2. A sibling Hyperf source checkout: ../hyperf-src/docs/<lang>, ../hyperf/docs/<lang>, ./docs/<lang>.
#   3. The official Hyperf wiki for the installed major.minor version.
#
# Print one line: either a local directory or a docs URL.

root=$(CDPATH= cd -- "$(dirname -- "$0")/../../../.." && pwd)
lang=${HYPERF_DOCS_LANG:-zh-cn}

version=""
if [ -f "$root/vendor/composer/installed.json" ] && command -v php >/dev/null 2>&1; then
    version=$(php -r '
        $data = json_decode(file_get_contents($argv[1]), true);
        $packages = $data["packages"] ?? $data;
        foreach ($packages as $package) {
            if (($package["name"] ?? "") === "hyperf/framework") {
                echo ltrim($package["version"] ?? "", "v");
                exit;
            }
        }
    ' "$root/vendor/composer/installed.json" 2>/dev/null || true)
fi

if [ -z "$version" ] && [ -f "$root/composer.json" ] && command -v php >/dev/null 2>&1; then
    version=$(php -r '
        $data = json_decode(file_get_contents($argv[1]), true);
        $constraint = $data["require"]["hyperf/framework"] ?? "";
        if (preg_match("/([0-9]+\.[0-9]+)/", $constraint, $matches)) {
            echo $matches[1];
        }
    ' "$root/composer.json" 2>/dev/null || true)
fi

major_minor=$(printf '%s' "$version" | cut -d. -f1,2)
[ -n "$major_minor" ] || major_minor="3.2"

if [ -n "${HYPERF_DOCS:-}" ] && [ -d "$HYPERF_DOCS" ]; then
    echo "$HYPERF_DOCS"
    exit 0
fi

for candidate in \
    "$root/../hyperf-src/docs/$lang" \
    "$root/../hyperf/docs/$lang" \
    "$root/docs/$lang" \
    "$root/../hyperf-src/docs/en" \
    "$root/../hyperf/docs/en" \
    "$root/docs/en"; do
    if [ -d "$candidate" ]; then
        CDPATH= cd -- "$candidate" && pwd
        exit 0
    fi
done

echo "https://hyperf.wiki/${major_minor}/#/${lang}"
