param(
    [ValidateSet('all', 'antigravity', 'codex', 'claude', 'cursor', 'project')]
    [string]$Target = 'all',
    [string]$ProjectPath = '',
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$SourceSkills = Join-Path $RepoRoot 'skills'

if (-not (Test-Path $SourceSkills)) {
    throw "Skills directory not found: $SourceSkills"
}

$SkillDirs = Get-ChildItem -Path $SourceSkills -Directory
$DestRoots = @()

switch ($Target) {
    'all' {
        $DestRoots += (Join-Path $env:USERPROFILE '.gemini\config\skills')
        $DestRoots += (Join-Path $env:USERPROFILE '.codex\skills')
        $DestRoots += (Join-Path $env:USERPROFILE '.claude\skills')
    }
    'antigravity' { $DestRoots += (Join-Path $env:USERPROFILE '.gemini\config\skills') }
    'codex'       { $DestRoots += (Join-Path $env:USERPROFILE '.codex\skills') }
    'claude'      { $DestRoots += (Join-Path $env:USERPROFILE '.claude\skills') }
    'cursor'      { $DestRoots += (Join-Path $env:USERPROFILE '.cursor\skills') }
    'project' {
        if (-not $ProjectPath) {
            throw 'When -Target project is used, -ProjectPath is required.'
        }
        $DestRoots += (Join-Path $ProjectPath '.agents\skills')
    }
}

foreach ($root in $DestRoots) {
    if ($DryRun) {
        Write-Output "[DryRun] Target root: $root"
    } else {
        New-Item -ItemType Directory -Path $root -Force | Out-Null
    }
    foreach ($skill in $SkillDirs) {
        $dest = Join-Path $root $skill.Name
        if ($DryRun) {
            Write-Output "  [DryRun] Copy $($skill.FullName) -> $dest"
        } else {
            if (Test-Path $dest) {
                Remove-Item -Path $dest -Recurse -Force
            }
            Copy-Item -Path $skill.FullName -Destination $dest -Recurse -Force
            Write-Output "  Installed $($skill.Name) -> $dest"
        }
    }
}

Write-Output 'Done.'
