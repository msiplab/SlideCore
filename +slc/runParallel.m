function ok = runParallel(fn, jobs, opts)
% RUNPARALLEL  同じ関数をいくつもの引数で、MATLAB の背景のスレッド (backgroundPool) で並べて走らせる
%
%   ok = slc.runParallel(@slc.speechAudio, {{1, "…", 1, cfg, dir}, {2, "…", 1, cfg, dir}}, MaxJobs=4)
%   ok = slc.runParallel(fn, jobs, MaxJobs=n, Progress=@(done, total) …)
%
%   jobs は引数の並び (セル) のセル。返り値は使わない (結果はキャッシュのファイルに残る前提)。
%   ok(i) は i 番目がエラーなく終わったか。音声合成の「先に作っておく」に使う: 足りないキャッシュを
%   並べて作り、そのあと呼ぶ側の今までの 1 行ずつの処理がキャッシュを読む。ここで失敗したものは、
%   その 1 行ずつの処理がもう一度作り、エラーもそこで知らせる (なのでここでは失敗を知らせない)。
%   MaxJobs が 1 以下・jobs が 1 つ以下・背景のスレッドが使えないときは何もしない (ok はすべて false)。

arguments
    fn function_handle
    jobs cell
    opts.MaxJobs (1, 1) double = 4
    opts.Progress = []
end
n = numel(jobs);
ok = false(1, n);
if n <= 1 || opts.MaxJobs <= 1, return; end
try
    pool = backgroundPool;
catch
    return
end
F = cell(1, n);                               % F{i} = jobs{i} の future (送れなかったものは [])
state = zeros(1, n);                          % 0 = まだ, 1 = 走っている, 2 = 終わった
c = onCleanup(@() cancelAll()); %#ok<NASGU>    % 止められたら (Ctrl+C・エラー) 走っているものを取り消す
next = 1;
while any(state < 2)
    while next <= n && sum(state == 1) < opts.MaxJobs
        try
            F{next} = parfeval(pool, fn, 0, jobs{next}{:});
            state(next) = 1;
        catch
            state(next) = 2;                  % 送れなかったものは、呼ぶ側の 1 行ずつの処理に任せる
        end
        next = next + 1;
    end
    pause(0.1);
    for i = find(state == 1)
        if F{i}.State == "finished"
            state(i) = 2;
            ok(i) = isempty(F{i}.Error);
        end
    end
    if ~isempty(opts.Progress), opts.Progress(sum(state == 2), n); end
end
clear c                                       % 後始末を変数があるうちに呼ぶ (関数を出るときは state が先に消える)

    function cancelAll()
        % 入れ子の関数で今の F を見る (onCleanup の無名関数は作った時点の F を覚えてしまう)
        try
            for k = find(state == 1)
                if F{k}.State ~= "finished", cancel(F{k}); end
            end
        catch                                 % 関数を出る途中で変数が先に消えていたとき
        end
    end
end
