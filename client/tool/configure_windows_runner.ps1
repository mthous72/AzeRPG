<#
.SYNOPSIS
Names the Windows app "AzeRPG" and gives it its organization in the runner that
`flutter create --platforms=windows .` generates (#321, #369).

.DESCRIPTION
Run it from client/ after generating windows/. It sets:

  - the window title, in windows/runner/main.cpp;
  - FileDescription and ProductName, in windows/runner/Runner.rc, which Task Manager and the
    file's properties show;
  - CompanyName and the company in LegalCopyright, in windows/runner/Runner.rc.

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

Set-RunnerValue 'main.cpp' 'window\.Create\(L"([^"]*)"' $Title
Set-RunnerValue 'Runner.rc' 'VALUE "FileDescription", "([^"]*)"' $Title
Set-RunnerValue 'Runner.rc' 'VALUE "ProductName", "([^"]*)"' $Title
Set-RunnerValue 'Runner.rc' 'VALUE "CompanyName", "([^"]*)"' $Company
Set-RunnerValue 'Runner.rc' 'VALUE "LegalCopyright", "Copyright \(C\) \d+ (.+?)\. All rights reserved\.' $Company
Write-Host "Windows runner named '$Title' for '$Company'."
