#!/bin/sh
# アプリと同じ文面から、公開する Web ページと app-ads.txt を web/public に作る。運営者名・問い合わせ先・AdMob の ID は Config/Local.xcconfig から入れる
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
xcrun swiftc -o "$work/generate" Apps/Shared/PolicyText.swift web/generator/main.swift
"$work/generate" Config/Local.xcconfig web/public
