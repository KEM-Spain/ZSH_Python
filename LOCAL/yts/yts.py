#!/opt/youtube-search-python/.venv/bin/python
import sys
import os

# Add the root directory of the isolated package to Python's search path
OPT_DIR = "/opt/youtube-search-python"
if OPT_DIR not in sys.path:
    sys.path.insert(0, OPT_DIR)

import argparse
import re
from youtubesearchpython import VideosSearch

SPANISH_PATTERN = re.compile(
    r"""
    (?:
        \bespañol\b |
        \bespanol\b |
        \bspanish\b |
        \bcastellano\b |
        \blatino\b |
        \bdoblaje\b |
        \ben\s+español\b |
        \bsub\s+español\b |
        \baudio\s+español\b |
        \bdub\s+español\b |
        \bidioma\s+español\b |
        (?<![a-z0-9])spa(?![a-z0-9]) |
        (?<![a-z0-9])esp(?![a-z0-9])
    )
    """,
    re.IGNORECASE | re.VERBOSE,
)

VIDEO_ID_RE = re.compile(r"(?:v=|youtu\.be/|/shorts/|/embed/)([A-Za-z0-9_-]{6,})")


def _search_videos(searchterm, limit=50):
    try:
        return VideosSearch(searchterm, limit=limit, language="en", region="US")
    except TypeError:
        return VideosSearch(searchterm, limit=limit)


def _extract_video_id(video_dict, link):
    vid = video_dict.get("id")
    if vid:
        return str(vid).strip()
    if link:
        match = VIDEO_ID_RE.search(link)
        if match:
            return match.group(1)
    return ""


def _is_spanish_result(video_dict, title):
    parts = [title or ""]
    for key in ("title", "descriptionSnippet", "accessibility"):
        val = video_dict.get(key)
        if isinstance(val, str):
            parts.append(val)
        elif isinstance(val, list):
            for item in val:
                if isinstance(item, dict) and "text" in item:
                    parts.append(str(item["text"]))
                elif isinstance(item, str):
                    parts.append(item)
        elif isinstance(val, dict):
            parts.append(str(val))
    combined = " ".join(parts)
    return bool(SPANISH_PATTERN.search(combined))


def main():
    parser = argparse.ArgumentParser(description="Search YouTube")
    parser.add_argument("searchterm", help="youtube search term")
    parser.add_argument("-s", "--strict", action="store_true", help="author must match searchterm")
    parser.add_argument("-a", "--age", default="all", help="all recent min hour day week mon year")
    parser.add_argument("--include-spanish", action="store_true", help="do not filter out Spanish-labeled results")

    args = parser.parse_args()

    searchterm = args.searchterm
    age = args.age
    strict = args.strict
    exclude_spanish = not args.include_spanish

    # Perform search and slice the first 50 results
    search = _search_videos(searchterm, limit=50)
    raw_results = search.result().get("result", [])

    # Deduplicate and filter Spanish-labeled entries up front
    results = []
    seen_ids = set()
    seen_keys = set()

    for v in raw_results:
        v_title = v.get("title", "")
        v_url = v.get("link", "")
        channel_info = v.get("channel", {})
        if isinstance(channel_info, dict):
            v_author_name = channel_info.get("name", "")
        else:
            v_author_name = str(channel_info)

        if exclude_spanish and _is_spanish_result(v, v_title):
            continue

        vid = _extract_video_id(v, v_url)
        norm_key = (
            re.sub(r"\s+", " ", v_title.strip().lower()),
            re.sub(r"\s+", " ", v_author_name.strip().lower()),
        )

        if vid:
            if vid in seen_ids:
                continue
            seen_ids.add(vid)
        elif norm_key in seen_keys:
            continue

        seen_keys.add(norm_key)
        results.append(v)

    # Regex for "recent" matching both short (5m, 2h) and long (5 minutes ago, 2 hours ago) formats
    recent_pattern = re.compile(
        r"(?:Streamed\s+)?(?:[0-9]+\s*(?:m|h|minute|hour|day)s?\s*ago|[0-9]+[hdm]\b)",
        re.IGNORECASE,
    )

    # Pre-check if any video matches the age filter across the results
    age_matched = False
    if age == "all":
        age_matched = True
    elif age == "recent":
        for v in results:
            v_ago = v.get("publishedTime") or v.get("ago", "")
            if recent_pattern.search(v_ago):
                age_matched = True
                break
    else:
        for v in results:
            v_ago = v.get("publishedTime") or v.get("ago", "")
            if age in v_ago:
                age_matched = True
                break

    # Print info messages once at the top of the listing
    if strict:
        print("strict filter active")

    if age == "all":
        print("match on age:all")
    elif age == "recent":
        if age_matched:
            print("matched on age:recent")
        else:
            print("no match on age:recent")
    else:
        if age_matched:
            print(f"matched on age:{age}")
        else:
            print(f"no match on age:{age}")

    for v in results:
        has_match = False

        # Extract fields safely from the dictionary returned by youtube-search-python
        v_ago = v.get("publishedTime") or v.get("ago", "")
        v_title = v.get("title", "")

        channel_info = v.get("channel", {})
        if isinstance(channel_info, dict):
            v_author_name = channel_info.get("name", "")
        else:
            v_author_name = str(channel_info)

        v_url = v.get("link", "")
        v_timestamp = v.get("duration", "")

        # Age filtering logic
        if age == "all":
            has_match = True
        elif age == "recent":
            if recent_pattern.search(v_ago):
                has_match = True
        else:
            if age in v_ago:
                has_match = True

        # Clean up pipe delimiters in title and author name
        v_title = v_title.replace("|", ":")
        v_author_name = v_author_name.replace("|", "")

        if has_match:
            if strict:
                t_arg = searchterm.lower().replace(" ", "")
                v_arg = v_author_name.lower().replace(" ", "")
                if t_arg not in v_arg:
                    continue

            print(f"{v_ago}|{v_author_name}|{v_title}|{v_url}|{v_timestamp}")


if __name__ == "__main__":
    main()