#!/usr/bin/env python3
"""M0 active-source safety gate: reject unresolved Git merge markers and stale copies.

Run from any directory:
    python3 GhostGirl2/tests/validate_active_source_hygiene.py
    python3 GhostGirl2/tests/validate_active_source_hygiene.py --self-test

Only active Godot source/resources are scanned; historical documentation may
quote merge markers as explanatory text. Read-only and independent of saves.
"""
from __future__ import annotations

import argparse
from pathlib import Path
import re
import sys

PROJECT = Path(__file__).resolve().parents[1]
EXTENSIONS = {".gd", ".tscn", ".tres", ".gdshader", ".shader", ".godot"}
# A marker must begin a line. A literal operator (<<, >=) is harmless.
START = "<" * 7
DIVIDER = "=" * 7
END = ">" * 7
CONFLICT_MARKER = re.compile(
    r"^(?:" + re.escape(START) + r"(?:\s|$)|" +
    re.escape(DIVIDER) + r"\s*$|" +
    re.escape(END) + r"(?:\s|$))"
)


def find_conflicts(text: str) -> list[tuple[int, str]]:
    return [(line_number, line.strip()) for line_number, line in
            enumerate(text.splitlines(), start=1) if CONFLICT_MARKER.match(line)]


# Preserve newlines while masking strings and comments, so literal text
# inside a multiline string is not mistaken for executable indentation.
LEXEME = re.compile(
    r'"""[\s\S]*?"""|\'\'\'[\s\S]*?\'\'\'|"(?:\\.|[^"\\\n])*"|'
    r"'(?:\\.|[^'\\\n])*'|#[^\n]*"
)


def find_indentation(text: str) -> list[tuple[int, str]]:
    def mask(match: re.Match[str]) -> str:
        value = match.group()
        if value.startswith("#"):
            return " " * len(value)
        # Keep a token at the opening quote but remove its contents.
        return "x" + "".join("\n" if c == "\n" else " " for c in value[1:])

    masked = LEXEME.sub(mask, text)
    failures: list[tuple[int, str]] = []
    style = None
    depth = 0
    continued = False
    for number, line in enumerate(masked.splitlines(), start=1):
        content = line.lstrip(" \t")
        indent = line[:len(line) - len(content)]
        if content.strip() and depth == 0 and not continued and indent:
            if " " in indent and "\t" in indent:
                failures.append((number, "mixed tabs and spaces in indentation"))
            else:
                current = "tabs" if indent.startswith("\t") else "spaces"
                if style is None:
                    style = current
                elif current != style:
                    failures.append((number, f"uses {current}, expected {style}"))
        if content.strip():
            depth = max(0, depth + sum(content.count(c) for c in "([{") -
                        sum(content.count(c) for c in ")]}"))
            continued = content.rstrip().endswith("\\")
    return failures


def audit(project: Path) -> list[str]:
    failures: list[str] = []
    # These are source-art row guides, not translation spreadsheets.
    # Godot defaults to CSV translation import unless the keep remap is tracked.
    for directory in ("combat_v14", "combat_v143"):
        source = project / "art_sources" / directory / "FRAME_ROW_INDEX.csv"
        settings = source.with_suffix(".csv.import")
        if not source.is_file():
            failures.append(f"Missing animation reference: {source}")
        if not settings.is_file():
            failures.append(f"Missing reference CSV import settings: {settings}")
        elif settings.read_text(encoding="utf-8").strip() != '[remap]\n\nimporter="keep"':
            failures.append(f"Reference CSV must use Keep File: {settings}")
    duplicate = project / "scripts - Copy"
    if duplicate.exists():
        failures.append(f"Unsafe duplicate script directory exists: {duplicate}")
    for path in sorted(project.rglob("*")):
        if not path.is_file() or path.suffix not in EXTENSIONS:
            continue
        if any(part in {".godot", ".git"} for part in path.relative_to(project).parts):
            continue
        try:
            text = path.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            failures.append(f"Unable to read UTF-8 source: {path}")
            continue
        for line, marker in find_conflicts(text):
            failures.append(f"{path.relative_to(project)}:{line}: unresolved marker: {marker}")
        if path.suffix == ".gd":
            for line, reason in find_indentation(text):
                failures.append(f"{path.relative_to(project)}:{line}: {reason}")
    return failures


def self_test() -> None:
    assert len(find_conflicts(START + " HEAD\n" + DIVIDER + "\n" + END + " branch\n")) == 3
    assert find_conflicts("a << 7\nversion >= 7\n# seven equals ======= in prose\n") == []
    assert find_conflicts("    " + START + " HEAD") == []
    assert find_indentation("func a():\n\tpass\nfunc b():\n    pass\n") == [(4, "uses spaces, expected tabs")]
    assert find_indentation("func a():\n    pass\nfunc b():\n\tpass\n") == [(4, "uses tabs, expected spaces")]
    assert find_indentation("func a():\n\t pass\n") == [(2, "mixed tabs and spaces in indentation")]
    assert find_indentation("func a():\n    pass\nfunc b():\n    pass\n") == []
    assert find_indentation('func a():\n\tvar a = [\n        1, 2,\n\t]\n\tvar b = """a\n    literal\n"""\n\tpass\n') == []
    print("M0 active-source hygiene self-test: PASS")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        self_test()
    failures = audit(PROJECT)
    if failures:
        for failure in failures:
            print("ERROR:", failure, file=sys.stderr)
        return 1
    print("M0 active-source hygiene: PASS (no conflict markers, duplicate scripts or mixed block indentation)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
