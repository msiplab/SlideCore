function [y, words] = speechAudio(k, ttsText, rate, cfg, cacheDir)
% SPEECHAUDIO  スライド k の発話音声を返す (合成条件が同じならキャッシュを使う)
%
%   [y, words] = slc.speechAudio(k, ttsText, rate, cfg, cacheDir)
%
%   cacheDir/slideNN.wav と slideNN.json (合成条件と語ごとの時刻) を保存し、
%   条件が一致すれば再利用する。ttsText が空なら空の列ベクトルを返す。
%   words は slc.synthesize と同じ [文字位置, 秒]。

words = zeros(0, 2);
if strlength(ttsText) == 0, y = zeros(0, 1); return; end
if ~isfolder(cacheDir), mkdir(cacheDir); end
wav  = fullfile(cacheDir, sprintf("slide%02d.wav", k));
meta = fullfile(cacheDir, sprintf("slide%02d.json", k));

key = struct(text=ttsText, engine=cfg.ttsEngine, voice=cfg.voice, ...
    cloudOptions=cfg.cloudOptions, rate=rate, sampleRate=cfg.sampleRate);
if cfg.ttsEngine == "command", key.command = cfg.ttsCommand; end   % ほかのエンジンのキャッシュは変えない
if cfg.ttsEngine == "sovits"                     % 参照音声 (と更新日時)・版・抑揚が変わったら作り直す
    r = dir(cfg.sovitsRef); t = 0; if ~isempty(r), t = r.datenum; end
    key.sovits = struct(ref=cfg.sovitsRef, refTime=t, version=cfg.sovitsVersion, flatten=cfg.sovitsFlatten);
    if isfield(cfg, "sovitsModel"), key.sovits.model = cfg.sovitsModel; key.sovits.gpt = cfg.sovitsGpt; end
end
if cfg.ttsEngine == "kokoro" && isfield(cfg, "kokoroVoice"), key.kokoro = cfg.kokoroVoice; end
if cfg.ttsEngine == "pyopenjtalk" && isfield(cfg, "ojtVoice"), key.ojt = cfg.ojtVoice; end         % 声を変えたら作り直す
if cfg.ttsEngine == "pyopenjtalk", key.ojtSplit = 2; end      % 長い息継ぎの区切りを分ける (openjtalk_tts.py の split_long。0.13.0、複合の助詞の途中で切らない 0.13.1) 前の音声は作り直す
if cfg.ttsEngine == "sbv2"                       % モデル (と更新日時)・抑揚・長さが変わったら作り直す
    r = dir(cfg.sbv2Model); t = 0; if ~isempty(r), t = r.datenum; end
    key.sbv2 = struct(model=cfg.sbv2Model, modelTime=t, intonation=cfg.sbv2Intonation, length=cfg.sbv2Length);
    if isfield(cfg, "sbv2Style"), key.sbv2.style = cfg.sbv2Style; key.sbv2.styleWeight = cfg.sbv2StyleWeight; end
end
if isfile(wav) && isfile(meta)
    m = jsondecode(slc.readText(meta));
    if isfield(m, "key") && isequal(jsonencode(m.key), jsonencode(key))
        y = audioread(wav);
        words = reshape(m.words, [], 2);
        return
    end
end

[y, words] = slc.synthesize(ttsText, cfg, rate);
audiowrite(wav, y, cfg.sampleRate, BitsPerSample=16);
fid = fopen(meta, "w", "n", "UTF-8");
fprintf(fid, "%s", jsonencode(struct(key=key, words=words)));
fclose(fid);
y = audioread(wav);   % 16 bit に量子化した値にそろえる
end
