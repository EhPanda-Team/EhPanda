#!/bin/sh
set -eu

thin_directory() {
  dir="$1"
  sdk="$2"
  for file in "$dir"/*; do
    [ -e "$file" ] || continue
    if [ -f "$file" ]; then
      mime=$(file --mime-type -b "$file")
      if [ "$mime" = 'application/x-mach-binary' ] || [ "${file##*.}" = dylib ]; then
        echo "thin $file"
        archs=$(xcrun -sdk "$sdk" lipo -archs "$file")
        if [ "$archs" != 'arm64' ]; then
          xcrun -sdk "$sdk" lipo "$file" -thin arm64 -output "$file"
        fi
        xcrun -sdk "$sdk" bitcode_strip "$file" -r -o "$file"
        strip -S -x "$file" -o "$file"
      fi
    fi
    if [ -d "$file" ]; then
      thin_directory "$file" "$sdk"
    fi
  done
}

if [ $# -eq 0 ]; then
  echo "no argument"
else
  if [ $# -ge 2 ]; then
    sdk="$2"
  else
    sdk='iphoneos'
  fi
  case "$sdk" in
    iphoneos | xros) ;;
    *)
      echo "unsupported sdk: $sdk" >&2
      exit 1
      ;;
  esac
  thin_directory "$1" "$sdk"
fi
