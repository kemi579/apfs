# Упаковывает важные строки smoke-лога в GitHub-аннотации (::error::),
# чтобы диагностику можно было прочитать через API даже при недоступности логов.
import os
import re

LOG = "/tmp/smoke.log"
CACHE = ".godot/global_script_class_cache.cfg"
PATTERNS = re.compile(
    r"SCRIPT ERROR|ERROR:|Parse Error|Invalid|Cannot|Could not|Failed to|AUTOTEST|WARNING"
)


def main() -> None:
    try:
        with open(LOG, errors="replace") as f:
            lines = [l.rstrip() for l in f]
    except OSError:
        print("::error title=smoke::smoke.log is missing")
        return

    sel = [l for l in lines if PATTERNS.search(l)]
    if not sel:
        sel = lines[:20]
    sel = sel[:50]

    dedup = []
    for line in sel:
        if dedup and dedup[-1][0] == line:
            dedup[-1] = (line, dedup[-1][1] + 1)
        else:
            dedup.append((line, 1))
    sel = [
        line if count == 1 else line[:80] + " (x" + str(count) + ")"
        for line, count in dedup
    ]

    try:
        with open(CACHE, errors="replace") as f:
            cache = f.read()
        sel.append(
            "CLASS_CACHE_LINES="
            + str(cache.count("\n"))
            + " EntityInCache="
            + str('"Entity"' in cache)
        )
    except OSError:
        sel.append("CLASS_CACHE_FILE_MISSING")

    chunks = []
    cur = ""
    for line in sel:
        piece = line[:110]
        if len(cur) + len(piece) + 3 > 420:
            chunks.append(cur)
            cur = piece
        else:
            cur = (cur + " / " + piece) if cur else piece
    if cur:
        chunks.append(cur)

    for chunk in chunks[:9]:
        print("::error title=smoke::" + chunk)


if __name__ == "__main__":
    main()
