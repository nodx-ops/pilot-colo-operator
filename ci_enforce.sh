#!/usr/bin/env bash
# Concierge CI Enforcement Script
# Usage: ci_enforce.sh <repo_name>
# Called by CI to enforce concierge best practices

set -euo pipefail

REPO_NAME="${1:-unknown}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BRAIN_DIR="${REPO_ROOT}/../../.brain"

# Find brain if not in expected location
if [[ ! -d "$BRAIN_DIR" ]]; then
    BRAIN_DIR=$(find /Users/mikebryant/Documents -maxdepth 2 -name ".brain" -type d 2>/dev/null | head -1)
fi

echo "=== Concierge Enforcement for $REPO_NAME ==="

# 1. Verify plan exists and is approved
if [[ -d "$BRAIN_DIR" && -f "$BRAIN_DIR/brain.config.yaml" ]]; then
    TRACK_DIR=$(find "$BRAIN_DIR/tracks/in-progress" -maxdepth 1 -type d -name "*${REPO_NAME}*" 2>/dev/null | head -1)
    if [[ -n "$TRACK_DIR" && -f "$TRACK_DIR/plan.md" ]]; then
        if grep -q '^[-*] \[[xX]\]' "$TRACK_DIR/plan.md" 2>/dev/null; then
            echo "✅ Plan exists and has approved items"
        else
            echo "❌ Plan exists but no items approved"
            exit 1
        fi
    fi
fi

# 2. Run verification
if [[ -f "$REPO_ROOT/../../.brain/brain.config.yaml" ]]; then
    if command -v concierge_verify >/dev/null 2>&1; then
        echo "Running verification..."
        concierge_verify --repo "$REPO_NAME" --mode full || exit 1
    fi
fi

# 3. Check guard verdict
if [[ -d "$BRAIN_DIR/tracks/in-progress" ]]; then
    LATEST_VERDICT=$(find "$BRAIN_DIR/tracks/in-progress" -name "guard-verdict-*.md" -type f 2>/dev/null | xargs ls -t 2>/dev/null | head -1)
    if [[ -n "$LATEST_VERDICT" ]]; then
        if grep -q 'VERDICT: PASS' "$LATEST_VERDICT" 2>/dev/null; then
            echo "✅ Latest guard verdict is PASS"
        else
            echo "❌ Latest guard verdict is not PASS"
            exit 1
        fi
    fi
fi

# 4. Regression test check for bug fixes
MSG=$(git log -1 --pretty=%B 2>/dev/null || echo "")
if [[ "$MSG" =~ ^fix\  ]]; then
    NEW_TESTS=$(git diff --name-only HEAD~1..HEAD 2>/dev/null | grep -iE 'test|spec' | head -5)
    if [[ -n "$NEW_TESTS" ]]; then
        echo "✅ New tests found in bug fix:"
        echo "$NEW_TESTS"
    else
        echo "⚠️ No new test files detected in bug fix commit"
    fi
fi

# 5. Guard verdict requirement
if [[ -d "$BRAIN_DIR/tracks/in-progress" ]]; then
    LATEST_VERDICT=$(find "$BRAIN_DIR/tracks/in-progress" -name "guard-verdict-*.md" -type f 2>/dev/null | xargs ls -t 2>/dev/null | head -1)
    if [[ -n "$LATEST_VERDICT" ]]; then
        if grep -q 'VERDICT: PASS' "$LATEST_VERDICT" 2>/dev/null; then
            echo "✅ Guard verdict is PASS"
        else
            echo "❌ Latest guard verdict is not PASS"
            exit 1
        fi
    fi
fi

echo "=== Enforcement passed ==="