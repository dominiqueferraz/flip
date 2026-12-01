from datetime import datetime, timezone
import fcntl
import json
from pathlib import Path
import subprocess


ROOT = Path(__file__).resolve().parents[1]
HISTORY_PATH = Path("build/ios/archive-history.jsonl")


def primary_checkout():
    result = subprocess.run(
        ["git", "rev-parse", "--path-format=absolute", "--git-common-dir", "--show-prefix"],
        cwd=ROOT,
        capture_output=True,
        text=True,
    )
    if result.returncode:
        return ROOT
    common_dir, prefix = result.stdout.splitlines()
    return Path(common_dir).parent / prefix


def record(history, status, **details):
    history.parent.mkdir(parents=True, exist_ok=True)
    entry = dict(details, status=status, time=datetime.now(timezone.utc).isoformat())
    with history.open("a", encoding="utf-8") as stream:
        fcntl.flock(stream, fcntl.LOCK_EX)
        stream.write(json.dumps(entry) + "\n")


def next_build_number(history, saved_number):
    highest_build = saved_number
    test_builds = 0
    counted_test_builds = 0
    with history.open("a+", encoding="utf-8") as stream:
        fcntl.flock(stream, fcntl.LOCK_SH)
        stream.seek(0)
        for line in stream:
            entry = json.loads(line)
            if entry["status"] == "test-compiled":
                test_builds += 1
            elif entry["status"] == "passed":
                highest_build = max(highest_build, entry["build"])
                counted_test_builds = max(counted_test_builds, entry.get("test_builds_through", 0))

    return highest_build + test_builds - counted_test_builds + 1, test_builds
