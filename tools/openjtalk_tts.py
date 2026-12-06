#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Shogo Muramatsu
"""日本語の音声合成 (pyopenjtalk)。SlideCore の ttsEngine="pyopenjtalk" (slc.findPyOpenJTalk) と、AnimatedSlide の外部コマンドから呼ぶ。

    python openjtalk_tts.py --in text.txt --out speech.wav [--speed 1.0] [--pitch 0] [--voice nitech_jp_atr503_m001.htsvoice]

テキストは UTF-8 のファイルで受け取り、WAV (48 kHz, 16 bit, モノラル) を書く。
pyopenjtalk は Open JTalk の辞書と HTS の声を同梱しているので、OS に Open JTalk を入れなくてよい
(venv: ~/.local/share/slc/python-tts か ~/.local/share/asl/python-tts。slc.findPyOpenJTalk が探す)。音声もテキストも PC の外に出ない。
--voice で HTS の声のファイル (.htsvoice) を変えられる (既定は同梱の Mei = 女性。男性は NIT ATR503 M001 など。
どちらも CC BY 3.0 なので、合成した音声を公開するときは表示が要る。AnimatedSlide の CREDITS.md)。

息継ぎの区切り (、。！？ の間) が長すぎると、HTS の声 (特に M001) が文末の音を何秒も伸ばす
(「…を並行して進められます。」37 モーラで 11.9 秒、文末だけで 7 秒。29 モーラまでは正常)。
そこで、MAX_MORAE を超える区切りは、アクセント句の境目で真ん中に近い所に「、」を入れて分ける (split_long)。
"""
import argparse
import sys

import numpy as np

MAX_MORAE = 26          # 1 つの息継ぎの区切りのモーラ数の上限 (これを超えると「、」で分ける)
PUNCT = set("、。！？!?，．,.")
COMPOUND = ("ついて", "対して", "たいして", "よって", "より", "おいて", "とって", "従って", "したがって", "関して", "かんして", "沿って", "わたって", "向けて", "むけて", "比べて", "くらべて", "して", "とも")   # 「に…」「を…」の複合の助詞の後半


def split_long(text, pyopenjtalk, limit=MAX_MORAE):
    """長い息継ぎの区切りを、アクセント句の境目に「、」を入れて分けた文を返す (区切りが短ければそのまま)"""
    try:
        nodes = pyopenjtalk.run_frontend(text)
    except Exception:
        return text
    out = []
    group = []              # [(アクセント句の文字列, モーラ数)]

    def emit(phrases):
        total = sum(m for _, m in phrases)
        if total <= limit or len(phrases) < 2:
            return "".join(s for s, _ in phrases)
        acc, best, k = 0, None, 1
        for i in range(1, len(phrases)):
            acc += phrases[i - 1][1]
            cost = abs(acc - total / 2)
            prev = phrases[i - 1][0]
            if prev.endswith("の"):                  # 「今の、問題を」のように名詞の前では切らない
                cost += 8
            elif not prev.endswith(tuple("をとやがはにでもへてば")):   # 助詞などの後で切る (「論文用、スクリプト」にしない)
                cost += 6
            if phrases[i][0].startswith(COMPOUND):   # 「内容に、ついて」のように複合の助詞の途中では切らない
                cost += 8
            if best is None or cost < best:
                best, k = cost, i
        return emit(phrases[:k]) + "、" + emit(phrases[k:])

    cur_s, cur_m = "", 0
    for n in nodes:
        s = n.get("string", "")
        if s in PUNCT or n.get("pos") == "記号" and s.strip() in PUNCT:
            if cur_s:
                group.append((cur_s, cur_m))
            out.append(emit(group) + s)
            group, cur_s, cur_m = [], "", 0
            continue
        if n.get("chain_flag", -1) != 1 and cur_s:
            group.append((cur_s, cur_m))
            cur_s, cur_m = "", 0
        cur_s += s
        cur_m += int(n.get("mora_size", 0) or 0)
    if cur_s:
        group.append((cur_s, cur_m))
    out.append(emit(group))
    return "".join(out)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--in", dest="inp", required=True)
    ap.add_argument("--out", dest="out", required=True)
    ap.add_argument("--speed", type=float, default=1.0)
    ap.add_argument("--pitch", type=float, default=0.0, help="半音")
    ap.add_argument("--voice", default="", help="HTS の声のファイル (.htsvoice)。空なら同梱の Mei")
    a = ap.parse_args()

    import pyopenjtalk
    import soundfile as sf

    with open(a.inp, encoding="utf-8") as f:
        text = f.read().strip()
    if not text:
        sf.write(a.out, np.zeros(480, dtype=np.float32), 48000)
        return 0
    text = split_long(text, pyopenjtalk)
    if a.voice:
        eng = pyopenjtalk.HTSEngine(a.voice.encode("utf-8"))
        eng.set_speed(a.speed)
        eng.add_half_tone(a.pitch)
        x = eng.synthesize(pyopenjtalk.extract_fullcontext(text))
        sr = eng.get_sampling_frequency()
    else:
        x, sr = pyopenjtalk.tts(text, speed=a.speed, half_tone=a.pitch)
    x = np.asarray(x, dtype=np.float64) / 32768.0
    peak = np.max(np.abs(x)) if x.size else 0.0
    if peak > 0.99:
        x = x * (0.99 / peak)
    sf.write(a.out, x.astype(np.float32), int(sr))
    return 0


if __name__ == "__main__":
    sys.exit(main())
