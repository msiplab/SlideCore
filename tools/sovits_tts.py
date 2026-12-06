# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Shogo Muramatsu
"""GPT-SoVITS で、参照音声の声に似せて文を読み上げる (VoicedSlide の外部コマンドの音声合成から呼ぶ)

    <GPT-SoVITS>/.venv/bin/python tools/sovits_tts.py --root <GPT-SoVITS> --ref sample_001.wav \
        --in "{in}" --out "{out}"

--in    : 読み上げる文 (UTF-8 のテキストファイル)
--out   : 書き出す WAV
--ref   : 参照音声 (3〜10 秒)。同じ名前の .txt (参照音声で話している文) があれば使う
--aux   : ほかの参照音声 (声の特徴を混ぜる。いくつでも)
--version : tts_infer.yaml の版 (既定 v2ProPlus)
--temperature / --top-p / --top-k / --seed : 生成のゆらぎ (temperature を下げると抑揚が穏やかになる)
--sovits / --gpt : 学習し直したモデル (VoicedSlide の tools/sovits_train.py の結果)。なければ学習済みのまま
--flatten : 声の高さの上下を何倍にするか (0.6 などで抑揚を穏やかに。WORLD で作り直すので音質は少し落ちる)
すべて PC の中で行う (音声も文も外に出さない)。
"""
import argparse
import os
import sys

import numpy as np


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--root", required=True)
    p.add_argument("--ref", required=True)
    p.add_argument("--in", dest="inp", required=True)
    p.add_argument("--out", required=True)
    p.add_argument("--aux", nargs="*", default=[])
    p.add_argument("--lang", default="ja")
    p.add_argument("--version", default="v2ProPlus")
    p.add_argument("--speed", type=float, default=1.0)
    p.add_argument("--temperature", type=float, default=1.0)   # 小さいほど抑揚の振れが小さい
    p.add_argument("--top-p", type=float, default=1.0)
    p.add_argument("--top-k", type=int, default=15)
    p.add_argument("--seed", type=int, default=-1)
    p.add_argument("--flatten", type=float, default=1.0)
    p.add_argument("--sovits", default="")    # 学習し直した SoVITS のモデル (sovits_train.py の SOVITS_WEIGHTS)
    p.add_argument("--gpt", default="")       # 学習し直した GPT のモデル (GPT_WEIGHTS)       # 声の高さの上下を何倍にするか (1 = そのまま。0.6 で穏やかに)
    a = p.parse_args()

    ref = os.path.abspath(a.ref)
    aux = [os.path.abspath(x) for x in a.aux]
    inp = os.path.abspath(a.inp)
    out = os.path.abspath(a.out)
    os.chdir(a.root)                      # 設定ファイルのパスは GPT-SoVITS のフォルダからの相対
    sys.path.insert(0, a.root)
    sys.path.insert(0, os.path.join(a.root, "GPT_SoVITS"))
    import soundfile as sf
    from TTS_infer_pack.TTS import TTS, TTS_Config

    # 版ごとのモデルのファイルを読む (TTS_Config.update_version は版の名前を変えるだけで、モデルは変えない)
    import yaml
    with open("GPT_SoVITS/configs/tts_infer.yaml", encoding="utf-8") as f:
        configs = yaml.safe_load(f)
    base = TTS_Config.default_configs.get(a.version) or configs[a.version]
    base = dict(base, **configs.get(a.version, {}))
    base.update(device="cuda", is_half=True, version=a.version)
    if a.sovits: base["vits_weights_path"] = os.path.abspath(a.sovits) if os.path.isabs(a.sovits) else a.sovits
    if a.gpt: base["t2s_weights_path"] = os.path.abspath(a.gpt) if os.path.isabs(a.gpt) else a.gpt
    configs["custom"] = base
    cfg = TTS_Config(configs)
    print(f"version {cfg.version}: {cfg.t2s_weights_path} / {cfg.vits_weights_path}", file=sys.stderr)
    tts = TTS(cfg)

    with open(inp, encoding="utf-8") as f:
        text = f.read().strip()
    prompt = ""
    txt = os.path.splitext(ref)[0] + ".txt"
    if os.path.isfile(txt):
        with open(txt, encoding="utf-8") as f:
            prompt = f.read().strip()
    # 生成が止まらなくなる (同じ音を繰り返す) ことがあるので、文字数から見て長すぎたら種を変えて作り直す
    limit = max(10.0, 0.4 * len(text) / a.speed)          # 日本語はふつう 1 文字 0.15〜0.2 秒
    seed = a.seed
    temperature = a.temperature
    for attempt in range(4):
        if attempt == 3:                                     # それでも長すぎるときは、ゆらぎを既定に戻す
            temperature, seed = 1.0, a.seed
        sr, audio = None, []
        for sr, chunk in tts.run({
            "text": text, "text_lang": a.lang,
            "ref_audio_path": ref, "aux_ref_audio_paths": aux,
            "prompt_text": prompt, "prompt_lang": a.lang,
            "speed_factor": a.speed, "text_split_method": "cut5",
            "temperature": temperature, "top_p": a.top_p if attempt < 3 else 1.0, "top_k": a.top_k if attempt < 3 else 15, "seed": seed,
            "batch_size": 4, "parallel_infer": True,
        }):
            audio.append(chunk)
        y = np.concatenate(audio)
        if len(y) / sr <= limit:
            break
        print(f"長すぎる ({len(y) / sr:.0f} 秒 > {limit:.0f} 秒) ので作り直す", file=sys.stderr)
        seed = (seed if seed >= 0 else 0) + 1000 + attempt
    if a.flatten < 1.0:
        y = flatten_pitch(y, sr, a.flatten)
    sf.write(out, y, sr, subtype="PCM_16")


def flatten_pitch(y, sr, k):
    """声の高さ (F0) の、中央値からのずれ (対数) を k 倍にして作り直す (WORLD)。抑揚を穏やかにする"""
    import pyworld
    x = y.astype(np.float64)
    if np.issubdtype(y.dtype, np.integer):
        x = x / 32768.0
    f0, t = pyworld.dio(x, sr)                  # harvest より 10 倍速く、結果はほぼ同じ (53 秒の音声で 9.5 → 0.9 秒)
    f0 = pyworld.stonemask(x, f0, t, sr)
    sp = pyworld.cheaptrick(x, f0, t, sr)
    ap = pyworld.d4c(x, f0, t, sr)
    v = f0 > 0
    if v.any():
        lf = np.log(f0[v])
        m = np.median(lf)
        f0[v] = np.exp(m + k * (lf - m))
    z = pyworld.synthesize(f0, sp, ap, sr)
    z = z / max(1e-9, np.max(np.abs(z))) * min(0.99, np.max(np.abs(x)))
    return z


if __name__ == "__main__":
    main()
