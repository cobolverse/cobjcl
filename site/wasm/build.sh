#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Build cobjcl and the examples' programs for the page in site/: the same
# COBOL as build/cobjcl, translated to C by cobc and to WebAssembly by
# Emscripten, with GnuCOBOL's runtime.
#
# Needs Ubuntu 26.04 with deb-src enabled and: gnucobol3 emscripten m4 gcc.
# GMP and libcob come from the Ubuntu source archive, so they are the same
# versions as the cobc that translates the programs.
#
#   site/wasm/build.sh OUTDIR     (the libraries are kept in $COBJCL_WASM)
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
mkdir -p "$1"
OUT=$(cd "$1" && pwd)
W=${COBJCL_WASM:-$ROOT/build/wasm}
mkdir -p "$W/src"
W=$(cd "$W" && pwd)
export EM_CACHE=$W/emcache
if [[ ! -d $EM_CACHE ]]; then
    mkdir -p "$EM_CACHE"
    cp -r /usr/share/emscripten/cache/. "$EM_CACHE/" 2>/dev/null || true
fi

log() { echo "== $*" >&2; }
run() { "$@" > "$W/last.log" 2>&1 || { tail -40 "$W/last.log" >&2; exit 1; }; }
get() { [[ -n $(ls "$W/src/$1"_*.orig.tar.* 2>/dev/null) ]] || (cd "$W/src" && run apt-get source --download-only "$1"); }

if [[ ! -f $W/out/lib/libgmp.a ]]; then
    log "GMP for WebAssembly"
    get gmp
    rm -rf "$W/gmp"; mkdir -p "$W/gmp"
    tar xf "$W"/src/gmp_*.orig.tar.* -C "$W/gmp" --strip 1
    cd "$W/gmp"
    # Ubuntu's tarball leaves out the (GFDL) manual; configure still wants it
    mkdir -p doc; printf 'all install clean check:\n\t@true\n' > doc/Makefile.in
    run env CC_FOR_BUILD=gcc emconfigure ./configure --host=none --disable-assembly \
        --disable-shared --enable-static --prefix="$W/out" CFLAGS=-O2
    run emmake make -j"$(nproc)"
    run emmake make install
fi

if [[ ! -f $W/cob/libcob/.libs/libcob.a ]]; then
    log "GnuCOBOL's runtime for WebAssembly"
    get gnucobol3
    rm -rf "$W/cob"; mkdir -p "$W/cob"
    tar xf "$W"/src/gnucobol3_*.orig.tar.* -C "$W/cob" --strip 1
    cd "$W/cob"
    run emconfigure ./configure --host=wasm32-unknown-emscripten --without-db \
        --without-curses --without-xml2 --without-json --disable-nls \
        --disable-shared --enable-static --with-gnu-ld \
        CFLAGS="-O2 -I$W/out/include" CPPFLAGS="-I$W/out/include" \
        LDFLAGS="-L$W/out/lib" LIBS=-lgmp
    run emmake make -C lib
    run emmake make -C libcob -j"$(nproc)"
fi

# program NAME MAIN.cbl [SUBPROGRAM.cbl...]: OUT/NAME.mjs and OUT/NAME.wasm
program() {
    local name=$1 main=$2 gen=$W/gen/$1 f
    shift 2
    log "$name.wasm"
    rm -rf "$gen"; mkdir -p "$gen"; cd "$gen"
    cobc -C -x -fstatic-call -I "$ROOT/src/copy" -o main.c "$main"
    for f in "$@"; do
        cobc -C -fstatic-call -I "$ROOT/src/copy" -o "$(basename "$f" .cbl).c" "$f"
    done
    # libcob ends a program by calling it with one argument, whatever it
    # takes: C lets that pass, WebAssembly only with EMULATE_...CASTS
    run emcc -Os -w -fsigned-char -I"$W/cob" -I"$W/out/include" ./*.c \
        "$W/cob/libcob/.libs/libcob.a" "$W/cob/lib/.libs/libsupport.a" \
        "$W/out/lib/libgmp.a" --js-library "$HERE/library_page.js" \
        -sMODULARIZE=1 -sEXPORT_ES6=1 -sENVIRONMENT=web,worker \
        -sWASM_ASYNC_COMPILATION=0 -sINVOKE_RUN=0 -sEXIT_RUNTIME=1 \
        -sALLOW_MEMORY_GROWTH=1 -sINITIAL_MEMORY=33554432 -sSTACK_SIZE=1048576 \
        -sFORCE_FILESYSTEM=1 -sEMULATE_FUNCTION_POINTER_CASTS=1 \
        -sEXPORTED_RUNTIME_METHODS='["FS","ENV","callMain"]' \
        -o "$OUT/$name.mjs"
}

program cobjcl "$ROOT/src/app/COBJCL.cbl" "$ROOT/src/app/JCLFILE.cbl" "$ROOT"/src/lib/*.cbl
program paycomp "$ROOT/examples/ACME/SOURCE/PAYCOMP"
ls -l "$OUT" >&2
