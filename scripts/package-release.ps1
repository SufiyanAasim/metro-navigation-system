# PowerShell script to package the release binaries into a ZIP file.
# Usage: .\scripts\package-release.ps1 -Version "1.0.0"

param (
    [string]$Version = "1.1.5"
)

$ErrorActionPreference = "Stop"

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$projectDir = Join-Path $repoRoot "src\MetroApp"
$projectFile = Join-Path $projectDir "Metro App.csproj"

Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "Packaging Metro Navigation System v$Version..." -ForegroundColor Cyan
Write-Host "=============================================" -ForegroundColor Cyan

# 1. Build the application in Release mode
Write-Host "Building project in Release mode..." -ForegroundColor Blue
dotnet build "$projectFile" -c Release

$releaseBinDir = Join-Path $projectDir "bin\Release"
$exePath = Join-Path $releaseBinDir "Metro Navigation System.exe"

if (-not (Test-Path $exePath)) {
    throw "Build failed: Executable not found at $exePath"
}

# 2. Setup Staging Directory
$stageDir = Join-Path $repoRoot "temp_release_stage"
if (Test-Path $stageDir) {
    Write-Host "Cleaning up old staging directory..." -ForegroundColor Yellow
    Remove-Item $stageDir -Recurse -Force
}
New-Item -ItemType Directory -Path $stageDir | Out-Null

# 3. Copy Files
Write-Host "Copying files to staging directory..." -ForegroundColor Blue
$filesToCopy = @(
    "$releaseBinDir\Metro Navigation System.exe",
    "$releaseBinDir\Metro Navigation System.exe.config"
)
# Include every DLL from the build output, the app needs all of them at runtime
$filesToCopy += (Get-ChildItem -Path $releaseBinDir -Filter "*.dll").FullName

foreach ($file in $filesToCopy) {
    if (Test-Path $file) {
        Copy-Item -Path $file -Destination $stageDir
    } else {
        Write-Warning "Required file $file not found!"
    }
}

# Copy optional root documentation
$docs = @("LICENSE", "README.md", "CHANGELOG.md")
foreach ($doc in $docs) {
    $docPath = Join-Path $repoRoot $doc
    if (Test-Path $docPath) {
        Copy-Item -Path $docPath -Destination $stageDir
    }
}

# 4. Create ZIP archive
$zipName = "MetroNavigationSystem-v$Version.zip"
$zipPath = Join-Path $repoRoot $zipName

if (Test-Path $zipPath) {
    Write-Host "Removing existing ZIP package..." -ForegroundColor Yellow
    Remove-Item $zipPath -Force
}

Write-Host "Compressing archive to $zipName..." -ForegroundColor Blue
Compress-Archive -Path "$stageDir\*" -DestinationPath $zipPath -Force

# 5. Clean up Staging Directory
Write-Host "Cleaning up staging directory..." -ForegroundColor Blue
Remove-Item $stageDir -Recurse -Force

Write-Host "=============================================" -ForegroundColor Green
Write-Host "Release package successfully created at:" -ForegroundColor Green
Write-Host "  $zipPath" -ForegroundColor Green
Write-Host "=============================================" -ForegroundColor Green
