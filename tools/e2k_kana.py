# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Shogo Muramatsu
"""日本語のセリフの中の英単語をカタカナの読みにする (e2k。VoicedSlide・AnimatedSlide の音声合成の前に slc.englishKana から呼ぶ)

    <e2k>/python/bin/python tools/e2k_kana.py --in "{in}" --out "{out}"

--in  : 英単語を 1 行に 1 つ (UTF-8)
--out : 同じ行の数で読み (UTF-8)。綴りどおりに読む語 (略語など) は空の行
規則:
  - すべて大文字 (PSNR・GPU) と 1 文字の語は綴りどおり (空の行)
  - 大文字で区切れる語 (GitHub・PowerPoint) は区切って読む (Git + Hub)
  - e2k の NGram が英単語らしくないと判じた語 (tmux・mkdir・csv) は綴りどおり
  - 短い語と拡張子は COMMON の読み (e2k は for → ファー、this → チス、tex → テクス と読んだ)
e2k (コードは Unlicense。モデルは Wiktionary・JMdict/EDICT (CC BY-SA) と CMUDict (BSD) から学習) を使う。
すべて PC の中で行う (文を外に出さない)。
"""
import argparse
import re
import sys


COMMON = {
    "the": "ザ", "to": "トゥー", "of": "オブ", "for": "フォー", "this": "ディス", "that": "ザット",
    "is": "イズ", "in": "イン", "on": "オン", "it": "イット", "with": "ウィズ", "by": "バイ", "or": "オア",
    "tex": "テック", "py": "パイ", "sh": "エスエイチ", "md": "エムディー", "exit": "エグジット",
}


def reading(word, c2k, ngram):
    if word.lower() in COMMON and not word.isupper():
        return COMMON[word.lower()]
    if len(word) < 2 or word.isupper():
        return ""
    parts = re.findall(r"[A-Z]?[a-z]+|[A-Z]+(?![a-z])", word)
    if not parts or "".join(parts) != word:
        parts = [word]
    out = []
    for p in parts:
        if len(p) < 2 or p.isupper():
            return ""                                # 一部が略語なら語全体を綴りどおりに (iOS など)
        w = p.lower()
        if w in COMMON:
            out.append(COMMON[w])
            continue
        if not ngram(w):
            return ""
        out.append(c2k(w))
    return "".join(out)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--in", dest="inp", required=True)
    p.add_argument("--out", required=True)
    a = p.parse_args()
    from e2k import C2K, NGram
    c2k, ngram = C2K(), NGram()
    with open(a.inp, encoding="utf-8") as f:
        words = [line.strip() for line in f]
    with open(a.out, "w", encoding="utf-8", newline="\n") as f:
        for w in words:
            f.write((reading(w, c2k, ngram) if w else "") + "\n")


if __name__ == "__main__":
    sys.exit(main())
