#!/usr/bin/env python3
"""Summarises Xcode result bundles on the GitHub Actions run page and annotates failures.

Usage: python3 scripts/report-tests.py build/UnitTests.xcresult [...]
Requires Xcode 16+. Outside GitHub Actions the summary is printed.
"""
import json
import os
import subprocess
import sys


def escape(text):
    return text.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")


def main(bundles):
    lines = ["### Test results", "", "| Suite | Result | Passed | Failed | Skipped |", "|---|---|---|---|---|"]
    for bundle in bundles:
        name = os.path.splitext(os.path.basename(bundle))[0]
        if not os.path.isdir(bundle):
            lines.append(f"| {name} | not run | – | – | – |")
            continue
        output = subprocess.run(
            ["xcrun", "xcresulttool", "get", "test-results", "summary", "--path", bundle],
            check=True, capture_output=True, text=True,
        ).stdout
        summary = json.loads(output)
        lines.append("| {} | {} | {} | {} | {} |".format(
            name, summary.get("result", "unknown"),
            summary.get("passedTests", 0), summary.get("failedTests", 0), summary.get("skippedTests", 0),
        ))
        for failure in summary.get("testFailures", []):
            message = escape(failure.get("failureText", "failed"))
            print(f"::error title={escape(failure.get('testName', name))}::{message}")
    text = "\n".join(lines) + "\n"
    print(text)
    if "GITHUB_STEP_SUMMARY" in os.environ:
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as f:
            f.write(text)


if __name__ == "__main__":
    main(sys.argv[1:])
