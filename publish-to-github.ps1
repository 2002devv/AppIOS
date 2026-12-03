param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^https://github\.com/[^/]+/[^/]+(?:\.git)?/?$')]
    [string]$RepositoryUrl
)

$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot

function Invoke-Git {
    param([string[]]$GitArgs)
    & git @GitArgs
    if ($LASTEXITCODE -ne 0) {
        throw "Git command failed: git $($GitArgs -join ' ')"
    }
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw 'Git is not installed or is not in PATH. Install Git for Windows, reopen PowerShell, then run this script again.'
}

if (-not (Test-Path '.github/workflows/ios-ipa.yml')) {
    throw 'Workflow file is missing. Run this script from the extracted KirKingDom-iOS-Project folder.'
}
if (-not (Test-Path 'project.yml')) {
    throw 'project.yml is missing. The project folder is incomplete.'
}

Write-Host "Using project folder: $PSScriptRoot" -ForegroundColor Cyan
Write-Host "Git version:" -NoNewline
Invoke-Git -GitArgs @('--version')

# Set a local commit identity only when Git has no identity configured.
$name = (& git config --get user.name 2>$null)
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($name)) {
    $name = Read-Host 'Enter the name to show on your Git commits'
    if ([string]::IsNullOrWhiteSpace($name)) { throw 'Git user.name cannot be empty.' }
    Invoke-Git -GitArgs @('config', 'user.name', $name)
}
$email = (& git config --get user.email 2>$null)
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($email)) {
    $email = Read-Host 'Enter the email to show on your Git commits'
    if ([string]::IsNullOrWhiteSpace($email)) { throw 'Git user.email cannot be empty.' }
    Invoke-Git -GitArgs @('config', 'user.email', $email)
}

if (-not (Test-Path '.git')) {
    Invoke-Git -GitArgs @('init')
}
Invoke-Git -GitArgs @('add', '--all')
Invoke-Git -GitArgs @('commit', '-m', 'Initial KirKingDom iOS project')
Invoke-Git -GitArgs @('branch', '-M', 'main')

$existingOrigin = (& git remote get-url origin 2>$null)
if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($existingOrigin)) {
    Invoke-Git -GitArgs @('remote', 'set-url', 'origin', $RepositoryUrl)
} else {
    Invoke-Git -GitArgs @('remote', 'add', 'origin', $RepositoryUrl)
}

Write-Host ''
Write-Host 'Pushing source to GitHub...' -ForegroundColor Cyan
Invoke-Git -GitArgs @('push', '-u', 'origin', 'main')
Write-Host ''
Write-Host 'Upload completed. Open your GitHub repository and select Actions.' -ForegroundColor Green
