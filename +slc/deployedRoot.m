function r = deployedRoot(marker, fallback)
% DEPLOYEDROOT  単独アプリ (MATLAB Compiler) の中で、データのファイル (marker) を持つフォルダを探す
%
%   r = slc.deployedRoot(fullfile("latex", "s2vnarration.sty"), here)
%
%   MATLAB では fallback (ふつうは「この .m の 2 つ上」) をそのまま返す。単独アプリでは、コードは ctfroot/<アプリ名>/ に、
%   AdditionalFiles (latex・resources・web など) は ctfroot の下に「組み立てた PC の絶対パス」のまま入るので
%   (R2026b で確認)、「.m の 2 つ上」からは届かない。ctfroot の下で marker を探し、fullfile(r, marker) があるフォルダ r を返す。
%   見つからなければ fallback。結果は呼ぶ側で覚えておく (slc.coreRoot・asl.appRoot・vs.appRoot)。

arguments
    marker string
    fallback string
end
r = fallback;
if ~isdeployed || isfile(fullfile(fallback, marker)), return; end
[~, nm, ext] = fileparts(marker);
d = dir(fullfile(ctfroot, "**", nm + ext));
for x = d'
    f = string(fullfile(x.folder, x.name));
    if endsWith(f, filesep + marker)
        r = extractBefore(f, strlength(f) - strlength(marker));
        return
    end
end
end
