const express = require("express");
const fs = require("fs");
const path = require("path");

const app = express();
const PORT = 3456;

const INBOX_DIR = path.join(__dirname, "inbox");
const NOTES_DIR = path.join(__dirname, "notes");

app.use(express.json());
app.use(express.static(path.join(__dirname, "public")));

// GET /api/inbox — return latest inbox items
app.get("/api/inbox", (req, res) => {
  const files = fs
    .readdirSync(INBOX_DIR)
    .filter((f) => f.endsWith(".json"))
    .sort()
    .reverse();

  if (files.length === 0) {
    return res.json({ date: null, items: [] });
  }

  const latest = JSON.parse(
    fs.readFileSync(path.join(INBOX_DIR, files[0]), "utf-8")
  );
  latest.filename = files[0];
  res.json(latest);
});

// GET /api/notes — return saved notes
app.get("/api/notes", (req, res) => {
  const categories = fs
    .readdirSync(NOTES_DIR)
    .filter((d) => fs.statSync(path.join(NOTES_DIR, d)).isDirectory());

  const notes = [];
  for (const cat of categories) {
    const catDir = path.join(NOTES_DIR, cat);
    const files = fs.readdirSync(catDir).filter((f) => f.endsWith(".md"));
    for (const file of files) {
      const content = fs.readFileSync(path.join(catDir, file), "utf-8");
      notes.push({ category: cat, filename: file, content });
    }
  }
  res.json(notes);
});

// GET /api/summarize?url=... — fetch og:description from article URL
app.get("/api/summarize", async (req, res) => {
  const { url } = req.query;
  if (!url) return res.status(400).json({ error: "url required" });

  try {
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), 5000);

    const resp = await fetch(url, {
      signal: controller.signal,
      headers: {
        "User-Agent":
          "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) skill-notes/1.0",
        Accept: "text/html",
      },
    });
    clearTimeout(timeout);

    // Only read first 50KB to find meta tags quickly
    const reader = resp.body.getReader();
    const decoder = new TextDecoder();
    let html = "";
    while (html.length < 50000) {
      const { done, value } = await reader.read();
      if (done) break;
      html += decoder.decode(value, { stream: true });
    }
    reader.cancel();

    // Try og:description first, then meta description
    let summary = null;

    const ogMatch = html.match(
      /<meta[^>]+property=["']og:description["'][^>]+content=["']([^"']+)["']/i
    ) || html.match(
      /<meta[^>]+content=["']([^"']+)["'][^>]+property=["']og:description["']/i
    );
    if (ogMatch) summary = ogMatch[1];

    if (!summary) {
      const metaMatch = html.match(
        /<meta[^>]+name=["']description["'][^>]+content=["']([^"']+)["']/i
      ) || html.match(
        /<meta[^>]+content=["']([^"']+)["'][^>]+name=["']description["']/i
      );
      if (metaMatch) summary = metaMatch[1];
    }

    // Decode HTML entities
    if (summary) {
      summary = summary
        .replace(/&amp;/g, "&")
        .replace(/&lt;/g, "<")
        .replace(/&gt;/g, ">")
        .replace(/&quot;/g, '"')
        .replace(/&#39;/g, "'")
        .replace(/&#x27;/g, "'")
        .replace(/&#x2F;/g, "/");
      if (summary.length > 250) summary = summary.slice(0, 250) + "...";
    }

    res.json({ summary: summary || null });
  } catch {
    res.json({ summary: null });
  }
});

// POST /api/keep — save an item as a note
app.post("/api/keep", (req, res) => {
  const { item, category } = req.body;
  if (!item || !category) {
    return res.status(400).json({ error: "item and category required" });
  }

  const catDir = path.join(NOTES_DIR, category);
  fs.mkdirSync(catDir, { recursive: true });

  const slug = item.title
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "")
    .slice(0, 60);
  const date = new Date().toISOString().slice(0, 10);
  const filename = `${date}-${slug}.md`;

  const summaryBlock = item.summary
    ? `\n## Summary\n\n${item.summary}\n`
    : "";

  const md = `# ${item.title}

- **Source:** ${item.source}
- **Category:** ${category}
- **Points:** ${item.points || "N/A"} | **Comments:** ${item.comments || "N/A"}
- **Link:** ${item.link || item.url}
- **Saved:** ${new Date().toISOString()}
${summaryBlock}
---

> Curated from skill-notes trend feed
`;

  fs.writeFileSync(path.join(catDir, filename), md);
  res.json({ saved: filename, category });
});

// POST /api/skip — mark item as skipped (update inbox file)
app.post("/api/skip", (req, res) => {
  const { itemId, filename } = req.body;
  if (!itemId || !filename) {
    return res.status(400).json({ error: "itemId and filename required" });
  }

  const filepath = path.join(INBOX_DIR, filename);
  if (!fs.existsSync(filepath)) {
    return res.status(404).json({ error: "inbox file not found" });
  }

  const data = JSON.parse(fs.readFileSync(filepath, "utf-8"));
  data.items = data.items.map((it) =>
    it.id === itemId ? { ...it, status: "skipped" } : it
  );
  fs.writeFileSync(filepath, JSON.stringify(data, null, 2));
  res.json({ skipped: itemId });
});

// POST /api/done — mark all remaining as skipped, clean up
app.post("/api/done", (req, res) => {
  const { filename } = req.body;
  const filepath = path.join(INBOX_DIR, filename);
  if (fs.existsSync(filepath)) {
    const data = JSON.parse(fs.readFileSync(filepath, "utf-8"));
    data.items = data.items.map((it) =>
      it.status === "pending" ? { ...it, status: "skipped" } : it
    );
    fs.writeFileSync(filepath, JSON.stringify(data, null, 2));
  }
  res.json({ done: true });
});

app.listen(PORT, () => {
  console.log(`\n  skill-notes curation UI → http://localhost:${PORT}\n`);

  // Auto-open browser
  const { exec } = require("child_process");
  exec(`open http://localhost:${PORT}`);
});
