#!/usr/bin/env bash
set -euo pipefail

lexicon=csw24
rules=
while (($#)); do
    case "$1" in
        --lexicon) lexicon=${2:?missing lexicon}; shift 2 ;;
        --rules) rules=${2:?missing rules}; shift 2 ;;
        *) printf 'Usage: %s [--lexicon csw24|nwl23] [--rules wespa|naspa]\n' "$0" >&2; exit 2 ;;
    esac
done
case "$lexicon" in
    csw24) rules=${rules:-wespa} ;;
    nwl23) rules=${rules:-naspa} ;;
    *) printf 'Unsupported lexicon: %s\n' "$lexicon" >&2; exit 2 ;;
esac
case "$rules" in
    wespa|naspa) ;;
    *) printf 'Unsupported rules: %s\n' "$rules" >&2; exit 2 ;;
esac

harness_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
engine_dir=${CSC_ENGINE_DIR:-$harness_dir/../csc-engine}
engine_bin=${CSC_ENGINE:-$engine_dir/build/engine}
quackle_dir=$(cd -- "${QUACKLE_DIR:-$harness_dir/../quackle}" && pwd)
quackle_app="$quackle_dir/build-qt/Quackle"
if [[ ! -x "$quackle_app" ]]; then
    printf 'Build the patched Qt app first (see README.md): %s\n' "$quackle_app" >&2
    exit 1
fi
if [[ -z "${CSC_ENGINE:-}" && -f "$engine_dir/Makefile" ]]; then
    make -C "$engine_dir" build/engine
fi
if [[ ! -x "$engine_bin" ]]; then
    printf 'Missing engine binary (build csc-engine or set CSC_ENGINE): %s\n' "$engine_bin" >&2
    exit 1
fi
make -C "$harness_dir" "QUACKLE=$quackle_dir" "QUACKLE_LIB=$quackle_dir/build-qt/libquackle/libquackle.a" "build/$lexicon.txt"

export QUACKLE_INDEPENDENT_ENGINE="$engine_bin"
export QUACKLE_INDEPENDENT_WORDS="$harness_dir/build/$lexicon.txt"
export QUACKLE_NATIVE_MATCH="$lexicon"
export QUACKLE_NATIVE_RULES="$rules"
cd -- "$quackle_dir"
exec flock --nonblock --no-fork "$harness_dir/build/batch.lock" "$quackle_app"
