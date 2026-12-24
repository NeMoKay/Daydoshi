import argparse
import json
import shutil
from pathlib import Path

PAIRS = {"opus-mt-zh-en": "zh_en", "opus-mt-en-ru": "en_ru"}
MODELS = {
    "encoder_model_quantized.onnx": "encoder.onnx",
    "decoder_model_quantized.onnx": "decoder.onnx",
}


def write_tokens(source, target):
    model = json.loads(source.read_text(encoding="utf-8"))["model"]
    lines = []
    for token, score in model["vocab"]:
        if "\t" in token or "\n" in token or "\r" in token:
            raise ValueError(f"Неподходящий знак: {token!r}")
        lines.append(f"{token}\t{score:.4f}")
    target.write_text("\n".join(lines), encoding="utf-8")
    return len(lines)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--models", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    options = parser.parse_args()

    for name, folder in PAIRS.items():
        source = options.models / name
        target = options.output / folder
        target.mkdir(parents=True, exist_ok=True)
        for original, short in MODELS.items():
            shutil.copyfile(source / original, target / short)
        count = write_tokens(source / "tokenizer.json", target / "tokens.txt")
        config = json.loads((source / "config.json").read_text(encoding="utf-8"))
        ends = (config["eos_token_id"], config["pad_token_id"])
        if ends != (0, count - 1):
            raise ValueError(f"{name}: другие служебные знаки {ends}")
        print(f"{folder}: {count} слогов")


if __name__ == "__main__":
    main()
