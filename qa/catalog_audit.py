#!/usr/bin/env python3
"""Read-only data quality audit. Never streams or plays YouTube videos."""
import argparse
import concurrent.futures
import json
import pathlib
import re
import sys
import urllib.parse
import urllib.request
from urllib.error import HTTPError, URLError

BASE = "https://frankwernet.github.io/predigtfinder"
VIDEO_ID = re.compile(r"[A-Za-z0-9_-]{11}$")


def download(url):
    request = urllib.request.Request(url, headers={"User-Agent": "PredigtFinder-QA/1.0"})
    with urllib.request.urlopen(request, timeout=25) as response:
        return response.read().decode("utf-8-sig")


def video_id(link):
    if not isinstance(link, str):
        return None
    try:
        p = urllib.parse.urlparse(link)
        if p.scheme != "https":
            return None
        if p.hostname in ("youtube.com", "www.youtube.com") and p.path == "/watch":
            value = urllib.parse.parse_qs(p.query).get("v", [""])[0]
        elif p.hostname == "youtu.be":
            value = p.path.strip("/")
        else:
            return None
        return value if VIDEO_ID.fullmatch(value) else None
    except ValueError:
        return None


def audit_entry(entry, links):
    issues = []
    if not isinstance(entry, dict):
        return {"file": repr(entry), "issues": ["invalid catalog entry"]}
    name, video = entry.get("datei"), entry.get("video")
    if not isinstance(name, str) or not name.lower().endswith(".txt") or "/" in name or "\\" in name:
        return {"file": repr(name), "issues": ["invalid filename"]}
    if not isinstance(video, str) or not video.lower().endswith(".mp4"):
        issues.append("invalid video filename")
    try:
        text = download(BASE + "/texte/" + urllib.parse.quote(name, safe=""))
        if not text.strip():
            issues.append("empty sermon text")
        elif text.splitlines()[0].strip() != video:
            issues.append("first line does not match video filename")
    except (HTTPError, URLError, TimeoutError, UnicodeError, OSError) as exc:
        issues.append("text not retrievable: " + str(exc))
    url = links.get(video) if isinstance(video, str) else None
    if not video_id(url):
        issues.append("missing or malformed YouTube link")
    return {"file": name, "video": video, "youtube_id": video_id(url), "issues": issues}


def self_test():
    assert video_id("https://www.youtube.com/watch?v=abcdefghijk") == "abcdefghijk"
    assert video_id("https://youtu.be/abcdefghijk") == "abcdefghijk"
    assert video_id("https://youtube.com.example.org/watch?v=abcdefghijk") is None
    assert video_id("http://youtu.be/abcdefghijk") is None
    assert video_id("https://youtu.be/abc") is None
    assert video_id(None) is None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", default="qa-results/catalog.json")
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    self_test()
    if args.self_test:
        print("URL validation self-tests passed")
        return 0
    report = {"scope": "Live GitHub catalog and actual text downloads; YouTube URL syntax only, not playback.", "entries": [], "errors": []}
    try:
        catalog = json.loads(download(BASE + "/predigten.json"))
        links = json.loads(download(BASE + "/videolinks.json"))
        entries = catalog["predigten"]
        if not isinstance(entries, list) or not entries or not isinstance(links, dict):
            raise ValueError("Invalid or empty catalog/link map")
        seen = set()
        for entry in entries:
            if isinstance(entry, dict) and isinstance(entry.get("datei"), str):
                name = entry["datei"]
                if name in seen:
                    report["errors"].append("Duplicate filename: " + name)
                seen.add(name)
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            report["entries"] = list(pool.map(lambda entry: audit_entry(entry, links), entries))
    except (HTTPError, URLError, TimeoutError, OSError, UnicodeError, ValueError, KeyError, TypeError) as exc:
        report["errors"].append(str(exc))
    report["total"] = len(report["entries"])
    report["passed"] = sum(not entry["issues"] for entry in report["entries"])
    report["failed"] = report["total"] - report["passed"]
    path = pathlib.Path(args.output)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    print("Sermons:", report["total"], "passed:", report["passed"], "issues:", report["failed"])
    print("Global errors:", report["errors"])
    for entry in report["entries"]:
        if entry["issues"]:
            print(entry["file"], ":", "; ".join(entry["issues"]))
    return int(bool(report["errors"] or report["failed"] or not report["total"]))


if __name__ == "__main__":
    sys.exit(main())
