#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p release
package() {
  (cd "$1" && "${VSCE:-vsce}" package --no-dependencies --out "../release/$2.vsix")
}
package after-hours Nightshift-After-Hours
package theme Nightshift-Dither
