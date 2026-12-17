<#
.SYNOPSIS
Names the Windows app "AzeRPG" and gives it its organization in the runner that
`flutter create --platforms=windows .` generates (#321, #369).

.DESCRIPTION
Run it from client/ after generating windows/. It sets:

  - the window title, in windows/runner/main.cpp;
  - FileDescription and ProductName, in windows/runner/Runner.rc, which Task Manager and the
    file's properties show;
  - CompanyName and the company in LegalCopyright, in windows/runner/Runner.rc;
  - in windows/CMakeLists.txt, C++17 for the just_audio_windows plugin on compilers older
    than Visual Studio 2022, which crash building it as C++20 (#813).

CompanyName and ProductName also name the app's data folder,
%APPDATA%\<CompanyName>\<ProductName>, so changing either moves the player's data. The app
moves data from the earlier folders when it starts (LocalDatabase.legacySupportFolders).

The exe keeps its name, azerpg_client.exe, which the installer and the docs use. Running it
again changes nothing. It fails if the generated files no longer look as expected, so a
change in Flutter's template is noticed.
#>
[CmdletBinding()]
param([string]$Title = 'AzeRPG', [string]$Company = 'io.github.mthous72')

$ErrorActionPreference = 'Stop'
$runner = Join-Path (Get-Location) 'windows\runner'
if (-not (Test-Path $runner)) {
    throw "missing $runner : run 'flutter create --platforms=windows .' in client/ first"
}

# Replaces $Pattern's first group with $Value. Accepts a file already configured.
function Set-RunnerValue([string]$File, [string]$Pattern, [string]$Value) {
    $path = Join-Path $runner $File
    $text = [IO.File]::ReadAllText($path)
    $regex = [regex]::new($Pattern)
    if (-not $regex.IsMatch($text)) {
        throw "$File no longer matches $Pattern; Flutter's Windows template may have changed"
    }
    $updated = $regex.Replace($text, { param($m) $m.Value.Replace($m.Groups[1].Value, $Value) }, 1)
    if ($updated -ne $text) {
        [IO.File]::WriteAllText($path, $updated)
    }
}

# just_audio_windows (#813, ADR-020) builds as C++20 so it compiles under Visual Studio 2026,
# but C++20 crashes older compilers (MSVC 14.29, Visual Studio 2019 Build Tools) inside the
# Windows SDK's C++/WinRT headers (fatal error C1001). Those compilers build it as C++17, as
# its 0.2.3 release did. Appended once to the generated windows/CMakeLists.txt.
$cmakeLists = Join-Path (Split-Path $runner) 'CMakeLists.txt'
$marker = '# AzeRPG (#813): just_audio_windows'
$cmakeText = [IO.File]::ReadAllText($cmakeLists)
if (-not $cmakeText.Contains('include(flutter/generated_plugins.cmake)')) {
    throw "CMakeLists.txt no longer includes the generated plugins; Flutter's Windows template may have changed"
}
if (-not $cmakeText.Contains($marker)) {
    $override = @"

$marker builds as C++20 for Visual Studio 2026, which crashes
# older compilers (MSVC 14.29, Visual Studio 2019) in the Windows SDK's C++/WinRT headers.
# Older compilers build it as C++17, as its 0.2.3 release did.
if(TARGET just_audio_windows_plugin AND MSVC_VERSION LESS 1930)
  set_target_properties(just_audio_windows_plugin PROPERTIES CXX_STANDARD 17)
endif()
"@
    [IO.File]::WriteAllText($cmakeLists, $cmakeText.TrimEnd() + "`n" + ($override -replace "`r`n", "`n"))
}

Set-RunnerValue 'main.cpp' 'window\.Create\(L"([^"]*)"' $Title
Set-RunnerValue 'Runner.rc' 'VALUE "FileDescription", "([^"]*)"' $Title
Set-RunnerValue 'Runner.rc' 'VALUE "ProductName", "([^"]*)"' $Title
Set-RunnerValue 'Runner.rc' 'VALUE "CompanyName", "([^"]*)"' $Company
Set-RunnerValue 'Runner.rc' 'VALUE "LegalCopyright", "Copyright \(C\) \d+ (.+?)\. All rights reserved\.' $Company
Write-Host "Windows runner named '$Title' for '$Company'."
