#!/bin/bash
# shoot.sh "<simulator type>" <large|small>: unit tests (large), then photographs every -demo screen, then plays the real app by tapping.
if git -C "$GITHUB_WORKSPACE" log -1 --format=%s | grep -q "\[quick\]"; then ONLY="-only-testing:ShotTests/PlayTests/test0NewPlayerPathGameAndPractice -only-testing:ShotTests/PlayTests/test5PuzzleStop"; fi
T="$1"; OUT="$GITHUB_WORKSPACE/simulator-results/$2"; mkdir -p "$OUT"
cd "$GITHUB_WORKSPACE/KnightPath"; APPID=com.knightpath.app
APP=$(find /tmp/dd/Build/Products -name KnightPath.app -maxdepth 3 | head -1)
RT=$(xcrun simctl list runtimes -j | python3 -c "import json,sys;r=[x for x in json.load(sys.stdin)['runtimes'] if x['platform']=='iOS' and x['isAvailable']];print(r[-1]['identifier'])")
ID=$(xcrun simctl create "$T" "$T" "$RT"); xcrun simctl boot "$ID"; xcrun simctl bootstatus "$ID" -b >/dev/null
xcrun simctl status_bar "$ID" override --time 9:41 --batteryState charged --batteryLevel 100
D=/tmp/kpshots/$(echo "$T" | tr ' ' '-'); mkdir -p "$D"
if [ "$2" = large ]; then
  xcodebuild test-without-building -project KnightPath.xcodeproj -scheme KnightPath -destination "id=$ID" -derivedDataPath /tmp/dd > /tmp/unit.txt 2>&1
  grep -v CoreData /tmp/unit.txt | grep -E "Test Case.*(passed|failed)|error:|Executed|Fatal" | cut -c1-400 | sort -u > "$OUT/unit-tests.txt"; tail -90 "$OUT/unit-tests.txt"
  xcrun simctl uninstall "$ID" $APPID
fi
xcrun simctl install "$ID" "$APP"
xcrun simctl launch "$ID" $APPID -demo home >/dev/null; sleep 6
while read -r F W ARGS <&3; do
  [ -z "$F" ] && continue
  xcrun simctl launch --terminate-running-process "$ID" $APPID -demo $ARGS >/dev/null || echo "$F: did not launch" | tee -a "$D/observations.txt"
  sleep "$W"
  for k in 1 2 3; do xcrun simctl io "$ID" screenshot "$D/$F.png" 2>/dev/null; [ "$(stat -f %z "$D/$F.png")" -gt 150000 ] && break; sleep 3; done
  xcrun simctl spawn "$ID" launchctl list | grep -q "$APPID" || echo "$F: app is not running" | tee -a "$D/observations.txt"
done 3< SimulatorShots/screens.txt
xcrun simctl uninstall "$ID" $APPID; xcrun simctl install "$ID" "$APP"
xcrun simctl spawn "$ID" defaults write com.apple.Accessibility ReduceMotionEnabled -int 1   # lets the tapping test settle
xcodebuild test -project KnightPathShots.xcodeproj -scheme Shots -destination "id=$ID" ${ONLY} -derivedDataPath /tmp/ddui > /tmp/test.txt 2>&1
grep -E "Test Case.*(passed|failed)|error:|crash|Fatal|FAILED" /tmp/test.txt | grep -v "^objc" | cut -c1-500 | head -60 | tee "$OUT/play-tests.txt"
for c in $(find ~/Library/Logs/DiagnosticReports -name 'KnightPath*' 2>/dev/null); do head -c 60000 "$c" > "$OUT/crash-$(basename "$c").txt"; done
for f in "$D"/*.png; do sips -s format jpeg -s formatOptions 85 --resampleWidth 750 "$f" --out "$OUT/$(basename "$f" .png).jpg" >/dev/null; done
cp "$D/observations.txt" "$OUT/" 2>/dev/null; cat "$D/observations.txt"; ls "$OUT"; exit 0
