param(
    [Parameter(Mandatory = $true)]
    [string]$PromptFile,

    [string]$WorkDir = '',

    [string]$Model = 'gpt-6.3-astra',

    [ValidateSet('low', 'medium', 'high', 'xhigh', 'ultra')]
    [string]$Effort = 'ultra',

    [string]$SessionId = '',
    [switch]$Subagents,
    [string]$OutputFile = '',
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $PromptFile)) {
    throw "PromptFile not found: $PromptFile"
}
if (-not $WorkDir) {
    $WorkDir = (Get-Location).Path
}
if (-not (Test-Path $WorkDir)) {
    throw "WorkDir not found: $WorkDir"
}

function Find-CodexExe {
    $extRoot = Join-Path $env:USERPROFILE '.vscode\extensions'
    if (Test-Path $extRoot) {
        $candidates = Get-ChildItem -Path $extRoot -Directory -Filter 'openai.chatgpt-*' -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending |
            ForEach-Object { Join-Path $_.FullName 'bin\windows-x86_64\codex.exe' } |
            Where-Object { Test-Path $_ }
        if ($candidates) {
            return ($candidates | Select-Object -First 1)
        }
    }
    foreach ($name in @('codex.exe', 'codex')) {
        $cmd = Get-Command $name -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }
    return $null
}

$codexExe = Find-CodexExe
if (-not $codexExe) {
    throw 'Could not locate codex executable in VS Code extensions or PATH.'
}

if (-not $OutputFile) {
    $ts = Get-Date -Format 'yyyyMMdd_HHmmss'
    $OutputFile = Join-Path $env:TEMP "codex_last_message_$ts.md"
}

$resolvedWorkDir = (Resolve-Path $WorkDir).Path
$codexArgs = @('exec')

if ($SessionId) {
    $codexArgs += 'resume'
    if ($SessionId -eq 'last') {
        $codexArgs += '--last'
    } else {
        $codexArgs += $SessionId
    }
    $codexArgs += @('-m', $Model, '--effort', $Effort, '-o', $OutputFile, '-')
} else {
    $codexArgs += @('-m', $Model, '--effort', $Effort)
    if ($Subagents) { $codexArgs += '--subagents' }
    $codexArgs += @('-C', $resolvedWorkDir, '-o', $OutputFile, '-')
}

$promptText = (Get-Content -Path (Resolve-Path $PromptFile).Path -Raw -Encoding UTF8) -replace "`r`n", "`n"

if ($DryRun) {
    Write-Output "[DryRun] codex       : $codexExe"
    Write-Output "[DryRun] WorkDir     : $resolvedWorkDir"
    Write-Output "[DryRun] Args        : $($codexArgs -join ' ')"
    Write-Output "[DryRun] Prompt bytes: $([System.Text.Encoding]::UTF8.GetByteCount($promptText))"
    Write-Output "[DryRun] OutputFile  : $OutputFile"
    exit 0
}

Push-Location $resolvedWorkDir
try {
    $promptText | & $codexExe @codexArgs
    $rc = $LASTEXITCODE
    Write-Output "Last message saved to: $OutputFile"
    exit $rc
} finally {
    Pop-Location
}
