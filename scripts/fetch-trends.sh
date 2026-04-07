#!/bin/bash
# ═══════════════════════════════════════════════════════════════
#  fetch-trends.sh — Fetch trends → JSON for skill-notes curation
# ═══════════════════════════════════════════════════════════════
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
INBOX_DIR="$PROJECT_DIR/inbox"
DATE=$(date +%Y%m%d)
OUT_FILE="$INBOX_DIR/$DATE.json"

mkdir -p "$INBOX_DIR"

TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${CYAN}  skill-notes — Fetching trends $(date +%Y-%m-%d)${NC}"
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

# ── Parallel fetch ────────────────────────────────────────────

echo -e "${YELLOW}[1/5]${NC} Hacker News..."
curl -s "https://hn.algolia.com/api/v1/search?tags=front_page&hitsPerPage=25" \
  | jq '[.hits[] | {
      id: .objectID,
      title: .title,
      url: (.url // ("https://news.ycombinator.com/item?id=" + .objectID)),
      source: "Hacker News",
      category: "tech",
      points: .points,
      comments: .num_comments,
      link: ("https://news.ycombinator.com/item?id=" + .objectID),
      summary: (if .story_text then (.story_text | gsub("<[^>]*>"; "") | .[:200]) else null end)
    }]' > "$TMP_DIR/hn.json" 2>/dev/null &

echo -e "${YELLOW}[2/5]${NC} Reddit AI..."
(for sub in MachineLearning LocalLLaMA ClaudeAI; do
  curl -s -H "User-Agent: skill-notes/1.0" \
    "https://old.reddit.com/r/$sub/hot.json?t=day&limit=8" 2>/dev/null
done) | jq -s '[.[].data.children[]? | {
    id: .data.id,
    title: .data.title,
    url: ("https://www.reddit.com" + .data.permalink),
    source: ("r/" + .data.subreddit),
    category: "ai",
    points: .data.ups,
    comments: .data.num_comments,
    link: (if .data.url_overridden_by_dest then .data.url_overridden_by_dest else ("https://www.reddit.com" + .data.permalink) end),
    summary: (if .data.selftext and (.data.selftext | length) > 0 then (.data.selftext | .[:200]) else null end)
  }]' > "$TMP_DIR/reddit_ai.json" 2>/dev/null &

echo -e "${YELLOW}[3/5]${NC} Reddit Games & Graphics..."
(for sub in gamedev GraphicsProgramming opengl vulkan; do
  curl -s -H "User-Agent: skill-notes/1.0" \
    "https://old.reddit.com/r/$sub/hot.json?t=day&limit=8" 2>/dev/null
done) | jq -s '[.[].data.children[]? | {
    id: .data.id,
    title: .data.title,
    url: ("https://www.reddit.com" + .data.permalink),
    source: ("r/" + .data.subreddit),
    category: "graphics",
    points: .data.ups,
    comments: .data.num_comments,
    link: (if .data.url_overridden_by_dest then .data.url_overridden_by_dest else ("https://www.reddit.com" + .data.permalink) end),
    summary: (if .data.selftext and (.data.selftext | length) > 0 then (.data.selftext | .[:200]) else null end)
  }]' > "$TMP_DIR/reddit_gfx.json" 2>/dev/null &

echo -e "${YELLOW}[4/5]${NC} Reddit Science & Productivity..."
(for sub in productivity neuroscience; do
  curl -s -H "User-Agent: skill-notes/1.0" \
    "https://old.reddit.com/r/$sub/hot.json?t=day&limit=8" 2>/dev/null
done) | jq -s '[.[].data.children[]? | {
    id: .data.id,
    title: .data.title,
    url: ("https://www.reddit.com" + .data.permalink),
    source: ("r/" + .data.subreddit),
    category: "science",
    points: .data.ups,
    comments: .data.num_comments,
    link: (if .data.url_overridden_by_dest then .data.url_overridden_by_dest else ("https://www.reddit.com" + .data.permalink) end),
    summary: (if .data.selftext and (.data.selftext | length) > 0 then (.data.selftext | .[:200]) else null end)
  }]' > "$TMP_DIR/reddit_sci.json" 2>/dev/null &

echo -e "${YELLOW}[5/5]${NC} Dev.to..."
curl -s "https://dev.to/api/articles?per_page=15&top=1" \
  | jq '[.[] | {
      id: (.id | tostring),
      title: .title,
      url: .url,
      source: "Dev.to",
      category: "tech",
      points: .positive_reactions_count,
      comments: .comments_count,
      link: .url,
      tags: (.tag_list // []),
      summary: (if .description and (.description | length) > 0 then (.description | .[:200]) else null end)
    }]' > "$TMP_DIR/devto.json" 2>/dev/null &

wait
echo ""
echo -e "${GREEN}All sources fetched!${NC} Merging..."

# ── Merge all into single JSON ────────────────────────────────

jq -s '{
  date: "'"$(date +%Y-%m-%d)"'",
  fetched_at: "'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'",
  items: (add | map(. + {status: "pending"}))
}' "$TMP_DIR"/hn.json "$TMP_DIR"/reddit_ai.json "$TMP_DIR"/reddit_gfx.json \
   "$TMP_DIR"/reddit_sci.json "$TMP_DIR"/devto.json > "$OUT_FILE"

COUNT=$(jq '.items | length' "$OUT_FILE")
echo ""
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Done!${NC} $COUNT items saved to $OUT_FILE"
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "Run 'npm start' to open the curation UI"
