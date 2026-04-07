# skill-notes

Personal tech curation system. Fetch trending tech content, pick what matters to you, store as organized markdown.

## Quick Start

```bash
npm install
npm run fetch     # Collect today's trends (HN, Reddit, Dev.to)
npm start         # Open curation UI at localhost:3456
```

Or do both at once:
```bash
npm run curate
```

## How it works

1. **Fetch** — `npm run fetch` pulls trending content from Hacker News, Reddit (AI, Graphics, Science), and Dev.to into `inbox/` as JSON
2. **Curate** — `npm start` opens a browser UI where you review each item
   - **Keep** — pick a category, save as markdown in `notes/<category>/`
   - **Skip** — remove from inbox
   - **Keyboard:** `K` = keep first item, `S` = skip first item
3. **Store** — kept notes live in `notes/` as markdown, organized by category. Push to GitHub whenever you want.

## Categories

- `ai` — AI / LLM
- `graphics` — Graphics / 3D / Rendering
- `tech` — Tech / General
- `science` — Science / Neuroscience
- `flutter` — Flutter / Mobile
- `cpp` — C++ / Systems
- `metal` — Metal / Vulkan / GPU
- `productivity` — Productivity

## Structure

```
skill-notes/
├── inbox/          # Fetched trends (JSON, auto-managed)
├── notes/          # Your curated notes (markdown, by category)
│   ├── ai/
│   ├── graphics/
│   └── ...
├── scripts/        # fetch-trends.sh
├── public/         # Curation UI
├── server.js       # Express server
└── package.json
```
