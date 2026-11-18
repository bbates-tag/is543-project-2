#!/bin/zsh
# Usage: capture.sh <device-udid> <prefix> <screen>...
# Relaunches DishReview on each seeded screen and saves a screenshot.
dev=$1; prefix=$2; shift 2
out="$(dirname $0)/screenshots"
for s in "$@"; do
  xcrun simctl terminate $dev edu.is543.DishReview >/dev/null 2>&1
  xcrun simctl launch $dev edu.is543.DishReview -screen $s >/dev/null
  sleep 3
  xcrun simctl io $dev screenshot "$out/${prefix}_${s}.png" >/dev/null 2>&1 && echo "saved ${prefix}_${s}.png"
done
