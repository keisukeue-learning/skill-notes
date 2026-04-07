#!/bin/bash
# ═══════════════════════════════════════════════════════════════
#  fetch-trends.sh — Fetch tech skill trends → JSON
#  Focus: AI tools, Claude Code, Python AI libs, integrations,
#         automation, sound/audio AI, creative tech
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
echo -e "${CYAN}  Focus: AI tools / automation / integrations${NC}"
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

# ── 1. HN — AI tools, Claude, Codex, automation ──────────────
echo -e "${YELLOW}[1/8]${NC} Hacker News (AI / automation)..."
curl -s "https://hn.algolia.com/api/v1/search?query=claude+OR+codex+OR+openai+OR+anthropic+OR+automation+OR+AI+agent&tags=story&hitsPerPage=20" \
  | jq '[.hits[] | {
      id: .objectID,
      title: .title,
      url: (.url // ("https://news.ycombinator.com/item?id=" + .objectID)),
      source: "Hacker News",
      category: "ai-tools",
      points: .points,
      comments: .num_comments,
      link: ("https://news.ycombinator.com/item?id=" + .objectID),
      summary: (if .story_text then (.story_text | gsub("<[^>]*>"; "") | .[:200]) else null end)
    }]' > "$TMP_DIR/hn.json" 2>/dev/null &

# ── 2. Reddit — Claude Code / AI coding tools ────────────────
echo -e "${YELLOW}[2/8]${NC} Reddit — Claude Code & AI coding..."
(for sub in ClaudeAI ChatGPTCoding ArtificialIntelligence; do
  curl -s -H "User-Agent: skill-notes/1.0" \
    "https://old.reddit.com/r/$sub/hot.json?t=day&limit=10" 2>/dev/null
done) | jq -s '[.[].data.children[]? | {
    id: .data.id,
    title: .data.title,
    url: ("https://www.reddit.com" + .data.permalink),
    source: ("r/" + .data.subreddit),
    category: "ai-tools",
    points: .data.ups,
    comments: .data.num_comments,
    link: (if .data.url_overridden_by_dest then .data.url_overridden_by_dest else ("https://www.reddit.com" + .data.permalink) end),
    summary: (if .data.selftext and (.data.selftext | length) > 0 then (.data.selftext | .[:200]) else null end)
  }]' > "$TMP_DIR/reddit_ai.json" 2>/dev/null &

# ── 3. Reddit — Python AI / ML libraries ─────────────────────
echo -e "${YELLOW}[3/8]${NC} Reddit — Python AI libraries..."
(for sub in Python learnmachinelearning LocalLLaMA; do
  curl -s -H "User-Agent: skill-notes/1.0" \
    "https://old.reddit.com/r/$sub/hot.json?t=day&limit=10" 2>/dev/null
done) | jq -s '[.[].data.children[]? | {
    id: .data.id,
    title: .data.title,
    url: ("https://www.reddit.com" + .data.permalink),
    source: ("r/" + .data.subreddit),
    category: "python-ai",
    points: .data.ups,
    comments: .data.num_comments,
    link: (if .data.url_overridden_by_dest then .data.url_overridden_by_dest else ("https://www.reddit.com" + .data.permalink) end),
    summary: (if .data.selftext and (.data.selftext | length) > 0 then (.data.selftext | .[:200]) else null end)
  }]' > "$TMP_DIR/reddit_python.json" 2>/dev/null &

# ── 4. Reddit — Automation & integrations (Notion, Slack, n8n)
echo -e "${YELLOW}[4/8]${NC} Reddit — Automation & integrations..."
(for sub in NotionSo Slack selfhosted n8n zapier; do
  curl -s -H "User-Agent: skill-notes/1.0" \
    "https://old.reddit.com/r/$sub/hot.json?t=day&limit=6" 2>/dev/null
done) | jq -s '[.[].data.children[]? | {
    id: .data.id,
    title: .data.title,
    url: ("https://www.reddit.com" + .data.permalink),
    source: ("r/" + .data.subreddit),
    category: "integration",
    points: .data.ups,
    comments: .data.num_comments,
    link: (if .data.url_overridden_by_dest then .data.url_overridden_by_dest else ("https://www.reddit.com" + .data.permalink) end),
    summary: (if .data.selftext and (.data.selftext | length) > 0 then (.data.selftext | .[:200]) else null end)
  }]' > "$TMP_DIR/reddit_integrations.json" 2>/dev/null &

# ── 5. Reddit — Audio / Sound AI ─────────────────────────────
echo -e "${YELLOW}[5/8]${NC} Reddit — Sound & Audio AI..."
(for sub in audioengineering MusicAI deeplearning; do
  curl -s -H "User-Agent: skill-notes/1.0" \
    "https://old.reddit.com/r/$sub/hot.json?t=day&limit=8" 2>/dev/null
done) | jq -s '[.[].data.children[]? | {
    id: .data.id,
    title: .data.title,
    url: ("https://www.reddit.com" + .data.permalink),
    source: ("r/" + .data.subreddit),
    category: "sound-ai",
    points: .data.ups,
    comments: .data.num_comments,
    link: (if .data.url_overridden_by_dest then .data.url_overridden_by_dest else ("https://www.reddit.com" + .data.permalink) end),
    summary: (if .data.selftext and (.data.selftext | length) > 0 then (.data.selftext | .[:200]) else null end)
  }]' > "$TMP_DIR/reddit_audio.json" 2>/dev/null &

# ── 6. Dev.to — AI, Python, automation ────────────────────────
echo -e "${YELLOW}[6/8]${NC} Dev.to — AI & automation articles..."
(
  curl -s "https://dev.to/api/articles?tag=ai&per_page=10&top=1" 2>/dev/null
  curl -s "https://dev.to/api/articles?tag=python&per_page=8&top=1" 2>/dev/null
  curl -s "https://dev.to/api/articles?tag=automation&per_page=8&top=1" 2>/dev/null
) | jq -s 'add | unique_by(.id) | [.[] | {
      id: (.id | tostring),
      title: .title,
      url: .url,
      source: "Dev.to",
      category: (if (.tag_list | tostring | test("ai|llm|claude|openai"; "i")) then "ai-tools"
                 elif (.tag_list | tostring | test("python"; "i")) then "python-ai"
                 elif (.tag_list | tostring | test("automation|notion|slack"; "i")) then "integration"
                 else "ai-tools" end),
      points: .positive_reactions_count,
      comments: .comments_count,
      link: .url,
      tags: (.tag_list // []),
      summary: (if .description and (.description | length) > 0 then (.description | .[:200]) else null end)
    }]' > "$TMP_DIR/devto.json" 2>/dev/null &

# ── 7. GitHub trending — Python AI repos ─────────────────────
echo -e "${YELLOW}[7/8]${NC} GitHub trending Python repos..."
curl -s "https://api.github.com/search/repositories?q=language:python+topic:ai+topic:machine-learning&sort=stars&order=desc&per_page=10&created:>$(date -v-7d +%Y-%m-%d 2>/dev/null || date -d '7 days ago' +%Y-%m-%d 2>/dev/null || echo '2026-03-31')" \
  | jq '[(.items // [])[] | {
      id: (.id | tostring),
      title: (.full_name + " — " + (.description // "no description")[0:100]),
      url: .html_url,
      source: "GitHub Trending",
      category: "python-ai",
      points: .stargazers_count,
      comments: .forks_count,
      link: .html_url,
      summary: (.description // null)
    }]' > "$TMP_DIR/github.json" 2>/dev/null &

# ── 8. HN — sound detection, audio ML ────────────────────────
echo -e "${YELLOW}[8/8]${NC} Hacker News (audio / sound AI)..."
curl -s "https://hn.algolia.com/api/v1/search?query=audio+AI+OR+sound+detection+OR+speech+recognition+OR+music+generation&tags=story&hitsPerPage=10" \
  | jq '[.hits[] | {
      id: ("hn-audio-" + .objectID),
      title: .title,
      url: (.url // ("https://news.ycombinator.com/item?id=" + .objectID)),
      source: "Hacker News",
      category: "sound-ai",
      points: .points,
      comments: .num_comments,
      link: ("https://news.ycombinator.com/item?id=" + .objectID),
      summary: (if .story_text then (.story_text | gsub("<[^>]*>"; "") | .[:200]) else null end)
    }]' > "$TMP_DIR/hn_audio.json" 2>/dev/null &

# ── 9. Reddit & HN — New programming languages ───────────────
echo -e "${YELLOW}[9/9]${NC} New programming languages..."
(
  curl -s -H "User-Agent: skill-notes/1.0" \
    "https://old.reddit.com/r/ProgrammingLanguages/hot.json?t=day&limit=10" 2>/dev/null
  curl -s -H "User-Agent: skill-notes/1.0" \
    "https://old.reddit.com/r/rust/hot.json?t=day&limit=6" 2>/dev/null
  curl -s -H "User-Agent: skill-notes/1.0" \
    "https://old.reddit.com/r/Zig/hot.json?t=day&limit=6" 2>/dev/null
  curl -s -H "User-Agent: skill-notes/1.0" \
    "https://old.reddit.com/r/golang/hot.json?t=day&limit=6" 2>/dev/null
) | jq -s '[.[].data.children[]? | {
    id: .data.id,
    title: .data.title,
    url: ("https://www.reddit.com" + .data.permalink),
    source: ("r/" + .data.subreddit),
    category: "new-langs",
    points: .data.ups,
    comments: .data.num_comments,
    link: (if .data.url_overridden_by_dest then .data.url_overridden_by_dest else ("https://www.reddit.com" + .data.permalink) end),
    summary: (if .data.selftext and (.data.selftext | length) > 0 then (.data.selftext | .[:200]) else null end)
  }]' > "$TMP_DIR/reddit_langs.json" 2>/dev/null &

wait
echo ""
echo -e "${GREEN}All sources fetched!${NC} Merging..."

# ── Merge all into single JSON ────────────────────────────────

# Ensure all files exist (some may have failed)
for f in hn reddit_ai reddit_python reddit_integrations reddit_audio devto github hn_audio reddit_langs; do
  [ -f "$TMP_DIR/$f.json" ] || echo '[]' > "$TMP_DIR/$f.json"
done

jq -s '{
  date: "'"$(date +%Y-%m-%d)"'",
  fetched_at: "'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'",
  items: (add | map(. + {status: "pending"}))
}' "$TMP_DIR"/hn.json "$TMP_DIR"/reddit_ai.json "$TMP_DIR"/reddit_python.json \
   "$TMP_DIR"/reddit_integrations.json "$TMP_DIR"/reddit_audio.json \
   "$TMP_DIR"/devto.json "$TMP_DIR"/github.json "$TMP_DIR"/hn_audio.json \
   "$TMP_DIR"/reddit_langs.json > "$OUT_FILE"

COUNT=$(jq '.items | length' "$OUT_FILE")
echo ""
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Done!${NC} $COUNT items saved to $OUT_FILE"
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "Run 'npm start' to open the curation UI"
