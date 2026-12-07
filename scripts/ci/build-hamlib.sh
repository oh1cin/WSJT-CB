#!/usr/bin/env bash
set -euo pipefail

prefix=${1:?installation prefix required}
linkage=${2:-static}
work=${3:-build-user/hamlib-ci}
mkdir -p "$work"
curl --fail --location --retry 3 \
  https://github.com/Hamlib/Hamlib/releases/download/4.6.5/hamlib-4.6.5.tar.gz \
  --output "$work/hamlib.tar.gz"
printf '%s  %s\n' 90d6f1dba59417c00f8f4545131c7efd31930cd0e178598980a8210425e3852e "$work/hamlib.tar.gz" | sha256sum --check
tar -xzf "$work/hamlib.tar.gz" -C "$work"
cd "$work/hamlib-4.6.5"
# Newer MinGW GCC treats implicit declarations as errors; Hamlib 4.6.5
# uses assert() in lib/precise_time.c without including <assert.h>.
if ! grep -q '^#include <assert.h>' lib/precise_time.c; then
  sed -i 's|^#include <errno.h>|#include <assert.h>\n#include <errno.h>|' lib/precise_time.c
fi
grep -q '^#include <assert.h>' lib/precise_time.c
# Keep the pre-GCC-14 behaviour for any similar old-style C in Hamlib 4.6.5
export CFLAGS="${CFLAGS:--g -O2} -Wno-error=implicit-function-declaration -Wno-error=incompatible-pointer-types -Wno-error=int-conversion"
if [[ $linkage == shared ]]; then
  flags=(--enable-shared --disable-static)
else
  flags=(--disable-shared --enable-static)
fi
./configure --prefix="$prefix" "${flags[@]}" --without-readline --disable-cxx-binding
make -j"${BUILD_JOBS:-4}"
make install
