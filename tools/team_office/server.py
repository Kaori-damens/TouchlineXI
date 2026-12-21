"""Văn phòng đội 3 agent — server nhỏ đọc .team/ + git rồi phục vụ giao diện.

Chạy:  python -X utf8 tools/team_office/server.py  [--port 8780] [--no-open]
Chỉ dùng thư viện chuẩn, chỉ ĐỌC dữ liệu (không sửa board / phiếu / git).
"""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
import time
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]          # TouchlineXI/
TEAM = ROOT / ".team"

AGENTS = {
    "claude": {"name": "Claude", "role": "Lead", "desc": "Kiến trúc · chia việc · review · merge", "proc": ["claude.exe"]},
    "codex": {"name": "Codex", "role": "Implementer", "desc": "Code theo đặc tả · review chéo", "proc": ["codex.exe"]},
    "agy": {"name": "Antigravity", "role": "QA / Playtest", "desc": "Đo đạc · chụp màn · báo cáo", "proc": ["agy.exe"]},
}


def agent_key(text: str) -> str | None:
    t = (text or "").lower()
    if "antigravity" in t or "agy" in t or "gemini" in t:
        return "agy"
    if "codex" in t or "gpt" in t:
        return "codex"
    if "claude" in t or "lead" in t:
        return "claude"
    return None


def strip_md(s: str) -> str:
    return re.sub(r"[`*]", "", s).strip()


def rel(p: Path) -> str:
    for base in (ROOT, TEAM.parent):
        try:
            return str(p.resolve().relative_to(base)).replace("\\", "/")
        except ValueError:
            pass
    return str(p)


# ---------- board.md ----------
def parse_tables(text: str) -> dict[str, list[dict]]:
    """Trả {tên mục: [dòng]} cho mọi bảng markdown, mục = heading gần nhất."""
    out: dict[str, list[dict]] = {}
    section = "main"
    header: list[str] | None = None
    for line in text.splitlines():
        s = line.strip()
        if s.startswith("#"):
            section = s.lstrip("#").strip()
            header = None
            continue
        if not s.startswith("|"):
            header = None
            continue
        cells = [c.strip() for c in s.strip("|").split("|")]
        if all(re.fullmatch(r":?-{2,}:?", c) for c in cells if c):
            continue
        if header is None:
            header = [strip_md(c) for c in cells]
            continue
        row = {header[i]: cells[i] if i < len(cells) else "" for i in range(len(header))}
        out.setdefault(section, []).append(row)
    return out


def read_board() -> tuple[list[dict], list[dict]]:
    p = TEAM / "board.md"
    if not p.exists():
        return [], []
    tables = parse_tables(p.read_text(encoding="utf-8"))
    active, done = [], []
    for sec, rows in tables.items():
        target = done if "xong" in sec.lower() else active
        for r in rows:
            if not strip_md(r.get("ID", "")):
                continue
            target.append({
                "id": strip_md(r.get("ID", "")),
                "title": r.get("Việc", ""),
                "owner": agent_key(r.get("Giao cho", "") or r.get("Ai làm", "")),
                "owner_raw": strip_md(r.get("Giao cho", "") or r.get("Ai làm", "")),
                "status": strip_md(r.get("Trạng thái", "done" if target is done else "")).lower() or ("done" if target is done else "todo"),
                "files": r.get("File được sửa", ""),
                "branch": strip_md(r.get("Branch", "")),
                "reviewer": agent_key(r.get("Reviewer", "")),
                "note": r.get("Ghi chú", "") or r.get("Merge ngày", ""),
            })
    return active, done


# ---------- phiếu handoff / review / report ----------
FIELD = re.compile(r"^- \*\*(.+?)\*\*\s*:?\s*(.*)$")


def read_handoff(tid: str) -> dict | None:
    p = TEAM / "handoff" / f"{tid}.md"
    if not p.exists():
        return None
    text = p.read_text(encoding="utf-8")
    spec, result = text, ""
    if "## Kết quả" in text:
        spec, result = text.split("## Kết quả", 1)
    fields = {}
    for line in result.splitlines():
        m = FIELD.match(line.strip())
        if m:
            fields[strip_md(m.group(1)).rstrip(":")] = m.group(2).strip()
    filled = sum(1 for v in fields.values() if v)
    boxes = re.findall(r"- \[( |x|X)\]", spec)
    return {
        "path": rel(p),
        "mtime": p.stat().st_mtime,
        "spec": spec.strip(),
        "result": result.strip(),
        "result_filled": filled,
        "checks_done": sum(1 for b in boxes if b.lower() == "x"),
        "checks_total": len(boxes),
    }


def read_reviews() -> dict[str, dict]:
    out = {}
    d = TEAM / "reviews"
    if not d.exists():
        return out
    for p in d.glob("T*.md"):
        text = p.read_text(encoding="utf-8")
        head = text.splitlines()[0] if text else ""
        m = re.search(r"—\s*(.+?)\s*→\s*(.+)$", head)
        verdict = ""
        if "## Kết luận" in text:
            tail = text.split("## Kết luận", 1)[1].strip().splitlines()
            verdict = strip_md(tail[0]) if tail else ""
        must = text.split("## Phải sửa", 1)[1].split("##", 1)[0] if "## Phải sửa" in text else ""
        out[p.stem] = {
            "path": rel(p),
            "mtime": p.stat().st_mtime,
            "by": agent_key(m.group(1)) if m else None,
            "to": agent_key(m.group(2)) if m else None,
            "verdict": verdict,
            "open_must": len(re.findall(r"- \[ \]", must)),
            "text": text.strip(),
        }
    return out


def read_reports() -> list[dict]:
    d = TEAM / "reports"
    if not d.exists():
        return []
    return [{"name": p.name, "path": rel(p), "mtime": p.stat().st_mtime}
            for p in sorted(d.glob("T*.md"))]


# ---------- git + tiến trình ----------
def git(*args: str) -> str:
    try:
        r = subprocess.run(["git", "-C", str(ROOT), *args], capture_output=True, text=True,
                           encoding="utf-8", errors="replace", timeout=8)
        return r.stdout if r.returncode == 0 else ""
    except Exception:
        return ""


def read_git() -> dict:
    head = git("rev-parse", "--abbrev-ref", "HEAD").strip()
    branches = []
    for line in git("for-each-ref", "--format=%(refname:short)\t%(committerdate:unix)\t%(subject)", "refs/heads").splitlines():
        name, ts, subj = (line.split("\t") + ["", "", ""])[:3]
        branches.append({"name": name, "ts": int(ts or 0), "subject": subj, "agent": agent_key(name.split("/")[1]) if name.startswith("agent/") and "/" in name[6:] else None})
    worktrees = []
    cur: dict = {}
    for line in git("worktree", "list", "--porcelain").splitlines() + [""]:
        if not line:
            if cur:
                worktrees.append(cur)
            cur = {}
        elif line.startswith("worktree "):
            cur["path"] = line[9:]
        elif line.startswith("branch "):
            cur["branch"] = line[7:].replace("refs/heads/", "")
    commits = []
    for line in git("log", "--all", "--source", "-n", "25", "--format=%h\t%ct\t%S\t%s").splitlines():
        parts = line.split("\t")
        if len(parts) >= 4:
            src = parts[2].replace("refs/heads/", "")
            commits.append({"hash": parts[0], "ts": int(parts[1]), "branch": src, "subject": parts[3],
                            "agent": agent_key(src.split("/")[1]) if src.startswith("agent/") and src.count("/") >= 2 else None})
    dirty = len([l for l in git("status", "--porcelain").splitlines() if l.strip()])
    return {"head": head, "branches": branches, "worktrees": worktrees, "commits": commits, "dirty": dirty}


_proc_cache = {"t": 0.0, "names": set()}


def running_procs() -> set[str]:
    if time.time() - _proc_cache["t"] < 10:
        return _proc_cache["names"]
    names: set[str] = set()
    try:
        out = subprocess.run(["tasklist", "/fo", "csv", "/nh"], capture_output=True, text=True,
                             encoding="utf-8", errors="replace", timeout=8).stdout
        for line in out.splitlines():
            if line.startswith('"'):
                names.add(line.split('","')[0].strip('"').lower())
    except Exception:
        pass
    _proc_cache.update(t=time.time(), names=names)
    return names


# ---------- gộp trạng thái ----------
def build_state() -> dict:
    active, done = read_board()
    reviews = read_reviews()
    procs = running_procs()
    tasks = []
    for t in active + done:
        h = read_handoff(t["id"])
        t["handoff"] = h
        t["review"] = reviews.get(t["id"])
        tasks.append(t)

    agents = {}
    for k, a in AGENTS.items():
        mine = [t for t in tasks if t["owner"] == k and t["status"] != "done"]
        to_review = [t for t in tasks if t["reviewer"] == k and t["status"] == "review"]
        current = next((t for t in mine if t["status"] == "doing"), None) or next(
            (t for t in mine if t["status"] in ("changes", "blocked")), None)
        if to_review and not current:
            mood = "review"
        elif current:
            mood = current["status"]
        elif any(t["status"] == "review" for t in mine):
            mood = "waiting"
        elif any(t["status"] == "todo" for t in mine):
            mood = "inbox"
        else:
            mood = "idle"
        agents[k] = {**{x: a[x] for x in ("name", "role", "desc")}, "key": k,
                     "online": any(p in procs for p in a["proc"]),
                     "mood": mood, "current": current["id"] if current else None,
                     "queue": [t["id"] for t in mine if t["status"] == "todo"],
                     "reviewing": [t["id"] for t in to_review],
                     "done": sum(1 for t in tasks if t["owner"] == k and t["status"] == "done")}

    # luồng chuyển việc trên sân văn phòng
    flows = []
    for t in tasks:
        o, r = t["owner"], t["reviewer"] or "claude"
        if t["status"] == "review" and o and o != r:
            flows.append({"from": o, "to": r, "task": t["id"], "kind": "handoff"})
        elif t["status"] == "changes" and o and o != r:
            flows.append({"from": r, "to": o, "task": t["id"], "kind": "changes"})
        elif t["status"] == "blocked" and o and o != "claude":
            flows.append({"from": o, "to": "claude", "task": t["id"], "kind": "blocked"})
        elif t["status"] == "todo" and o and o != "claude":
            flows.append({"from": "claude", "to": o, "task": t["id"], "kind": "assign"})

    g = read_git()
    feed = []
    for t in tasks:
        h = t["handoff"]
        if h:
            who = t["owner"] if h["result_filled"] else "claude"
            what = "bàn giao kết quả" if h["result_filled"] else "viết đặc tả"
            feed.append({"ts": h["mtime"], "agent": who, "text": f"{what} {t['id']} — {strip_md(t['title'])[:70]}"})
        rv = t["review"]
        if rv:
            feed.append({"ts": rv["mtime"], "agent": rv["by"], "text": f"review {t['id']}: {rv['verdict'] or 'đang viết'}"})
    for rp in read_reports():
        feed.append({"ts": rp["mtime"], "agent": "agy", "text": f"báo cáo {rp['name']}"})
    for c in g["commits"]:
        feed.append({"ts": c["ts"], "agent": c["agent"], "text": f"commit {c['hash']} [{c['branch']}] {c['subject'][:70]}"})
    bp = TEAM / "board.md"
    if bp.exists():
        feed.append({"ts": bp.stat().st_mtime, "agent": "claude", "text": "cập nhật bảng task"})
    feed.sort(key=lambda e: e["ts"], reverse=True)

    return {"now": time.time(), "project": ROOT.name, "agents": agents, "tasks": tasks,
            "flows": flows, "feed": feed[:30], "git": g, "reports": read_reports(),
            "orca_running": "orca.exe" in procs}


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *a):  # yên lặng
        pass

    def _send(self, code: int, body: bytes, ctype: str):
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        path = self.path.split("?", 1)[0]
        if path == "/api/state":
            try:
                body = json.dumps(build_state(), ensure_ascii=False).encode("utf-8")
                self._send(200, body, "application/json; charset=utf-8")
            except Exception as e:  # không làm sập server vì 1 file hỏng
                self._send(500, json.dumps({"error": str(e)}).encode(), "application/json")
            return
        if path in ("/", "/index.html"):
            self._send(200, (HERE / "index.html").read_bytes(), "text/html; charset=utf-8")
            return
        self._send(404, b"not found", "text/plain")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=8780)
    ap.add_argument("--no-open", action="store_true")
    ap.add_argument("--dump", action="store_true", help="In JSON trạng thái rồi thoát (kiểm tra)")
    ap.add_argument("--team", help="Đọc thư mục .team khác (dữ liệu mẫu để thử giao diện)")
    a = ap.parse_args()
    if a.team:
        global TEAM
        TEAM = Path(a.team).resolve()
    if a.dump:
        print(json.dumps(build_state(), ensure_ascii=False, indent=1)[:6000])
        return
    srv = ThreadingHTTPServer(("127.0.0.1", a.port), Handler)
    url = f"http://127.0.0.1:{a.port}/"
    print(f"Văn phòng đội agent: {url}  (Ctrl+C để tắt)")
    if not a.no_open:
        webbrowser.open(url)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    sys.exit(main())
