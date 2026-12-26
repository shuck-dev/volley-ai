#!/usr/bin/env python3
"""Prints the sentences each golden bank commit removed, as path:old-line-number: sentence."""

import collections
import os
import re
import subprocess
import sys

GOLDEN_BANK = "/home/josh/gamedev/volley-ai"
# A list item, heading, quote or table row starts its own sentence.
BLOCK_START = re.compile(r"^\s*(?:[-*+]\s|\d+\.\s|#{1,6}\s|>|\|)")
SENTENCE_END = re.compile(r"(?<=[.!?])\s+|(?<=[.!?][\"”)\]*_`])\s+")
# A hook's inherited git variables would override -C.
GIT_VARIABLES = ("GIT_DIR", "GIT_INDEX_FILE", "GIT_WORK_TREE", "GIT_PREFIX")


def git(repository, *arguments):
    environment = {name: value for name, value in os.environ.items() if name not in GIT_VARIABLES}
    command = ["git", "-C", repository, "-c", "core.quotepath=off", *arguments]
    result = subprocess.run(
        command, capture_output=True, text=True, errors="replace", env=environment, check=True
    )

    return result.stdout


def blocks_of(text):
    """The markdown's paragraphs and items, each as a list of (line number, line)."""
    blocks = [[]]
    in_frontmatter = False

    for number, line in enumerate(text.splitlines(), start=1):
        if line.strip() == "---":
            in_frontmatter = number == 1
            blocks.append([])
            continue

        if in_frontmatter or not line.strip() or BLOCK_START.match(line):
            blocks.append([])

        if line.strip():
            blocks[-1].append((number, line.strip()))

    return [block for block in blocks if block]


def sentences_of_block(block):
    """Each sentence with the line it starts on, however the block is wrapped."""
    joined = ""
    starts = []

    for number, line in block:
        starts.append((len(joined), number))
        joined += " ".join(line.split()) + " "

    offset = 0

    for sentence in SENTENCE_END.split(joined.strip()):
        offset = joined.index(sentence, offset)
        number = [number for start, number in starts if start <= offset][-1]
        yield number, sentence


def sentences_of(path, text):
    """A markdown file is read by sentence, and any other file by line."""

    if not path.endswith(".md"):
        lines = enumerate(text.splitlines(), start=1)

        return [(number, " ".join(line.split())) for number, line in lines if line.strip()]

    return [sentence for block in blocks_of(text) for sentence in sentences_of_block(block)]


def removed_sentences(path, old_text, new_text):
    """The old sentences the new text no longer holds, a repeated one counted each time."""
    kept = collections.Counter(sentence for _, sentence in sentences_of(path, new_text))

    for number, sentence in sentences_of(path, old_text):
        if kept[sentence]:
            kept[sentence] -= 1
        else:
            yield number, sentence


def changed_files(repository, commit):
    """Each file the commit changed or deleted against its first parent, as (old path, new path)."""
    listing = git(
        repository, "diff-tree", "-r", "-M", "--name-status", "--no-commit-id", f"{commit}^1", commit
    )

    for line in listing.splitlines():
        status, *paths = line.split("\t")

        if status.startswith("A"):
            continue

        yield paths[0], None if status == "D" else paths[-1]


def report(repository, commit):
    print(git(repository, "log", "-1", f"--format=== {repository} %h %s", commit), end="")
    parents = git(repository, "log", "-1", "--format=%P", commit).split()
    count = 0

    for old_path, new_path in changed_files(repository, commit) if parents else []:
        old_text = git(repository, "show", f"{commit}^1:{old_path}")
        new_text = git(repository, "show", f"{commit}:{new_path}") if new_path else ""

        for number, sentence in removed_sentences(old_path, old_text, new_text):
            print(f"{old_path}:{number}: {sentence}")
            count += 1

    if not count:
        print("(no removed sentences)")


def main(commits):
    if not commits:
        print("usage: deleted-lines.sh <commit>...", file=sys.stderr)

        return 2

    repository = os.environ.get("VOLLEY_GOLDEN_BANK") or GOLDEN_BANK
    status = 0

    for name in commits:
        try:
            commit = git(repository, "rev-parse", "--verify", "--quiet", "--end-of-options", name + "^{commit}")
            report(repository, commit.strip())
        except subprocess.CalledProcessError:
            print(f"deleted-lines: cannot read commit {name} in {repository}", file=sys.stderr)
            status = 1

    return status


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
