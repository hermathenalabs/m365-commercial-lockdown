#!/usr/bin/env python3
"""Repository hygiene checks for the documentation guide.

Runs over git-tracked files and fails (exit 1) on:
  * sensitive file names (.env, *.tfvars, private keys, secrets/ directory)
  * private key material
  * YAML / JSON files that do not parse
  * hardcoded IPv4 addresses outside loopback/unspecified and the
    documentation ranges reserved by RFC 5737
  * broken relative links in Markdown files
  * trailing whitespace, CRLF line endings, and missing final newline in
    Markdown / YAML / JSON / script files

Usage: python3 scripts/repo-hygiene-check.py
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip())
SELF = "scripts/repo-hygiene-check.py"

SENSITIVE_NAME = re.compile(
    r"(^|/)(\.env(\..*)?|.*\.tfvars|.*\.pem|.*\.pfx|.*\.p12|.*\.jks|.*\.keystore"
    r"|id_(rsa|dsa|ecdsa|ed25519)|\.netrc|\.npmrc|\.pypirc)$"
)
SENSITIVE_EXAMPLE = re.compile(r"\.(example|sample|template)$")
SECRETS_DIR = re.compile(r"(^|/)secrets/")
PRIVATE_KEY = re.compile(r"-----BEGIN (RSA |DSA |EC |OPENSSH |PGP |ENCRYPTED )?PRIVATE KEY( BLOCK)?-----")
IPV4 = re.compile(r"(?<![\dA-Za-z.])((?:\d{1,3}\.){3}\d{1,3})(?![\d.])")
ALLOWED_IP_PREFIXES = ("127.", "0.0.0.0", "255.255.255.", "192.0.2.", "198.51.100.", "203.0.113.")
MD_LINK = re.compile(r"(?<!\!)\[[^\]]*\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
TEXT_SUFFIXES = {".md", ".yml", ".yaml", ".json", ".toml", ".sh", ".py"}

errors = []


def err(path, msg, line=None):
    loc = f"{path}:{line}" if line else str(path)
    errors.append(f"{loc}: {msg}")
    print(f"::error file={path}{',line=' + str(line) if line else ''}::{msg}")


def tracked_files():
    out = subprocess.check_output(["git", "ls-files", "-z"], cwd=ROOT).decode()
    return [f for f in out.split("\0") if f and (ROOT / f).is_file()]


def read_text(rel):
    try:
        return (ROOT / rel).read_text(encoding="utf-8")
    except UnicodeDecodeError:
        return None


def main():
    files = tracked_files()

    # 1. Sensitive files
    for f in files:
        if (SENSITIVE_NAME.search(f) and not SENSITIVE_EXAMPLE.search(f)) or SECRETS_DIR.search(f):
            err(f, "sensitive file or secrets/ directory must not be committed")

    for f in files:
        if f == SELF:
            continue
        text = read_text(f)
        if text is None:
            continue
        suffix = Path(f).suffix.lower()

        # 2. Private key material
        for n, line in enumerate(text.splitlines(), 1):
            if PRIVATE_KEY.search(line):
                err(f, "private key material found", n)

        if suffix not in TEXT_SUFFIXES:
            continue

        # 3. YAML / JSON syntax
        if suffix == ".json":
            try:
                json.loads(text)
            except ValueError as e:
                err(f, f"invalid JSON: {e}")
        elif suffix in (".yml", ".yaml"):
            try:
                import yaml  # type: ignore

                list(yaml.safe_load_all(text))
            except ImportError:
                err(f, "PyYAML is required to validate YAML files")
            except Exception as e:  # noqa: BLE001
                err(f, f"invalid YAML: {str(e).splitlines()[0]}")

        # 4. Hardcoded IPv4 addresses (docs ranges and loopback allowed)
        for n, line in enumerate(text.splitlines(), 1):
            for m in IPV4.finditer(line):
                ip = m.group(1)
                octets = ip.split(".")
                if not all(o.isdigit() and int(o) <= 255 for o in octets):
                    continue  # version string such as 10.0.19045.1234
                if ip.startswith(ALLOWED_IP_PREFIXES):
                    continue
                err(f, f"hardcoded IPv4 address {ip}; use an RFC 5737 documentation address (192.0.2.0/24, 198.51.100.0/24, 203.0.113.0/24)", n)

        # 5. Whitespace / line endings
        if "\r" in text:
            err(f, "CRLF or CR line endings; use LF")
        if text and not text.endswith("\n"):
            err(f, "missing newline at end of file")
        if text.endswith("\n\n"):
            err(f, "extra blank line(s) at end of file")
        for n, line in enumerate(text.splitlines(), 1):
            if line != line.rstrip(" \t") and not (suffix == ".md" and line.endswith("  ") and line.strip()):
                err(f, "trailing whitespace", n)

        # 6. Markdown relative links
        if suffix == ".md":
            in_fence = False
            for n, line in enumerate(text.splitlines(), 1):
                if line.lstrip().startswith(("```", "~~~")):
                    in_fence = not in_fence
                    continue
                if in_fence:
                    continue
                for m in MD_LINK.finditer(line):
                    target = m.group(1)
                    if re.match(r"^([a-z][a-z0-9+.-]*:|#|//)", target, re.I):
                        continue
                    path_part = target.split("#", 1)[0].split("?", 1)[0]
                    if not path_part:
                        continue
                    dest = (ROOT / f).parent / path_part
                    if not dest.exists():
                        err(f, f"broken relative link: {target}", n)

    if errors:
        print(f"\nHygiene check FAILED with {len(errors)} finding(s).")
        return 1
    print(f"Hygiene check passed ({len(files)} tracked files).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
