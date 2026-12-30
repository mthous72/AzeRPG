<#
.SYNOPSIS
Runs AzeRPG's checks and release builds on this computer, in place of GitHub Actions (#250).

.DESCRIPTION
With no switches, runs the quality gate in client/: flutter pub get, dart format,
flutter analyze and flutter test. The tests run with APPDATA and XDG_DATA_HOME pointed at a
stand-in folder holding decoys of the data earlier builds kept, and the step fails if a test
moved or changed one (#391). This is what the `quality` workflow ran on every pull request.

Only one quality gate runs at a time on a computer (#645): several at once slow the tests
that use a real SQLite database until they time out. Before flutter pub get, the gate takes
a lock shared by every clone and worktree on the computer. While another gate holds it, the
gate says which folder that gate runs in and when it started, every minute, and waits.
-NoWait fails at once instead. The lock is held until the script ends, also on a failure or
Ctrl+C; -Release builds hold it too, with or without -SkipQuality. The pre-push hook's skip
for a tree that already passed comes first, so it does not wait.

A gate that passes on a clean checkout records the commit's tree, keeping the last few, so
the pre-push hook can skip a tree that already passed (#592). Untracked files that are not
ignored by .gitignore count as changes: the gate still runs, but records nothing, since the
files it tested are not all committed. The hook (-FromHook) passes the commits being pushed
(-PushedCommits). The gate is skipped when every one of their trees passed. A pushed commit
whose tree matches the checkout's HEAD runs the gate here. Any other pushed commit that has
not passed makes the push fail: the gate cannot test it from this checkout, so check out
that branch and run the gate there, or push from it.

-Release also builds the release apps from a commit (HEAD by default). The builds run in a
separate worktree (-BuildRoot), so this checkout is not touched and uncommitted changes are
not built:

  - Windows: flutter build windows --release, with the Visual C++ runtime DLLs copied into
    the release folder, then the desktop integration tests. The folder is zipped, and
    tools/windows_installer.iss builds an installer from it with Inno Setup 6. The installer
    is skipped when Inno Setup is not found, unless -RequireInstaller is set.
  - Android: flutter build apk --release --split-per-abi (for direct installs; the arm64 APK
    keeps the plain name), signed with the release key, which must exist (see
    docs/operations/android-release.md). It gets a version code that rises with every
    build: the UTC build time as yyDDDHHmm, or -BuildNumber.
  - Linux: flutter build linux --release, inside WSL. Skipped when WSL cannot start, unless
    -RequireLinux is set.

-SkipIntegrationTests, with -Release, leaves the Windows integration tests out and goes on to
Android and Linux. It is for a computer whose security software blocks their build (#1019). The
summary lists them as skipped, not passed, and the release notes must list them under
"Not tested" (see docs/operations/release-and-rollback.md).

-Play builds the app bundle for Google Play instead, and nothing else (#251). It leaves out
Explicit mode, the update check, the releases link and the models sold as unfiltered, runs the
tests that apply to such a build, and searches the finished bundle: one that holds any of it
fails and is not kept. The bundle is named azerpg-play-<commit>.aab. -Release makes no bundle,
so a build with Explicit mode cannot be uploaded by mistake.

Release builds play through OpenRouter (provider mode `direct`, #323). -ProviderMode offline
builds the offline test build instead, whose turns are placeholder text; its files are named
with `-offline`. A build made without the AZERPG_PROVIDER_MODE define is direct in release and
offline in debug (#438); this script still passes the define, so -ProviderMode is honoured and
older refs (such as release/pilot) build as asked. The Windows integration tests are pinned
to offline mode.

Each build is copied to <BuildRoot>\artifacts with the commit's short hash in its name.
Earlier builds are kept there, so the previous release is always at hand for a rollback.

.EXAMPLE
pwsh tools/check.ps1
Runs the quality gate.

.EXAMPLE
pwsh tools/check.ps1 -NoWait
Runs the quality gate, or fails at once if another gate is running on this computer.

.EXAMPLE
pwsh tools/check.ps1 -Release
Runs the quality gate, then builds Windows, Android and Linux from HEAD.

.EXAMPLE
pwsh tools/check.ps1 -Release -SkipIntegrationTests
Builds the release apps while the Windows integration tests are blocked (#1019).

.EXAMPLE
pwsh tools/check.ps1 -Release -SkipQuality -Ref v0.3.0
Builds the release apps from a tag without running the quality gate.

.EXAMPLE
pwsh tools/check.ps1 -Release -Ref origin/release/pilot -BuildNumber 263441531
Builds the pilot branch with a chosen Android version code.

.EXAMPLE
pwsh tools/check.ps1 -Play
Runs the quality gate, then builds and checks the Google Play bundle from HEAD.
#>
[CmdletBinding()]
param(
    [switch]$Release,
    # Builds the Google Play bundle, instead of the -Release apps (#251).
    [switch]$Play,
    [switch]$SkipQuality,
    # With -Release: leaves the Windows integration tests out, for while they are blocked (#1019).
    [switch]$SkipIntegrationTests,
    [string]$Ref = 'HEAD',
    [string]$BuildRoot = 'C:\azerpg-build',
    [string]$WslDistro = '',
    [switch]$RequireLinux,
    [ValidateSet('direct', 'offline')]
    [string]$ProviderMode = 'direct',
    # ISCC.exe; found on the PATH or in Inno Setup 6's install folders when not given.
    [string]$InnoSetup = '',
    [switch]$RequireInstaller,
    # Android version code. Defaults to the UTC build time as yyDDDHHmm, so every build is
    # higher than the last, also when an older ref is rebuilt for a rollback (#251).
    [ValidateRange(1, 2100000000)]
    [int]$BuildNumber = 0,
    # The release channel the build checks for updates on: the tag prefix of its releases
    # (#774). Empty turns the update check off. -Play always builds without it.
    [string]$UpdateChannel = 'main-pre',
    # Set by the pre-push hook: skips the gate when every pushed commit's tree already
    # passed it (#592).
    [switch]$FromHook,
    # With -FromHook: the commits being pushed, as SHAs separated by commas or spaces.
    # HEAD when not given.
    [string[]]$PushedCommits = @(),
    # Fails at once, instead of waiting, while another gate runs on this computer (#645).
    [switch]$NoWait
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
# A git hook runs with GIT_DIR and friends set, which would point git at the wrong folder.
foreach ($name in 'GIT_DIR', 'GIT_WORK_TREE', 'GIT_INDEX_FILE', 'GIT_PREFIX') {
    Remove-Item "Env:$name" -ErrorAction SilentlyContinue
}
if ($Play -and $Release) { throw 'Pass -Play or -Release, not both: they build different apps.' }
if ($SkipIntegrationTests -and -not $Release) { throw '-SkipIntegrationTests goes with -Release, the only build that runs them.' }
if ($Play -and $ProviderMode -ne 'direct') { throw '-Play builds the app players get, so it needs -ProviderMode direct.' }
$repo = (git -C $PSScriptRoot rev-parse --show-toplevel).Trim()
$results = [System.Collections.Generic.List[object]]::new()
$script:failed = $false

function Invoke-Native {
    $exe = $args[0]
    $rest = @($args | Select-Object -Skip 1)
    # To the console, so a step's return value is only its note.
    & $exe @rest | Out-Host
    if ($LASTEXITCODE -ne 0) {
        throw "'$exe $($rest -join ' ')' exited with code $LASTEXITCODE"
    }
}

function Add-Result([string]$Name, [string]$Status, [double]$Seconds, [string]$Note) {
    $results.Add([pscustomobject]@{
            Step    = $Name
            Result  = $Status
            Seconds = [int][math]::Round($Seconds)
            Note    = $Note
        })
}

# Runs one step. After a failure the remaining steps are listed as not run.
function Invoke-Step([string]$Name, [scriptblock]$Body) {
    if ($script:failed) {
        Add-Result $Name 'not run' 0 'an earlier step failed'
        return
    }
    Write-Host "`n==> $Name" -ForegroundColor Cyan
    $watch = [Diagnostics.Stopwatch]::StartNew()
    try {
        $note = & $Body
        Add-Result $Name 'pass' $watch.Elapsed.TotalSeconds "$note"
    }
    catch {
        Write-Host $_ -ForegroundColor Red
        $script:failed = $true
        Add-Result $Name 'FAIL' $watch.Elapsed.TotalSeconds "$_"
    }
}

function Write-Summary {
    Write-Host ''
    $results | Format-Table -AutoSize -Wrap | Out-String | Write-Host
    if ($script:failed) {
        Write-Host 'Checks failed.' -ForegroundColor Red
    }
    else {
        Write-Host 'Checks passed.' -ForegroundColor Green
    }
}

# Untracked files count too (#592): a file the code needs but that is not committed would let
# the gate pass a tree that breaks once pushed. Files ignored by .gitignore do not count.
function Test-CleanTree {
    -not (git -C $repo status --porcelain --untracked-files=normal)
}

# Only one gate runs at a time on this computer (#645). A named mutex is shared by every
# folder, and Windows releases it when its process ends, also when the process is killed.
# The file only tells a waiting gate who holds the lock; the mutex decides.
$lockName = 'Global\AzeRPG-quality-gate'
$lockHolderFile = Join-Path ([IO.Path]::GetTempPath()) 'azerpg-quality-gate-holder.json'

function Get-GateLockHolder {
    try {
        $holder = Get-Content $lockHolderFile -Raw -ErrorAction Stop | ConvertFrom-Json
        "started $($holder.Started), in $($holder.Folder), process $($holder.Pid)"
    }
    catch {
        'its folder is not known'
    }
}

# Takes the lock, waiting for it unless -NoWait is set, and returns the held mutex.
# A mutex belongs to the thread that took it, so this runs on the script's own thread.
function Enter-GateLock {
    $mutex = [System.Threading.Mutex]::new($false, $lockName)
    $held = $false
    try {
        $next = Get-Date
        $wait = 0
        while (-not $held) {
            try {
                $held = $mutex.WaitOne($wait)
            }
            catch [System.Threading.AbandonedMutexException] {
                # The gate that held it was killed; the lock is now ours.
                $held = $true
            }
            if ($held) { break }
            if ($NoWait) {
                Write-Host "Another quality gate is running on this computer ($(Get-GateLockHolder))." -ForegroundColor Red
                Write-Host 'Run again when it has finished, or leave out -NoWait to wait for it.' -ForegroundColor Red
                exit 1
            }
            if ((Get-Date) -ge $next) {
                Write-Host "Waiting for another quality gate to finish ($(Get-GateLockHolder))..." -ForegroundColor Yellow
                $next = (Get-Date).AddMinutes(1)
            }
            # Short waits, so Ctrl+C stops a waiting gate at once.
            $wait = 500
        }
        [pscustomobject]@{
            Folder  = [IO.Path]::GetFullPath($repo)
            Started = (Get-Date).ToString('yyyy-MM-dd HH:mm')
            Pid     = $PID
        } | ConvertTo-Json | Set-Content -Path $lockHolderFile -ErrorAction SilentlyContinue
        $mutex
    }
    finally {
        if (-not $held) { $mutex.Dispose() }
    }
}

function Exit-GateLock($Mutex) {
    try {
        $holder = Get-Content $lockHolderFile -Raw -ErrorAction Stop | ConvertFrom-Json
        if ($holder.Pid -eq $PID) { Remove-Item $lockHolderFile -ErrorAction SilentlyContinue }
    }
    catch {
        # Advisory only; a missing or unreadable file does not matter.
    }
    $Mutex.ReleaseMutex()
    $Mutex.Dispose()
}

# The gate records the trees it passed, one per line and the newest last, so the pre-push
# hook can skip a tree already checked, also when pushing more than one branch (#592).
$stamp = (git -C $repo rev-parse --path-format=absolute --git-path azerpg-checks-passed).Trim()
$stampKeep = 10
$tree = (git -C $repo rev-parse 'HEAD^{tree}').Trim()

function Get-PassedTrees {
    if (-not (Test-Path $stamp)) { return @() }
    @(Get-Content $stamp | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}

function Add-PassedTree([string]$Tree) {
    $trees = @(Get-PassedTrees | Where-Object { $_ -ne $Tree }) + $Tree
    $trees = @($trees | Select-Object -Last $stampKeep)
    Set-Content -Path $stamp -Value $trees
}

if ($FromHook) {
    $passed = Get-PassedTrees
    $commits = @($PushedCommits | ForEach-Object { $_ -split '[,\s]+' } | Where-Object { $_ })
    if (-not $commits) { $commits = @('HEAD') }
    $testHead = $false
    $untested = @()
    foreach ($commit in $commits) {
        $pushedTree = git -C $repo rev-parse --verify --quiet "$commit^{tree}"
        if ($pushedTree) { $pushedTree = "$pushedTree".Trim() }
        if ($pushedTree -and $passed -contains $pushedTree) { continue }
        if ($pushedTree -eq $tree) { $testHead = $true; continue }
        $untested += $commit
    }
    if ($untested) {
        foreach ($commit in $untested) {
            $branches = @(git -C $repo branch --points-at $commit --format='%(refname:short)' 2>$null | Where-Object { $_ })
            $name = $commit.Substring(0, [Math]::Min(7, $commit.Length))
            if ($branches) { $name = "$name ($($branches -join ', '))" }
            Write-Host "pre-push: $name has not passed the quality gate, and it is not the commit checked out here, so the gate cannot test it." -ForegroundColor Red
        }
        Write-Host 'Check out that branch and run `pwsh tools/check.ps1`, then push again, or push it from its own checkout.' -ForegroundColor Red
        exit 1
    }
    if (-not $testHead) {
        Write-Host 'pre-push: the quality gate already passed for the commits being pushed.'
        exit 0
    }
    if (-not (Test-CleanTree)) {
        Write-Host 'pre-push: there are uncommitted or untracked files; the gate checks the working tree, not only what is pushed, and will not record a pass.' -ForegroundColor Yellow
    }
}

# The lock covers the whole gate and the release builds, and is let go however they end.
$gateLock = $null
if (-not $SkipQuality -or $Release) {
    $gateLock = Enter-GateLock
}
try {
    if (-not $SkipQuality) {
        Push-Location (Join-Path $repo 'client')
        try {
            Invoke-Step 'flutter pub get' { Invoke-Native flutter pub get }
            Invoke-Step 'dart format' { Invoke-Native dart format --output=none --set-exit-if-changed . }
            Invoke-Step 'flutter analyze' { Invoke-Native flutter analyze }
            Invoke-Step 'flutter test' {
                # Tests run with APPDATA and XDG_DATA_HOME pointed at a stand-in folder holding
                # decoys where builds before #369 kept their data. A test that read the real
                # folders would move a player's data; here it moves a decoy and the step fails (#391).
                $standIn = Join-Path ([IO.Path]::GetTempPath()) "azerpg-check-appdata-$([guid]::NewGuid().ToString('N'))"
                $decoys = 'com.example\AzeRPG\azerpg.sqlite3', 'com.example\AzeRPG\flutter_secure_storage.dat', 'com.example\azerpg_client\azerpg.sqlite3'
                foreach ($decoy in $decoys) {
                    $file = Join-Path $standIn $decoy
                    New-Item -ItemType Directory -Force (Split-Path $file) | Out-Null
                    Set-Content -Path $file -Value "azerpg check decoy: $decoy" -NoNewline
                }
                $savedAppData = $env:APPDATA
                $savedDataHome = $env:XDG_DATA_HOME
                $savedSuppress = $env:FLUTTER_SUPPRESS_ANALYTICS
                $moved = @()
                try {
                    $env:APPDATA = $standIn
                    $env:XDG_DATA_HOME = $standIn
                    # Flutter keeps its settings and analytics state under APPDATA; the stand-in has none.
                    $env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
                    Invoke-Native flutter test --reporter failures-only
                }
                finally {
                    $env:APPDATA = $savedAppData
                    $env:XDG_DATA_HOME = $savedDataHome
                    $env:FLUTTER_SUPPRESS_ANALYTICS = $savedSuppress
                    $moved = @($decoys | Where-Object {
                            $file = Join-Path $standIn $_
                            -not (Test-Path $file) -or (Get-Content $file -Raw) -ne "azerpg check decoy: $_"
                        })
                    Remove-Item $standIn -Recurse -Force -ErrorAction SilentlyContinue
                }
                if ($moved) {
                    throw "flutter test moved or changed files in the folders earlier builds used: $($moved -join ', ') (#391)"
                }
            }
        }
        finally {
            Pop-Location
        }
        if (-not $script:failed) {
            if (Test-CleanTree) {
                Add-PassedTree $tree
            }
            else {
                Write-Host 'The gate passed, but uncommitted or untracked files were present, so the pass is not recorded for the pre-push hook.' -ForegroundColor Yellow
            }
        }
    }

    if (($Release -or $Play) -and -not $script:failed) {
        $sha = (git -C $repo rev-parse --verify "$Ref^{commit}").Trim()
        $short = $sha.Substring(0, 7)
        $modeDefine = "--dart-define=AZERPG_PROVIDER_MODE=$ProviderMode"
        # The commit, shown on the Credits and licenses screen so a pilot can report the build (#371).
        $buildDefine = "--dart-define=AZERPG_BUILD=$short"
        # The tag prefix the update check looks for newer releases under (#774).
        $channelDefine = "--dart-define=AZERPG_UPDATE_CHANNEL=$UpdateChannel"
        # Names an artifact: the commit's short hash, marked when it is the offline test build.
        $tag = if ($ProviderMode -eq 'offline') { "offline-$short" } else { $short }
        $artifacts = Join-Path $BuildRoot 'artifacts'
        $client = Join-Path $BuildRoot 'client'
        if (-not $BuildNumber) {
            $now = (Get-Date).ToUniversalTime()
            $BuildNumber = [int]('{0:yy}{1:000}{0:HHmm}' -f $now, $now.DayOfYear)
        }
        if ($Ref -eq 'HEAD' -and -not (Test-CleanTree)) {
            Write-Host "Building $short as committed; uncommitted changes are not built." -ForegroundColor Yellow
        }

        Invoke-Step "Prepare build worktree at $short" {
            if (Test-Path (Join-Path $BuildRoot '.git')) {
                Invoke-Native git -C $BuildRoot checkout --quiet --force --detach $sha
            }
            elseif (Test-Path $BuildRoot) {
                throw "$BuildRoot exists and is not a git worktree. Remove it or pass -BuildRoot."
            }
            else {
                Invoke-Native git -C $repo worktree add --quiet --detach $BuildRoot $sha
            }
            New-Item -ItemType Directory -Force $artifacts | Out-Null
            Push-Location $client
            try {
                # The repository keeps the Android project (#368); Windows is generated here.
                if (-not $Play -and -not (Test-Path 'windows')) { Invoke-Native flutter create --org io.github.mthous72 --platforms=windows . }
                # A ref from before #368 has no Android project. Its folder may still be here,
                # holding only ignored files from a later build, so look for a project file.
                if (-not (Test-Path 'android\app\build.gradle.kts')) { Invoke-Native flutter create --platforms=android . }
                # Names the app and its organization in the Windows runner (#321, #369), also in a
                # windows/ folder generated before them; safe to run again.
                if (-not $Play) { & (Join-Path $repo 'client\tool\configure_windows_runner.ps1') }
                Invoke-Native flutter pub get
            }
            finally {
                Pop-Location
            }
            $BuildRoot
        }

        # Android release builds are signed with the release key (#251). Its properties file is
        # outside every checkout; docs/operations/android-release.md says how to make it.
        Invoke-Step 'Android release key' {
            $keyProperties = $env:AZERPG_ANDROID_KEY_PROPERTIES
            if (-not $keyProperties) { $keyProperties = Join-Path $HOME '.azerpg\android-key.properties' }
            if (-not (Test-Path $keyProperties -PathType Leaf)) {
                throw "No Android release key properties at $keyProperties. See docs/operations/android-release.md."
            }
            # Named explicitly, so Gradle fails instead of falling back to the debug key.
            $env:AZERPG_ANDROID_KEY_PROPERTIES = (Resolve-Path $keyProperties).Path
            $keyProperties
        }

        Push-Location $client
        try {
            if (-not $Play) {
                $windowsRelease = Join-Path $client 'build\windows\x64\runner\Release'
                Invoke-Step 'Windows release build' {
                    # flutter_tts (#769) fetches CppWinRT with nuget while it builds, and fails late
                    # and unclearly without it. A shell opened before winget installed it lacks
                    # winget's folder on PATH, so look there too.
                    if (-not (Get-Command nuget -ErrorAction SilentlyContinue)) {
                        $links = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links'
                        if (Test-Path (Join-Path $links 'nuget.exe')) {
                            $env:PATH = "$links;$env:PATH"
                        }
                        else {
                            throw 'nuget was not found on PATH; the Windows build needs it. Install it with: winget install Microsoft.NuGet'
                        }
                    }
                    Invoke-Native flutter build windows --release $modeDefine $buildDefine $channelDefine
                    # Flutter's app needs the Visual C++ runtime; ship it beside the exe so the app
                    # starts on a PC that does not have it installed.
                    foreach ($dll in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
                        Copy-Item (Join-Path $env:WINDIR "System32\$dll") $windowsRelease -Force
                    }
                    $zip = Join-Path $artifacts "azerpg-windows-$tag.zip"
                    Compress-Archive -Path "$windowsRelease\*" -DestinationPath $zip -Force
                    $zip
                }
                $iscc = $InnoSetup
                if (-not $iscc) {
                    $iscc = @(
                        (Get-Command ISCC.exe -ErrorAction SilentlyContinue).Source
                        "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
                        "$env:ProgramFiles\Inno Setup 6\ISCC.exe"
                        "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
                    ) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
                }
                if ($iscc) {
                    Invoke-Step 'Windows installer' {
                        $version = (Select-String -Path 'pubspec.yaml' -Pattern '^version:\s*([0-9]+\.[0-9]+\.[0-9]+)').Matches[0].Groups[1].Value
                        $name = "azerpg-windows-setup-$tag"
                        Invoke-Native $iscc /Q "/DSourceDir=$windowsRelease" "/DAppVersion=$version" "/DOutputDir=$artifacts" "/DOutputName=$name" (Join-Path $PSScriptRoot 'windows_installer.iss')
                        Join-Path $artifacts "$name.exe"
                    }
                }
                else {
                    $why = 'Inno Setup 6 was not found; install it or pass -InnoSetup <path to ISCC.exe>'
                    if ($RequireInstaller) {
                        Invoke-Step 'Windows installer' { throw $why }
                    }
                    else {
                        Write-Host "`n==> Windows installer: skipped. $why." -ForegroundColor Yellow
                        Add-Result 'Windows installer' 'skip' 0 $why
                    }
                }
                if (-not $SkipIntegrationTests) {
                    Invoke-Step 'Windows integration tests' { Invoke-Native flutter test integration_test -d windows --dart-define=AZERPG_PROVIDER_MODE=offline }
                }
                elseif ($script:failed) {
                    Add-Result 'Windows integration tests' 'not run' 0 'an earlier step failed'
                }
                else {
                    $why = '-SkipIntegrationTests: not run (#1019); list them under "Not tested" in the release notes'
                    Write-Host "`n==> Windows integration tests: skipped. $why." -ForegroundColor Yellow
                    Add-Result 'Windows integration tests' 'skip' 0 $why
                }
            }
            $buildNumberArg = "--build-number=$BuildNumber"
            # After building a bundle, Flutter runs the SDK's apkanalyzer.bat, which fails when the
            # SDK path contains a space (the default under C:\Users\<First Last>\). Give Flutter the
            # SDK's short 8.3 path for the Android steps. A `flutter config --android-sdk` setting
            # takes precedence over ANDROID_HOME, so set that one to a path without spaces yourself.
            $savedAndroidHome = $env:ANDROID_HOME
            try {
                $sdk = @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, (Join-Path $env:LOCALAPPDATA 'Android\sdk')) |
                    Where-Object { $_ -and (Test-Path $_ -PathType Container) } | Select-Object -First 1
                if ($sdk -and $sdk.Contains(' ')) {
                    $shortSdk = (New-Object -ComObject Scripting.FileSystemObject).GetFolder($sdk).ShortPath
                    if ($shortSdk.Contains(' ')) {
                        Write-Host "`n==> Android SDK path has a space and no short name: $sdk. The app bundle step may fail." -ForegroundColor Yellow
                    }
                    else {
                        $env:ANDROID_HOME = $shortSdk
                    }
                }
                if ($Play) {
                    $playDefine = '--dart-define=AZERPG_EXPLICIT_MODE=false'
                    Invoke-Step 'Tests as the Google Play build' { Invoke-Native flutter test $playDefine --exclude-tags explicit-mode }
                    # Downloads the portrait check's model (#1372). Changes files in the build worktree only; its next build checks them out again.
                    Invoke-Step 'Prepare assets for Google Play' { Invoke-Native dart run tool/play_build/prepare_assets.dart }
                    Invoke-Step 'Google Play app bundle' {
                        # An earlier bundle must not be taken for this one.
                        $built = Join-Path $client 'build/app/outputs/bundle/release/app-release.aab'
                        if (Test-Path $built) { Remove-Item $built -Force }
                        Invoke-Native flutter build appbundle --release $modeDefine $buildDefine $playDefine '--dart-define=AZERPG_UPDATE_CHANNEL=' '--dart-define=AZERPG_RELEASES_URL=' $buildNumberArg
                        # Copied only once it is known to hold nothing Google Play may refuse.
                        Invoke-Native dart run tool/play_build/check_bundle.dart $built
                        $aab = Join-Path $artifacts "azerpg-play-$tag.aab"
                        Copy-Item $built $aab -Force
                        "$aab (build $BuildNumber)"
                    }
                }
                else {
                    Invoke-Step 'Android release APK' {
                        # One APK per ABI (a universal APK was 150 MB, a per-ABI one is about 24 MB). The
                        # arm64 APK, which nearly every phone needs, keeps the plain name; the others add
                        # `.<abi>`, so they are listed after it: builds before #1015 take the first
                        # .apk listed. The native libraries are compressed (build.gradle.kts).
                        Invoke-Native flutter build apk --release --split-per-abi $modeDefine $buildDefine $channelDefine $buildNumberArg
                        $apk = Join-Path $artifacts "azerpg-android-$tag.apk"
                        Copy-Item 'build\app\outputs\flutter-apk\app-arm64-v8a-release.apk' $apk -Force
                        foreach ($abi in 'armeabi-v7a', 'x86_64') {
                            Copy-Item "build\app\outputs\flutter-apk\app-$abi-release.apk" (Join-Path $artifacts "azerpg-android-$tag.$abi.apk") -Force
                        }
                        "$apk (arm64; build $BuildNumber)"
                    }
                }
            }
            finally {
                $env:ANDROID_HOME = $savedAndroidHome
            }
        }
        finally {
            Pop-Location
        }

        if (-not $Play) {
            $wslArgs = @()
            if ($WslDistro) { $wslArgs = @('-d', $WslDistro) }
            & wsl.exe @wslArgs --exec true 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0) {
                $why = 'WSL could not start the distro; run "wsl" to see why'
                if ($RequireLinux) {
                    Invoke-Step 'Linux release build' { throw $why }
                }
                else {
                    Write-Host "`n==> Linux release build: skipped. $why." -ForegroundColor Yellow
                    Add-Result 'Linux release build' 'skip' 0 $why
                }
            }
            else {
                Invoke-Step 'Linux release build (WSL)' {
                    Invoke-Native git -C $repo archive --format=tar -o (Join-Path $BuildRoot 'linux-src.tar') $sha client
                    Invoke-Native wsl.exe @wslArgs --cd $BuildRoot --exec bash -l tools/build_linux.sh linux-src.tar "artifacts/azerpg-linux-$tag.tar.gz" $ProviderMode $short $UpdateChannel
                    Join-Path $artifacts "azerpg-linux-$tag.tar.gz"
                }
            }
        }
    }
}
finally {
    if ($gateLock) { Exit-GateLock $gateLock }
}

Write-Summary
if ($script:failed) { exit 1 }
exit 0
