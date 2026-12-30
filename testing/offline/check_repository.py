"""Validate repository Markdown references, diagram rendering, and JSON schemas."""

import argparse
from collections import Counter
import json
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory
from urllib.parse import unquote, urlsplit
import unicodedata

ROOT = Path(__file__).resolve().parents[2]
FENCE = re.compile(r"^ {0,3}((?:\x60{3,})|(?:~{3,}))(.*)$")
LINK = re.compile(r"\]\(\s*(?:<([^>]+)>|([^)\s]+))(?:\s+['\x22][^)\n]*['\x22])?\s*\)")
REFERENCE = re.compile(r"^\s{0,3}\[[^\]]+\]:\s*(?:<([^>]+)>|(\S+))")
HEADING = re.compile(r"^ {0,3}#{1,6}\s+(.+?)\s*#*\s*$")


def read_markdown(path):
    headings, links, diagrams = Counter(), [], []
    fence = None
    for line in path.read_text(encoding="utf-8-sig").splitlines():
        marker = FENCE.match(line)
        if fence:
            if marker and marker[1][0] == fence[0] and len(marker[1]) >= len(fence) and not marker[2].strip():
                if mermaid is not None:
                    diagrams.append("\n".join(mermaid) + "\n")
                fence = None
            elif mermaid is not None:
                mermaid.append(line)
            continue
        if marker:
            fence = marker[1]
            mermaid = [] if marker[2].strip() == "mermaid" else None
            continue
        if match := HEADING.match(line):
            heading = re.sub(r"\[([^\]]+)\]\([^)]*\)", r"\1", match[1]).casefold()
            slug = "".join(c for c in heading if c in " -_" or unicodedata.category(c)[0] in "LMN")
            headings[slug.replace(" ", "-")] += 1
        line = re.sub(r"(\x60+).*?\1", "", line)
        links.extend(a or b for a, b in LINK.findall(line))
        if match := REFERENCE.match(line):
            links.append(match[1] or match[2])
    if fence:
        raise ValueError(f"Unclosed Markdown fence in {path.relative_to(ROOT)}")
    anchors = {name if index == 0 else f"{name}-{index}"
               for name, count in headings.items() for index in range(count)}
    return anchors, links, diagrams


def verify_docs(render, puppeteer_config):
    listing = subprocess.check_output(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
        cwd=ROOT,
    ).decode().split("\0")
    paths = {ROOT / name for name in listing if name}
    docs = {path: read_markdown(path) for path in sorted(paths)
            if path.suffix.lower() == ".md" and path.is_file()}
    errors, diagrams = [], []
    links = 0
    for file, (_, tokens, blocks) in docs.items():
        diagrams.extend((file, block) for block in blocks)
        for target in tokens:
            url = urlsplit(target)
            if url.scheme or url.netloc:
                continue
            links += 1
            resolved = (file.parent / unquote(url.path)).resolve() if url.path else file
            if not resolved.is_relative_to(ROOT) or not resolved.exists():
                errors.append(f"{file.relative_to(ROOT)}: {target}")
            elif url.fragment and resolved in docs and unquote(url.fragment) not in docs[resolved][0]:
                errors.append(f"{file.relative_to(ROOT)}: {target}")
    if errors:
        raise ValueError("Invalid local references:\n" + "\n".join(errors))

    loader = ROOT / "GEMINI.md"
    if loader.read_text(encoding="utf-8-sig").splitlines() != ["@./AGENTS.md"] or ROOT / "AGENTS.md" not in docs:
        raise ValueError("GEMINI.md must import the canonical AGENTS.md")
    print(f"{len(docs)} Markdown files, {links} local references, {len(diagrams)} Mermaid blocks; Gemini import static check passed.")
    if not render:
        return
    if not diagrams:
        raise ValueError("No Mermaid diagrams found to render")
    cli = ROOT / "testing/offline/node_modules/@mermaid-js/mermaid-cli/src/cli.js"
    with TemporaryDirectory() as directory:
        for index, (file, content) in enumerate(diagrams, start=1):
            source = Path(directory) / f"{index}.mmd"
            svg = source.with_suffix(".svg")
            source.write_text(content, encoding="utf-8")
            command = ["node", str(cli), "-i", str(source), "-o", str(svg), "-q"]
            if puppeteer_config:
                command.extend(("-p", str(puppeteer_config.resolve())))
            subprocess.run(command, cwd=ROOT, check=True)
            if "<svg" not in svg.read_text(encoding="utf-8"):
                raise ValueError(f"Missing rendered SVG for {file.relative_to(ROOT)}")
    print(f"Rendered and validated {len(diagrams)} Mermaid SVGs.")


def verify_schemas():
    from jsonschema import Draft202012Validator

    cases = [
        ("config/lab-desired.v1.json", "config/lab-desired.schema.json"),
        ("testing/acceptance/record.example.json", "testing/acceptance/record.schema.json"),
    ]
    cases.extend((path.relative_to(ROOT), "testing/acceptance/record.schema.json")
                 for path in sorted((ROOT / "evidence/acceptance").glob("*.json")))
    for source, schema_file in cases:
        instance = json.loads((ROOT / source).read_text(encoding="utf-8"))
        schema = json.loads((ROOT / schema_file).read_text(encoding="utf-8"))
        Draft202012Validator.check_schema(schema)
        errors = list(Draft202012Validator(schema, format_checker=Draft202012Validator.FORMAT_CHECKER)
                      .iter_errors(instance))
        if errors:
            raise ValueError(f"{source}: {errors[0].json_path}: {errors[0].message}")
        if "checks" in instance:
            if source != "testing/acceptance/record.example.json" and instance["mode"] != "operator":
                raise ValueError(f"{source}: published acceptance records must be operator runs")
            for check in instance["checks"]:
                for evidence in check["evidence"]:
                    path = (ROOT / evidence).resolve()
                    if not path.is_relative_to(ROOT / "evidence") or not path.is_file():
                        raise ValueError(f"{source}: missing evidence {evidence}")
    print(f"{len(cases)} JSON schema checks passed.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--render", action="store_true")
    parser.add_argument("--puppeteer-config", type=Path)
    parser.add_argument("--schemas", action="store_true")
    options = parser.parse_args()
    try:
        verify_docs(options.render, options.puppeteer_config)
        if options.schemas:
            verify_schemas()
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
