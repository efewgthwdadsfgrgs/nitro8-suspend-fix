#!/bin/bash
# Build flashable Magisk module zip
# Usage: ./build.sh

set -e
cd "$(dirname "$0")"

rm -f nitro8-suspend-fix.zip
mkdir -p module

cp module.prop service.sh post-fs-data.sh sepolicy.rule module/
chmod 644 module/module.prop module/sepolicy.rule
chmod 755 module/service.sh module/post-fs-data.sh

cd module
zip -r ../nitro8-suspend-fix.zip .
cd ..

rm -rf module
echo "Built: nitro8-suspend-fix.zip"
