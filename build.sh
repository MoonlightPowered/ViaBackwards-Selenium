#!/usr/bin/env bash
# ViaBackwards + the patches in patches/, kept as "upstream clone + git am", like a gitpatcher setup.
#
#   ./build.sh apply            clone (or fetch) upstream into upstream/, reset branch "patched" to UPSTREAM_REF and git am every
#                               patch in patches/; stops with exit code 1 (and leaves upstream/ unpatched) if any patch fails
#   ./build.sh build            ./gradlew build in upstream/, copy the plugin jar to dist/
#   ./build.sh all              apply + build (default)
#   ./build.sh rebuild-patches  regenerate patches/ from the commits on "patched" on top of the base apply used
#
# SKIP_TESTS=true builds without running upstream's tests.
#
# UPSTREAM_URL (default https://github.com/ViaVersion/ViaBackwards) and UPSTREAM_REF (a commit, tag or origin/<branch>;
# default: upstream's default branch) select what is patched. The applied base commit is written to upstream/.git/patch-base
# and dist/upstream-commit.txt.
set -euo pipefail
cd "$(dirname "$0")"
ROOT=$PWD
UPSTREAM_URL=${UPSTREAM_URL:-https://github.com/ViaVersion/ViaBackwards}
UPSTREAM_REF=${UPSTREAM_REF:-}
GIT_ID=(-c user.name="Selenium Patches" -c user.email="noreply@example.invalid")

apply() {
    if [ ! -d upstream/.git ]; then
        git clone "$UPSTREAM_URL" upstream
    fi
    cd upstream
    if [ -d .git/rebase-apply ]; then
        git am --abort
    fi
    if [ -n "$(git status --porcelain)" ]; then
        echo "upstream/ has uncommitted changes, commit them on 'patched' and run rebuild-patches first" >&2
        exit 1
    fi
    git fetch --quiet origin
    git remote set-head origin --auto > /dev/null
    local ref=${UPSTREAM_REF:-origin/HEAD}
    local base
    base=$(git rev-parse --verify "$ref^{commit}")
    git checkout --quiet -B patched "$base"
    echo "$base" > .git/patch-base
    shopt -s nullglob
    local patches=("$ROOT"/patches/*.patch)
    if [ ${#patches[@]} -gt 0 ] && ! git "${GIT_ID[@]}" am --3way --quiet "${patches[@]}"; then
        git am --abort
        git checkout --quiet -B patched "$base"
        echo "PATCHES DO NOT APPLY to $base ($ref)" >&2
        exit 1
    fi
    echo "applied ${#patches[@]} patch(es) on $base ($ref)"
}

build() {
    local args=(build --console=plain)
    if [ "${SKIP_TESTS:-}" = "true" ]; then
        args+=(-x test)
    fi
    (cd upstream && ./gradlew "${args[@]}")
    rm -rf dist
    mkdir -p dist
    cp upstream/build/libs/ViaBackwards-*.jar dist/
    cp upstream/.git/patch-base dist/upstream-commit.txt
    ls -l dist
}

rebuild_patches() {
    local base
    base=$(cat upstream/.git/patch-base)
    rm -f patches/*.patch
    (cd upstream && git format-patch --quiet --zero-commit --no-signature --no-stat --full-index -o "$ROOT/patches" "$base..patched")
    ls patches
}

case "${1:-all}" in
    apply) apply ;;
    build) build ;;
    all) (apply) && build ;;
    rebuild-patches) rebuild_patches ;;
    *) echo "usage: $0 [apply|build|all|rebuild-patches]" >&2; exit 2 ;;
esac
