#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
RUN_TESTS=1

while [ $# -gt 0 ]; do
    case "$1" in
        --no-tests)
            RUN_TESTS=0
            shift
            ;;
        *)
            echo "Unknown argument: $1" >&2
            exit 2
            ;;
    esac
done

cd "$ROOT"

require_tool() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "error: $1 is not installed (brew install $1); the fast lint cannot pass without it" >&2
        exit 1
    fi
}

tracked() {
    git ls-files -z -- "$@"
}

for tool in ruff shellcheck shfmt actionlint; do
    require_tool "$tool"
done

echo "==> Checking the Xcode dependency allowlist, the SwiftLintPlugins pins and the test plans"
python3 Scripts/lint/check_repo.py

echo "==> Checking the string catalogs"
python3 Scripts/catalog/check_catalogs.py >/dev/null

# A hook in a linked worktree is handed GIT_DIR and GIT_INDEX_FILE of this repository, and a test's `git init` and
# `git add` in a temporary directory would then write to it. So the tests run without git's variables.
run_tests() (
    while IFS= read -r name; do
        unset "$name"
    done < <(git rev-parse --local-env-vars)

    echo "==> Testing the scripts"
    failed=0
    while IFS= read -r directory; do
        python3 -m unittest discover -s "$directory" -p 'test_*.py' || failed=1
    done < <(find Scripts actions-tool -name 'test_*.py' -exec dirname {} \; | sort -u)
    if [ "$failed" -ne 0 ]; then
        exit 1
    fi

    echo "==> Checking that no cookie is logged in the clear"
    Scripts/Tests/check-cookie-logging-tests.sh
    Scripts/check-cookie-logging.sh
)

if [ "$RUN_TESTS" -eq 1 ]; then
    run_tests
fi

echo "==> Checking for lint suppression comments"
if tracked '*.py' '*.sh' '.githooks/*' | xargs -0 grep -n -E '#[[:space:]]*(noqa|type:[[:space:]]*ignore|ruff:[[:space:]]*noqa|shellcheck[[:space:]]+disable)'; then
    echo "error: fix the finding instead of suppressing it" >&2
    exit 1
fi

echo "==> Running Ruff"
tracked '*.py' | xargs -0 ruff check --no-cache

echo "==> Running ShellCheck"
tracked '*.sh' '.githooks/*' | xargs -0 shellcheck --severity=style

echo "==> Checking shell formatting (shfmt, styled by .editorconfig)"
tracked '*.sh' '.githooks/*' | xargs -0 shfmt -d

echo "==> Running actionlint"
actionlint

echo "==> Fast lint passed"
