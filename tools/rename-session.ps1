<#
.SYNOPSIS
Names the current Claude Code chat, the same way /rename does.

.DESCRIPTION
Claude Code keeps a chat's title as a `custom-title` line in the chat's transcript, a
.jsonl file under ~/.claude/projects/<project>/. This appends one such line. Claude cannot
type /rename itself, so the AzeRPG development skill runs this script at the start of a
ticket instead.

The chat is found from -SessionId, or else the CLAUDE_CODE_SESSION_ID environment variable
that Claude Code sets for the commands it runs. Without either, the script stops: it never
guesses from the newest file, because another chat may be running.

The title shows after the chat list or the VS Code panel is reloaded.

.EXAMPLE
pwsh tools/rename-session.ps1 -Title "AzeRPG #784 NPC 5e checks"
#>
param(
    [Parameter(Mandatory)][string]$Title,
    [string]$SessionId = $env:CLAUDE_CODE_SESSION_ID
)

$ErrorActionPreference = 'Stop'
if (-not $SessionId) { throw 'No session id: pass -SessionId, or run this from a Claude Code command.' }
if ($SessionId -notmatch '^[0-9a-fA-F-]{36}$') { throw "Not a session id: $SessionId" }

$projects = Join-Path $HOME '.claude/projects'
$file = Get-ChildItem -Path $projects -Directory |
    ForEach-Object { Join-Path $_.FullName "$SessionId.jsonl" } |
    Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $file) { throw "No transcript for session $SessionId under $projects" }

$entry = [ordered]@{ type = 'custom-title'; customTitle = $Title; sessionId = $SessionId } |
    ConvertTo-Json -Compress

# A transcript line must start on its own line: add a newline first if the file lacks one.
$bytes = [System.IO.File]::ReadAllBytes($file)
$prefix = if ($bytes.Length -gt 0 -and $bytes[-1] -ne 10) { "`n" } else { '' }
[System.IO.File]::AppendAllText($file, $prefix + $entry + "`n", [System.Text.UTF8Encoding]::new($false))
Write-Output "Named session ${SessionId}: $Title"
