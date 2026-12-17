<#
Checks that the on-device Kokoro voice (#898) can still be downloaded: every file in
client/lib/services/speech/kokoro/kokoro_voice_manifest.dart is fetched from its manifest URL,
and its size and sha256 are compared with the manifest. Run it before a release, and again if
the base URL or a file ever changes. Nothing is uploaded or kept: the files go to a temporary
folder that is deleted at the end.

  pwsh tools/check_kokoro_voice.ps1

It downloads about 155 MB. Exit code 0 when every file matches, 1 otherwise.
#>
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$dir = Join-Path $repo 'client\lib\services\speech\kokoro'
$manifest = Get-Content -Raw (Join-Path $dir 'kokoro_voice_manifest.dart')
$runtime = Get-Content -Raw (Join-Path $dir 'kokoro_runtime.dart')

# File names behind KokoroFiles.<name>.
$names = @{}
foreach ($m in [regex]::Matches($runtime, "static const (\w+) = '([^']+)';")) {
    $names[$m.Groups[1].Value] = $m.Groups[2].Value
}

$commit = [regex]::Match($manifest, "_commit = '([0-9a-f]{40})'").Groups[1].Value
$base = [regex]::Match($manifest, 'baseUrl =\s*''([^'']+)''\s*''resolve/\$_commit''')
if (-not $commit -or -not $base.Success) { throw 'Could not read the base URL and commit from the manifest.' }
$baseUrl = "$($base.Groups[1].Value)resolve/$commit"

$files = @()
$pattern = "KokoroVoiceFile\(\s*(?:KokoroFiles\.(\w+)|'([^']+)')\s*,\s*(\d+)\s*,\s*'([0-9a-f]{64})'"
foreach ($m in [regex]::Matches($manifest, $pattern)) {
    $name = if ($m.Groups[1].Success) { $names[$m.Groups[1].Value] } else { $m.Groups[2].Value }
    $files += [pscustomobject]@{ Name = $name; Bytes = [int64]$m.Groups[3].Value; Sha = $m.Groups[4].Value }
}
if ($files.Count -ne 6) { throw "Expected 6 files in the manifest, found $($files.Count)." }

$tmp = Join-Path ([IO.Path]::GetTempPath()) ("azerpg-kokoro-check-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $tmp | Out-Null
$failed = $false
try {
    foreach ($f in $files) {
        $target = Join-Path $tmp $f.Name
        Write-Host ("{0,-20} {1,12:N0} bytes ... " -f $f.Name, $f.Bytes) -NoNewline
        try {
            Invoke-WebRequest -Uri "$baseUrl/$($f.Name)" -OutFile $target -UseBasicParsing
        }
        catch {
            Write-Host 'DOWNLOAD FAILED' -ForegroundColor Red
            $failed = $true
            continue
        }
        $size = (Get-Item $target).Length
        $sha = (Get-FileHash $target -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($size -ne $f.Bytes) {
            Write-Host "WRONG SIZE ($size)" -ForegroundColor Red
            $failed = $true
        }
        elseif ($sha -ne $f.Sha) {
            Write-Host "WRONG HASH ($sha)" -ForegroundColor Red
            $failed = $true
        }
        else {
            Write-Host 'ok' -ForegroundColor Green
        }
    }
}
finally {
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}
if ($failed) {
    Write-Host "`nThe Kokoro voice download does not match the manifest." -ForegroundColor Red
    exit 1
}
Write-Host "`nAll $($files.Count) files match the manifest at commit $($commit.Substring(0, 8))." -ForegroundColor Green
exit 0
