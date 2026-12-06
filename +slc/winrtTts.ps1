# winrtTts.ps1  Helper for Windows speech synthesis (WinRT, Windows.Media.SpeechSynthesis)
#
#   List voices: powershell -File winrtTts.ps1 -List -Out voices.tsv
#                -> one line per voice: "DisplayName<TAB>Gender (Male/Female)<TAB>Language" (UTF-8)
#   Synthesize:  powershell -File winrtTts.ps1 -TextFile in.txt -Voice "Microsoft Ichiro" -Out out.wav -Cues cues.tsv
#                -> out.wav (16 kHz) and per-word "position in input (0-based)<TAB>start seconds" in cues.tsv
#
# Called from s2v.synthesize / s2v.listVoices. Run with Windows PowerShell 5.1 (powershell.exe);
# PowerShell 7 cannot load WinRT types directly.
# Keep this file ASCII only: Windows PowerShell 5.1 reads BOM-less files in the system code page.

param(
    [switch]$List,
    [string]$TextFile,
    [string]$Voice,
    [string]$Out,
    [string]$Cues
)
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Media.SpeechSynthesis.SpeechSynthesizer, Windows.Media.SpeechSynthesis, ContentType = WindowsRuntime]
$null = [Windows.Storage.Streams.DataReader, Windows.Storage.Streams, ContentType = WindowsRuntime]
$utf8 = New-Object System.Text.UTF8Encoding($false)

if ($List) {
    $lines = [Windows.Media.SpeechSynthesis.SpeechSynthesizer]::AllVoices |
        ForEach-Object { "{0}`t{1}`t{2}" -f $_.DisplayName, $_.Gender, $_.Language }
    [IO.File]::WriteAllLines($Out, [string[]]$lines, $utf8)
    exit 0
}

# Wait for an IAsyncOperation to complete
$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
    $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
function Await($op, [Type]$t) {
    $task = $asTask.MakeGenericMethod($t).Invoke($null, @($op))
    $task.Wait(-1) | Out-Null
    $task.Result
}

$text = [IO.File]::ReadAllText($TextFile, $utf8)
$all = [Windows.Media.SpeechSynthesis.SpeechSynthesizer]::AllVoices
$v = $all | Where-Object { $_.DisplayName -eq $Voice } | Select-Object -First 1
if (-not $v) { $v = $all | Where-Object { $_.DisplayName -like "*$Voice*" } | Select-Object -First 1 }
if (-not $v) { [Console]::Error.WriteLine("Voice not found: $Voice"); exit 2 }

$s = New-Object Windows.Media.SpeechSynthesis.SpeechSynthesizer
$s.Voice = $v
$s.Options.IncludeWordBoundaryMetadata = $true
$stream = Await ($s.SynthesizeTextToStreamAsync($text)) ([Windows.Media.SpeechSynthesis.SpeechSynthesisStream])

$reader = New-Object Windows.Storage.Streams.DataReader($stream.GetInputStreamAt(0))
$n = [uint32]$stream.Size
$null = Await ($reader.LoadAsync($n)) ([uint32])
$bytes = New-Object byte[] $n
$reader.ReadBytes($bytes)
[IO.File]::WriteAllBytes($Out, $bytes)

$inv = [Globalization.CultureInfo]::InvariantCulture
$lines = @()
foreach ($track in $stream.TimedMetadataTracks) {
    foreach ($cue in $track.Cues) {
        $lines += "{0}`t{1}" -f $cue.StartPositionInInput, $cue.StartTime.TotalSeconds.ToString($inv)
    }
}
[IO.File]::WriteAllLines($Cues, [string[]]$lines, $utf8)
exit 0
