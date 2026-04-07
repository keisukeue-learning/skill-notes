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

  const md = `# ${item.title}

- **Source:** ${item.source}
- **Category:** ${category}
- **Points:** ${item.points || "N/A"} | **Comments:** ${item.comments || "N/A"}
- **Link:** ${item.link || item.url}
- **Saved:** ${new Date().toISOString()}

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
