#!/bin/bash
# Baut x4koop.so (Linux) und x4koop.dll (Windows) in einem Debian-12-Container.
# Älteres glibc als Arch/CachyOS: die .so läuft dadurch auch auf älteren Systemen.
set -eu
cd "$(dirname "$0")/../x4koop/native"
docker run --rm -v "$PWD:/src" -w /src debian:12 bash -c '
  apt-get update -qq >/dev/null && apt-get install -y -qq gcc gcc-mingw-w64-x86-64 >/dev/null 2>&1
  gcc -O2 -shared -fPIC -fvisibility=hidden -Wall -Wno-format-truncation -o x4koop.so x4koop.c -ldl
  x86_64-w64-mingw32-gcc -O2 -shared -Wall -Wno-format-truncation -static-libgcc -o x4koop.dll x4koop.c
  chown '"$(id -u):$(id -g)"' x4koop.so x4koop.dll'
ls -l x4koop.so x4koop.dll
