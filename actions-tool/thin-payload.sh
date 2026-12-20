#!/bin/sh

thin_directory() {
  for file in "$1"/*; do
    if [ -f "$file" ]; then
      mime=$(file --mime-type -b "$file")
      if [ "$mime" = 'application/x-mach-binary' ] || [ "${file##*.}" = dylib ]; then
        echo "thin $file"
        xcrun -sdk iphoneos lipo "$file" -thin arm64 -output "$file"
        xcrun -sdk iphoneos bitcode_strip "$file" -r -o "$file"
        strip -S -x "$file" -o "$file"
      fi
    fi
    if [ -d "$file" ]; then
      thin_directory "$file"
    fi
  done
}

if [ $# -eq 0 ]; then
  echo "no argument"
else
  thin_directory "$1"
fi
