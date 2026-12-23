#!/usr/bin/env python3
"""Converts an Xcode .xcresult bundle into SonarQube Generic Test Coverage XML.

Only app sources under ios/CalmTeams/ in this repository are kept. The bundle must sit in
the repository root. Run from the repository root:
    python3 scripts/xccov-to-sonar.py TestResults.xcresult sonar-coverage.xml
"""
import os
import subprocess
import sys
import xml.etree.ElementTree as ET

SOURCE_PREFIX = "ios/CalmTeams/"


def xccov(*args):
    result = subprocess.run(
        ["xcrun", "xccov", "view", "--archive", *args],
        check=True,
        capture_output=True,
        text=True,
    )
    return result.stdout


def bundle_path(argument, root):
    """Returns the .xcresult bundle in the repository root that the argument names.

    The path given to xcrun comes from the directory listing, never from the command line,
    so it is always an absolute path inside the repository and cannot be read as an option.
    """
    wanted = os.path.realpath(argument)
    for entry in os.scandir(root):
        if entry.is_dir() and entry.name.endswith(".xcresult") and os.path.join(root, entry.name) == wanted:
            return os.path.join(root, entry.name)
    sys.exit(f"xccov-to-sonar.py: {argument} is not a .xcresult bundle in {root}")


def source_files(xcresult, root):
    files = []
    for line in xccov("--file-list", xcresult).splitlines():
        path = os.path.realpath(line.strip())
        if not path or not path.startswith(root + os.sep):
            continue
        relative = os.path.relpath(path, root)
        if relative.startswith(SOURCE_PREFIX) and "DerivedData" not in relative:
            files.append((path, relative))
    return sorted(set(files), key=lambda item: item[1])


def line_hits(output):
    """Yields (line number, hit count) for each executable line of xccov output."""
    for line in output.splitlines():
        number, sep, rest = line.partition(":")
        if not sep or not number.strip().isdigit():
            continue
        tokens = rest.split()
        if tokens and tokens[0].isdigit():
            yield int(number.strip()), int(tokens[0])


def main():
    if len(sys.argv) != 3:
        sys.exit("usage: python3 scripts/xccov-to-sonar.py TestResults.xcresult sonar-coverage.xml")
    root = os.path.realpath(os.getcwd())
    xcresult, output_path = bundle_path(sys.argv[1], root), sys.argv[2]

    coverage = ET.Element("coverage", version="1")
    covered = total = 0
    files = source_files(xcresult, root)
    for path, relative in files:
        element = ET.SubElement(coverage, "file", path=relative)
        for number, hits in line_hits(xccov("--file", path, xcresult)):
            ET.SubElement(
                element,
                "lineToCover",
                lineNumber=str(number),
                covered="true" if hits > 0 else "false",
            )
            total += 1
            covered += hits > 0

    ET.ElementTree(coverage).write(output_path, encoding="utf-8", xml_declaration=True)
    percent = 100 * covered / total if total else 0.0
    print(f"{output_path}: {len(files)} files, {covered}/{total} lines covered ({percent:.1f}%)")


if __name__ == "__main__":
    main()
