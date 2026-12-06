# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Shogo Muramatsu
"""Kokoro (英語の音声合成。kokoro-onnx) で文を読み上げる (VoicedSlide・AnimatedSlide の音声合成から呼ぶ)

    <kokoro>/python/bin/python tools/kokoro_tts.py --models <kokoro>/models --voice af_heart --in "{in}" --out "{out}"

--in     : 読み上げる文 (UTF-8 のテキストファイル)
--out    : 書き出す WAV (24 kHz、16 bit)
--models : kokoro-v1.0.onnx と voices-v1.0.bin のあるフォルダ
--voice  : 声 (af_heart など。a = 米国の英語、b = 英国の英語、f = 女性、m = 男性)
--speed  : 話す速さ (1 = そのまま)
--list   : 声の一覧を 1 行ずつ出して終わる
モデル: Kokoro-82M (hexgrad、Apache-2.0)。kokoro-onnx (MIT) と espeak-ng (GPL-3.0。発音の下ごしらえ) を使う。
すべて PC の中で行う (文も音声も外に出さない)。
"""
import argparse
import os
import shutil
import sys
import tempfile
from pathlib import Path


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--models", required=True)
    p.add_argument("--voice", default="af_heart")
    p.add_argument("--speed", type=float, default=1.0)
    p.add_argument("--in", dest="inp")
    p.add_argument("--out")
    p.add_argument("--list", action="store_true")
    a = p.parse_args()
    if sys.platform == "win32":
        win_tempdir(Path(a.models))

    from kokoro_onnx import Kokoro
    import soundfile as sf

    d = Path(a.models)
    k = Kokoro(str(d / "kokoro-v1.0.onnx"), str(d / "voices-v1.0.bin"))
    if a.list:
        print("\n".join(sorted(k.get_voices())))
        return 0
    if not a.inp or not a.out:
        p.error("--in と --out が要ります")
    voice = a.voice if a.voice in k.get_voices() else "af_heart"
    lang = "en-gb" if voice.startswith("b") else "en-us"
    text = Path(a.inp).read_text(encoding="utf-8").strip()
    if not text:
        text = "."
    y, sr = k.create(text, voice=voice, speed=a.speed, lang=lang)
    sf.write(a.out, y, sr, subtype="PCM_16")
    return 0


def win_tempdir(models):
    """Windows: phonemizer は espeak-ng.dll を一時フォルダに写して読み込み、終わるときに消そうとするが、読み込んだままなので
    消せず (PermissionError を出して)、1 回に 4 つずつ %TEMP% に残っていた (0.4 MB ずつ。1 文ごとに呼ぶので講義 1 本で数百 MB)。
    一時フォルダを Kokoro の場所の tmp/ にして、前の回の残りを消す (読み込み中のものは消せないので、同時に動く別の回は壊さない。
    直前の回の DLL はまだ消せないことがあり、tmp/ には多くても 2 回分 = 8 つ、3 MB ほどが残る。増えはしない)。"""
    tmp = models.parent / "tmp"
    tmp.mkdir(exist_ok=True)
    for d in tmp.iterdir():
        shutil.rmtree(d, ignore_errors=True)
    tempfile.tempdir = str(tmp)


if __name__ == "__main__":
    rc = main()
    if sys.platform == "win32":  # phonemizer の後始末 (消せない DLL の削除とエラーの表示) を飛ばす。残りは次の回に消す
        sys.stdout.flush()
        sys.stderr.flush()
        os._exit(rc)
    sys.exit(rc)
