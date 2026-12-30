param(
    [Parameter(Mandatory = $true)]
    [string]$HostAlias,

    [string]$Command = '',
    [string]$ScriptFile = '',
    [string]$PythonFile = '',
    [string]$SshConfig = '',
    [string]$IdentityFile = ''
)

$ErrorActionPreference = 'Stop'

$modes = @($Command, $ScriptFile, $PythonFile) | Where-Object { $_ -ne '' }
if ($modes.Count -ne 1) {
    throw 'Specify exactly one of -Command, -ScriptFile, or -PythonFile.'
}

if (-not $SshConfig -and $env:REMOTE_SSH_CONFIG) {
    $SshConfig = $env:REMOTE_SSH_CONFIG
}
if (-not $IdentityFile -and $env:REMOTE_SSH_KEY) {
    $IdentityFile = $env:REMOTE_SSH_KEY
}

$sshArgs = @('-o', 'BatchMode=yes')
$workDir = $null

if ($SshConfig) {
    if (-not (Test-Path $SshConfig)) {
        throw "SSH config file not found: $SshConfig"
    }
    $resolvedCfg = (Resolve-Path $SshConfig).Path
    $workDir = Split-Path -Parent $resolvedCfg
    $cfgName = Split-Path -Leaf $resolvedCfg
    $sshArgs += @('-F', $cfgName)
}

if ($IdentityFile) {
    if (-not (Test-Path $IdentityFile)) {
        throw "IdentityFile not found: $IdentityFile"
    }
    $sshArgs += @(
        '-o', 'PubkeyAuthentication=yes',
        '-o', 'PreferredAuthentications=publickey',
        '-i', (Resolve-Path $IdentityFile).Path
    )
}

$sshArgs += $HostAlias

$scriptPath = $null
if ($ScriptFile) { $scriptPath = (Resolve-Path $ScriptFile).Path }
if ($PythonFile) { $scriptPath = (Resolve-Path $PythonFile).Path }

if ($workDir) { Push-Location $workDir }
try {
    if ($Command) {
        & ssh.exe @sshArgs $Command
        exit $LASTEXITCODE
    }
    $content = (Get-Content -Path $scriptPath -Raw -Encoding UTF8) -replace "`r`n", "`n"
    if ($ScriptFile) {
        $content | & ssh.exe @sshArgs 'tr -d ''\r'' | bash -s'
        exit $LASTEXITCODE
    }
    if ($PythonFile) {
        $content | & ssh.exe @sshArgs 'tr -d ''\r'' | python3 -'
        exit $LASTEXITCODE
    }
} finally {
    if ($workDir) { Pop-Location }
}
