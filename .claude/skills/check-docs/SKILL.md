---
name: check-docs
description: Use before every commit in this repository. Checks relative links and anchors, index rows, private names, placeholders and Liquid clashes in the Markdown.
---

# Check the docs

Run from the repository root. Silence and exit 0 mean it passes.

```bash
python3 - <<'PY'
import re, sys, pathlib
bad = []
files = [p for p in pathlib.Path(".").rglob("*.md") if ".git" not in p.parts and not p.is_symlink()]
fence = re.compile(r"^```.*?^```", re.M | re.S)
def slug(h):
    h = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", h.strip().lower())
    return re.sub(r"[^\w\- ]", "", h).replace(" ", "-")
def anchors(p):
    return {slug(m) for m in re.findall(r"^#{1,6} (.+)$", fence.sub("", p.read_text()), re.M)}
for p in files:
    raw = p.read_text()
    text = re.sub(r"`[^`\n]*`", "", fence.sub("", raw))
    if p.parts[0] == "docs" and re.search(r"\{\{|\{%", raw): bad.append(f"{p}: Liquid braces")
    if re.search(r"\b(TBD|FIXME|lorem)\b", text): bad.append(f"{p}: placeholder")
    for link in re.findall(r"\]\(([^)\s]+)\)", text):
        if re.match(r"[a-z]+:", link): continue
        path, _, frag = link.partition("#")
        target = (p.parent / path) if path else p
        if not target.exists(): bad.append(f"{p}: missing {link}")
        elif frag and target.suffix == ".md" and frag not in anchors(target): bad.append(f"{p}: no anchor {link}")
index = pathlib.Path("docs/README.md").read_text()
for p in pathlib.Path("docs").rglob("*.md"):
    rel = str(p.relative_to("docs"))
    if p.name != "README.md" and not rel.startswith(("plans/", "decisions/")) and rel not in index: bad.append(f"docs/README.md: no row for {rel}")
if len(pathlib.Path("CLAUDE.md").read_text()) > 12000: bad.append("CLAUDE.md: over 12,000 characters")
print("\n".join(bad)); sys.exit(bool(bad))
PY
```

Then read the diff once for what a script cannot see:

- a private app, client, host, ticket or person;
- a speed claim, or a number without date and method;
- an evidence level raised without proof;
- a sentence repeated from another page.
