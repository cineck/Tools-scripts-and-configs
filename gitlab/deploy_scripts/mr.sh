#!/bin/bash
GITLAB_URL="https://$GITLAB_URL"
PROJECT_ID="$CI_PROJECT_ID"
TOKEN="$GIT_ACCESS_TOKEN"
API="${GITLAB_URL}/api/v4/projects/${PROJECT_ID}/merge_requests"

echo $PROJECT_ID
echo $API

# List MRs to stable
echo "=== MRs to stable ==="
curl -s "${API}?target_branch=stable&state=opened" \
  -H "PRIVATE-TOKEN: $TOKEN" | jq '.[] | "\(.iid): \(.source_branch)"'

# List MRs to develop
echo -e "\n=== MRs to develop ==="
curl -s "${API}?target_branch=develop&state=merged" \
  -H "PRIVATE-TOKEN: $TOKEN" | jq '.[] | "\(.iid): \(.source_branch)"'

# Get branches
STABLE=$(curl -s "${API}?target_branch=stable&state=opened" \
  -H "PRIVATE-TOKEN: $TOKEN" | jq -r '.[].source_branch' | sort)
DEVELOP=$(curl -s "${API}?target_branch=develop&state=merged" \
  -H "PRIVATE-TOKEN: $TOKEN" | jq -r '.[].source_branch' | sort)

# Find missing in stable
echo -e "\n=== Missing in stable ==="
MISSING=$(comm -23 <(echo "$DEVELOP") <(echo "$STABLE"))

if [ -z "$MISSING" ]; then
  echo "All branches exist in stable!"
else
  echo "$MISSING"
  
  # Create MRs (with change detection)
  echo -e "\n=== Creating MRs ==="
  while read -r branch; do
    # CHECK: Compare commits between branches before creating MR
    COMMITS_DIFF=$(curl -s "${GITLAB_URL}/api/v4/projects/${PROJECT_ID}/repository/compare?from=stable&to=${branch}" \
      -H "PRIVATE-TOKEN: $TOKEN" | jq '.commits | length')
    
    if [ "$COMMITS_DIFF" -eq 0 ]; then
      echo "⊘ Skipping $branch (no new commits)"
      continue
    fi
    
    echo "✓ Creating MR for $branch ($COMMITS_DIFF new commits)"
    
    # Get author from develop MR
    AUTHOR_ID=$(curl -s "${API}?target_branch=develop&source_branch=${branch}&state=merged" \
      -H "PRIVATE-TOKEN: $TOKEN" | jq -r '.[0].author.id // empty')
    
    curl -s -X POST "$API" \
      -H "PRIVATE-TOKEN: $TOKEN" \
      -H "Content-Type: application/json" \
      -d '{
        "source_branch": "'$branch'",
        "target_branch": "stable",
        "title": "Merge '$branch' to stable",
        "reviewer_ids": ['$AUTHOR_ID'],
        "remove_source_branch": true
      }' | jq '.iid, .web_url'
  done <<< "$MISSING"
fi