#!/usr/bin/env bash
# Use the original RPC and build tools, but only this checkout's business logic.
set -euo pipefail
[[ $# == 0 ]] || { echo 'Usage: bash scripts/test.sh' >&2; exit 2; }
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/gee-logic.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
revision=a6fa4f4890051245652d3d9b313a70ca497e5d08
if [[ -n "${GEE_SOURCES:-}" ]]; then
  repo="$GEE_SOURCES/GeeBackendService"
  [[ -d "$repo/.git" || -f "$repo/.git" ]] || { echo 'Missing local clone of GeeBackendService' >&2; exit 1; }
else
  repo="$work/backend.git"
  git init --quiet --bare "$repo"
  GIT_TERMINAL_PROMPT=0 git -C "$repo" fetch --quiet --no-tags --depth=1 \
    https://github.com/Project-Gee-MH-Advocacy/GeeBackendService.git "$revision"
fi
git -C "$repo" archive "$revision:agent" .java-version build.sh GeeRpcFormat \
  scripts/check-lock.sh scripts/prompts.sh scripts/resolve.sh scripts/rpc.sh \
  sources.lock prompts.sha256 | tar -xf - -C "$work"
cmp .java-version "$work/.java-version"
mkdir "$work/GeeAgentBusinessLogicImpl"
# The locked backend consumes the original source layout.
legacy="$work/GeeAgentBusinessLogicImpl/src"
mkdir -p "$legacy/main" "$legacy/test"
cp -R src "$legacy/main/java"
cp -R tst "$legacy/test/java"
bash "$work/build.sh" --logic-only
