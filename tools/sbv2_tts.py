# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (c) 2026 Shogo Muramatsu
# このファイルは Style-Bert-VITS2 (AGPL-3.0) を読み込むので、AGPL-3.0 で配る (ほかのファイルは MIT。LICENSE を参照)
"""Style-Bert-VITS2 (JP-Extra) の学習したモデルで文を読み上げる (VoicedSlide の音声合成から呼ぶ)

    <Style-Bert-VITS2>/.venv/bin/python tools/sbv2_tts.py --root <Style-Bert-VITS2> \
        --model model_assets/<名前>/<名前>_e100_s6600.safetensors --in "{in}" --out "{out}"

--in    : 読み上げる文 (UTF-8 のテキストファイル)
--out   : 書き出す WAV (44.1 kHz)
--model : 学習したモデル (.safetensors)。同じフォルダの config.json と style_vectors.npy を使う
--length : 話す長さの倍率 (1 = そのまま。大きいほどゆっくり)
--intonation : 抑揚の倍率 (1 = そのまま。小さいほど穏やか)
--sdp / --noise / --noise-w : 話し方のゆらぎ (既定 0 / 0.4 / 0.8。Style-Bert-VITS2 の既定 0.2 / 0.6 より
          読み違いが少なかった: 講師の声で学習したモデルで、Whisper の誤り率 20.6% → 13.7% (長さ 1.1 と合わせて))
--style / --style-weight : スタイル (既定は Neutral)
文は句点ごとに分けて読み、あいだに --pause 秒の間を入れる (長い文で崩れにくくするため)。
すべて PC の中で行う (音声も文も外に出さない)。
"""
import argparse
import os
import re
import sys
from pathlib import Path


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--root", required=True)
    p.add_argument("--model", required=True)
    p.add_argument("--in", dest="inp", required=True)
    p.add_argument("--out", required=True)
    p.add_argument("--length", type=float, default=1.0)
    p.add_argument("--intonation", type=float, default=1.0)
    p.add_argument("--sdp", type=float, default=0.0)
    p.add_argument("--noise", type=float, default=0.4)
    p.add_argument("--noise-w", type=float, default=0.8)
    p.add_argument("--style", default="Neutral")
    p.add_argument("--style-weight", type=float, default=1.0)
    p.add_argument("--pause", type=float, default=0.4)
    p.add_argument("--device", default="cuda")
    a = p.parse_args()

    model = os.path.abspath(a.model)
    inp = os.path.abspath(a.inp)
    out = os.path.abspath(a.out)
    os.chdir(a.root)                       # BERT のモデルは Style-Bert-VITS2 のフォルダからの相対
    sys.path.insert(0, a.root)
    import soundfile as sf
    from style_bert_vits2.constants import Languages
    from style_bert_vits2.nlp import bert_models
    from style_bert_vits2.tts_model import TTSModel

    with open(inp, encoding="utf-8") as f:
        text = f.read().strip()
    # 句点・疑問符・改行で分ける (1 行ずつ読み、あいだに間を入れる)
    lines = [s for s in re.split(r"(?<=[。！？!?])|\n", text) if s and s.strip()]
    text = "\n".join(s.strip() for s in lines)

    bert_models.load_model(Languages.JP, device_map=a.device)
    bert_models.load_tokenizer(Languages.JP)
    d = os.path.dirname(model)
    tts = TTSModel(model_path=Path(model), config_path=Path(d, "config.json"),
                   style_vec_path=Path(d, "style_vectors.npy"), device=a.device)
    sr, y = tts.infer(text, language=Languages.JP, sdp_ratio=a.sdp, noise=a.noise, noise_w=a.noise_w,
                      length=a.length, line_split=True, split_interval=a.pause, style=a.style,
                      style_weight=a.style_weight, intonation_scale=a.intonation)
    sf.write(out, y, sr, subtype="PCM_16")


if __name__ == "__main__":
    main()
