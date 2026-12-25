#!/bin/sh
# Builds the iPhone web app into app/build/iphone (served at <site>/app/).
set -e
cd "$(dirname "$0")/.."
flutter build web -t lib/web_main.dart --release --pwa-strategy=none
rm -rf build/iphone
cp -r build/web build/iphone
cp iphone/manifest.json iphone/ll-sw.js iphone/ll-web.js build/iphone/
cp iphone/apple-180.png build/iphone/icons/
sed 's|\$FLUTTER_BASE_HREF|./|' iphone/index.html > build/iphone/index.html
