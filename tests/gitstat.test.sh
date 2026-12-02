#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
GITSTAT="$SCRIPT_DIR/../bin/gitstat"
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

init_repo() {
  local path=$1
  mkdir -p "$path"
  git -C "$path" init -q
  git -C "$path" config user.name "Termux Toolkit Test"
  git -C "$path" config user.email "termux-toolkit-test@example.invalid"
  printf 'test\\n' > "$path/README.md"
  git -C "$path" add README.md
  git -C "$path" commit -qm "test fixture"
}

assert_contains() {
  local output=$1 expected=$2
  if [[ "$output" != *"$expected"* ]]; then
    printf 'Expected output to contain: %s\\nActual output:\\n%s\\n' "$expected" "$output" >&2
    exit 1
  fi
}

init_repo "$TMP_DIR/repo"
mkdir -p "$TMP_DIR/repo/nested/deeper"
output=$(cd "$TMP_DIR/repo/nested/deeper" && bash "$GITSTAT")
assert_contains "$output" "Repository: repo"
assert_contains "$output" "## "

# Git worktrees use a .git file rather than a .git directory.
git -C "$TMP_DIR/repo" worktree add -q -b toolkit-worktree "$TMP_DIR/worktree"
[[ -f "$TMP_DIR/worktree/.git" ]]
mkdir -p "$TMP_DIR/worktree/nested"
output=$(cd "$TMP_DIR/worktree/nested" && bash "$GITSTAT")
assert_contains "$output" "Repository: worktree"
assert_contains "$output" "Branch:     toolkit-worktree"

git -C "$TMP_DIR/worktree" checkout -q --detach
output=$(cd "$TMP_DIR/worktree" && bash "$GITSTAT")
assert_contains "$output" "Branch:     detached at "

# When invoked outside a repository, nearby worktrees are discoverable too.
mkdir -p "$TMP_DIR/nearby"
git -C "$TMP_DIR/repo" worktree add -q "$TMP_DIR/nearby/candidate"
output=$(cd "$TMP_DIR/nearby" && bash "$GITSTAT")
assert_contains "$output" "$TMP_DIR/nearby/candidate"

printf 'PASS: nested directories, linked worktrees, detached HEAD and nearby discovery\\n'
