#!/bin/sh
# Run from backend/. Requires curl, jq and an observer's access token.
set -eu
: "${ACCESS_TOKEN:?Set ACCESS_TOKEN to a signed-in observer access token}"
api=${API_BASE:-http://127.0.0.1:8000/api/v1}
request() {
  curl -fsS -H "Authorization: Bearer $ACCESS_TOKEN" -H "Content-Type: application/json" "$@"
}

target=$(request "$api/targets?q=Andromeda%20Galaxy" | jq -er '.[0].id')
preset=$(request "$api/equipment/presets" | jq -er '.[] | select(.sourceId=="EQ-EYE") | .id')
body=$(jq -n --arg target "$target" --arg preset "$preset" '{
  timeZone:"Africa/Algiers", earliestDepartureAt:"2026-12-04T20:00:00+01:00",
  latestFinishAt:"2026-12-05T01:00:00+01:00",
  targets:[{targetId:$target,technique:"visual",requiredMinutes:20}], gear:{presetId:$preset}
}')
created=$(request -X POST "$api/plans" -d "$body")
id=$(echo "$created" | jq -er '.id')
saved=$(request "$api/plans/$id")
edit=$(echo "$saved" | jq '{expectedVersion:.inputVersion,targets:{edit:[{id:.targets[0].id,requiredMinutes:30}]}}')
request -X PATCH "$api/plans/$id" -d "$edit" | jq '{id,inputVersion,targets,currentGearId}'
