function cfg = defaultConfig()
% DEFAULTCONFIG  SlideCore の設定の既定値 (AnimatedSlide と VoicedSlide に共通の項目)
%
%   cfg = slc.defaultConfig()
%   各アプリはこれに自分の項目を足す (asl.defaultConfig / vs.defaultConfig)。同じ project.json を両方のアプリで開けるよう、
%   ここにある項目の名前と値の意味は両アプリで同じにする。

cfg.pdfFile    = "";            % 入力 PDF
cfg.texFile    = "";            % 入力 tex (s2vnarration.sty でセリフを書いたもの。組版して PDF にする)
cfg.scriptFile = "";            % セリフ (.md / .csv / フォルダ)。形式は slc.readScript を参照
cfg.dictFile   = "";            % 読み替え辞書 (CSV: from,to)
cfg.outDir     = string(fullfile(pwd, "out"));
cfg.fps        = 30;            % 動画のフレームレート (指し棒の時刻をフレームに直す。slc.resolvePointers)
cfg.width      = 1920;          % 動画・スライド画像の解像度
cfg.height     = 1080;
cfg.sampleRate = 48000;         % 出力音声のサンプリング周波数
cfg.rate       = 1.0;           % 全体の話速 (1 = 等倍, >1 で速く)
cfg.ttsEngine  = "windows";     % "windows" / "winrt" / "microsoft" / "google" / "command" (外部コマンド)
cfg.voice      = "Microsoft Haruka Desktop";   % windows エンジンの音声名
cfg.cloudOptions = "";          % クラウド用 setOptions の引数 (例: "VoiceName=ja-JP-NanamiNeural")
cfg.micName    = "";            % アフレコ・マイクのテストの入力の機器の名前 (slc.micDevices の keys。"" = システムの既定。
                                %   番号 (ID) は機器をつなぎ替えるとずれるので名前で保存する)
cfg.asrEngine   = "auto";       % 文字起こし: "auto" / "matlab" (MATLAB の Whisper) / "whispercpp" / "command" (slc.transcribe。PC の中)
cfg.whisperPython = "";         % MATLAB の Whisper が使う Python (空なら専用の環境。slc.hasMatlabWhisper)
cfg.whisperModelSize = "large"; % MATLAB の Whisper のモデルの大きさ: "large" / "medium" / "small" / "base" / "tiny"
cfg.whisperCpp  = "whisper-cli";% whisper.cpp の whisper-cli のパス
cfg.whisperModel = "";          % Whisper のモデル (whisper.cpp は ggml の .bin のパス、ほかはモデル名。空なら探す)
cfg.whisperVad  = "";          % whisper.cpp の VAD のモデル (ggml-silero-*.bin。空なら whisper.cpp の models から探す)
cfg.asrCommand  = "";           % asrEngine="command" のコマンド。{in} = 16 kHz の WAV, {out} = 拡張子なしの出力, {lang}
cfg.asrLang     = "";           % 文字起こしの言語 (空なら音声の言語 audioLang)
cfg.ttsCommand = "";            % ttsEngine="command" のコマンド。{in} = テキストファイル, {out} = WAV (slc.synthesize)
cfg.sovitsRoot  = "";           % ttsEngine="sovits": GPT-SoVITS の場所 (空なら探す。slc.findSovits)
cfg.sovitsRef   = "";           % 参照音声 (声を似せる元。3〜10 秒の WAV。同じ名前の .txt に話している文)
cfg.sovitsVersion = "v2ProPlus";% GPT-SoVITS の版: "v2ProPlus" / "v2Pro" / "v4" / "v2"
cfg.sovitsModel = "";          % 講師の声で学習し直した SoVITS のモデル (.pth。VoicedSlide の tools/sovits_train.py。空なら学習済みのまま)
cfg.sovitsGpt   = "";           % 講師の声で学習し直した GPT のモデル (.ckpt)
cfg.sovitsFlatten = 0.6;        % 抑揚 (声の高さの上下) の倍率。1 でそのまま、小さいほど穏やか
cfg.sbv2Root    = "";           % ttsEngine="sbv2": Style-Bert-VITS2 の場所 (空なら探す。slc.findSbv2)
cfg.sbv2Model   = "";           % 講師の声で学習した Style-Bert-VITS2 (JP-Extra) のモデル (.safetensors。同じフォルダに config.json・style_vectors.npy)
cfg.sbv2Intonation = 1;         % 抑揚の倍率 (1 でそのまま、小さいほど穏やか)
cfg.sbv2Length  = 1.1;          % 話す長さの倍率 (1 でそのまま、大きいほどゆっくり。1.1 で読み違いが減った)
cfg.sbv2Style  = "";            % Style-Bert-VITS2 の話し方のスタイル (モデルの style 名。空なら Neutral)
cfg.sbv2StyleWeight = 1;       % スタイルの強さ (1 = 既定)
cfg.ojtVoice    = "mei";        % ttsEngine="pyopenjtalk" の声: "mei" (女性。同梱) / "m001" (男性。HTS Voice「NIT ATR503 M001」。slc.findPyOpenJTalk)
cfg.kokoroRoot  = "";           % ttsEngine="kokoro": Kokoro の場所 (python/ と models/ のあるフォルダ。空なら探す。slc.findKokoro)
cfg.kokoroVoice = "af_heart";   % Kokoro の声 (af_heart = 米国の英語・女性。a/b = 米/英、f/m = 女性/男性)
cfg.converter  = "photoshop";   % PDF → 画像: "photoshop" / "pdftoppm"
cfg.pdftoppm   = "pdftoppm";    % pdftoppm のパス
cfg.pdftotext  = "pdftotext";   % pdftotext のパス (ポインタ位置・セリフ下書き用に PDF の文字を読む)
cfg.ffmpeg     = "ffmpeg";      % ffmpeg のパス (MP4 への音声多重化に使用)

% 言語
cfg.audioLang = "ja";           % 音声の言語: "ja" / "en" (セリフの text / textEn のどちらを読むか)
cfg.subLangs  = "ja";           % 字幕の言語: "ja" / "en" / "ja,en" (両方) / "none" (なし)

% レーザーポインタ
cfg.pointerMode   = "semi";     % "off" / "manual" (指定ファイル) / "semi" (セリフ中の [*...]) / "auto" (自動で [*...] を補う)
cfg.pointerFile   = "";         % 手動モードのポインタ指定ファイル (CSV)
cfg.pointerHold   = 2.5;        % 1 回の表示秒数
cfg.pointerSize   = 20;         % ポインタの大きさの基準 (光点の半径など。px, 1080p 換算)
cfg.pointerShape  = "dot";      % 形: "dot" (光点) / "ring" (輪) / "underline" (下線・蛍光ペン) / "arrow" (矢印) / "spotlight"
cfg.pointerColor  = "red";      % 色: "red" / "orange" / "green" / "blue" / "yellow"
cfg.useOcr        = true;       % PDF の文字で見つからないとき OCR で探すか

% 画面と LLM
cfg.uiLang      = "ja";         % 画面の言語: "ja" / "en"。プロジェクトではなく、この PC の設定 (getpref("VoicedSlide", "uiLang")) が正。
                                %   アプリを開き直すと反映する (2026-10-17)
cfg.theme       = "auto";       % 画面の明るさ: "auto" (OS・MATLAB に合わせる) / "light" / "dark"
cfg.localOnly   = false;        % true: PC の外に送らない (OpenAI・クラウドの音声合成・外部の生成 AI への依頼文を止める)
cfg.llmModel    = "";           % モデル名 (空なら openai はアドオンの既定。ollama は必須)
end
