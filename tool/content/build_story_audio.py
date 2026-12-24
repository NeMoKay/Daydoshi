import argparse
import json
import sqlite3
from pathlib import Path

from build_audio import (
    HSK_LEVELS,
    Listener,
    open_voice,
    read_lexicon,
    save,
    say_example,
    write_lexicon,
)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--hsk", type=Path, required=True)
    parser.add_argument("--database", type=Path, required=True)
    parser.add_argument("--voice", type=Path, required=True)
    parser.add_argument("--listener", type=Path, required=True)
    parser.add_argument("--work-dir", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--part", type=int, default=0)
    parser.add_argument("--parts", type=int, default=1)
    options = parser.parse_args()

    all_words = json.loads(options.hsk.read_text(encoding="utf-8"))
    words = [word for word in all_words if word["level"] in HSK_LEVELS]
    lexicon = options.work_dir / f"story-lexicon-{options.part}.txt"
    write_lexicon(lexicon, words, read_lexicon(options.voice / "lexicon-zh.txt"))
    voice = open_voice(options.voice, lexicon, 2)
    listener = Listener(options.listener, 1)
    options.output.mkdir(parents=True, exist_ok=True)

    database = sqlite3.connect(options.database)
    lines = [
        (f"{story}_{position}", chinese)
        for story, position, chinese in database.execute(
            "SELECT story_id, position, chinese FROM story_lines ORDER BY 1, 2"
        )
    ]
    lines += [
        (f"{story}_v{number}_{position}", chinese)
        for story, number, position, chinese in database.execute(
            "SELECT story_id, number, position, chinese FROM story_variant_lines "
            "ORDER BY 1, 2, 3"
        )
    ]
    report = options.work_dir / f"story-audio-{options.part}.tsv"
    with report.open("a", encoding="utf-8") as log:
        for name, chinese in lines[options.part :: options.parts]:
            target = options.output / f"{name}.m4a"
            if target.exists():
                continue
            score, sound = say_example(voice, listener, chinese)
            save(sound, voice.sample_rate, target)
            log.write(f"{name}\t{chinese}\t{score:.2f}\n")
            log.flush()


if __name__ == "__main__":
    main()
