#!/bin/sh
# Reproduce the Chréa night using organizer data. Creates a draft and a comparison.
set -eu
: "${ACCESS_TOKEN:?Set ACCESS_TOKEN to your observer access token}"
api=${API_BASE:-http://127.0.0.1:8000/api/v1}
request() {
  curl -fsS -H "Authorization: Bearer $ACCESS_TOKEN" -H 'Content-Type: application/json' "$@"
}
site=$(request "$api/sites?lat=36.4251&lon=2.8782&radiusKm=0.05" | jq -er '.[] | select(.sourceId=="SITE-0001") | .id')
target=$(request "$api/targets?q=Andromeda%20Galaxy" | jq -er '.[] | select(.sourceId=="M31") | .id')
preset=$(request "$api/equipment/presets" | jq -er '.[] | select(.sourceId=="EQ-REFR") | .id')
body=$(jq -n --arg site "$site" --arg target "$target" --arg preset "$preset" '{
  origin:{lat:36.4251,lon:2.8782}, siteSelection:{mode:"fixed",siteId:$site},
  timeZone:"Africa/Algiers", earliestDepartureAt:"2026-12-01T21:45:00+01:00",
  latestFinishAt:"2026-12-01T23:00:00+01:00",gear:{presetId:$preset},
  targets:[{targetId:$target,technique:"visual",priority:4,mustSee:true,requiredMinutes:15}]
}')
plan=$(request -X POST "$api/plans" -d "$body")
url="$api/plans/$(printf '%s' "$plan" | jq -er '.id')/recommendations"
compare=$(printf '%s' "$plan" | jq '{expectedVersion:.inputVersion,setupMinutes:2,weather:"organizer"}')
run=$(request -X POST "$url" -d "$compare")
request "$url/$(printf '%s' "$run" | jq -er '.id')" | jq '{id,status,options:[.options[] | {rank,site:.site.name,slots,warnings,reasons}]}'
