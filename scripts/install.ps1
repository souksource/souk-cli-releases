#
# Souk CLI Installer for Windows
# Usage: iwr -useb https://raw.githubusercontent.com/souksource/souk-cli/main/scripts/install.ps1 | iex
#

$ErrorActionPreference = "Stop"

# Configuration
$GithubOrg = "souksource"
$RepoName = "souk-cli-releases"
$BinaryName = "souk-cli"
$InstallDir = "$env:LOCALAPPDATA\souk-cli"

function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    Write-Host $Message -ForegroundColor $Color
}

function Test-CommandExists {
    param([string]$Command)
    $null -ne (Get-Command $Command -ErrorAction SilentlyContinue)
}

function Get-Architecture {
    $arch = [System.Environment]::Is64BitOperatingSystem
    if ($arch) {
        return "amd64"
    } else {
        Write-ColorOutput "Error: 32-bit Windows is not supported" -Color Red
        exit 1
    }
}

function Test-Prerequisites {
    Write-ColorOutput "Checking prerequisites..." -Color Cyan
    
    # Check for Docker
    if (Test-CommandExists "docker") {
        Write-ColorOutput "✓ Docker is installed" -Color Green
        
        # Check if Docker is running
        try {
            docker info 2>&1 | Out-Null
            Write-ColorOutput "✓ Docker is running" -Color Green
        } catch {
            Write-ColorOutput "Warning: Docker is not running" -Color Yellow
            Write-ColorOutput "Please start Docker Desktop before using souk-cli" -Color Yellow
        }
    } else {
        Write-ColorOutput "Warning: Docker is not installed" -Color Yellow
        Write-ColorOutput "Souk CLI requires Docker to run." -Color Yellow
        Write-ColorOutput ""
        Write-ColorOutput "Install Docker Desktop: https://docs.docker.com/desktop/windows/install/" -Color White
        Write-ColorOutput ""
        
        $continue = Read-Host "Continue anyway? (y/N)"
        if ($continue -ne "y" -and $continue -ne "Y") {
            exit 1
        }
    }
}

function Get-LatestVersion {
    try {
        $response = Invoke-RestMethod -Uri "https://api.github.com/repos/$GithubOrg/$RepoName/releases/latest" -UseBasicParsing
        $version = $response.tag_name
        Write-ColorOutput "Latest version: $version" -Color Cyan
        return $version
    } catch {
        $version = "v1.0.0"
        Write-ColorOutput "Could not fetch latest version, using $version" -Color Yellow
        return $version
    }
}

function Install-SoukCli {
    param([string]$Version)
    
    $arch = Get-Architecture
    $downloadUrl = "https://github.com/$GithubOrg/$RepoName/releases/download/$Version/$BinaryName-windows-$arch.exe"
    
    Write-ColorOutput "Downloading $BinaryName from $downloadUrl..." -Color Cyan
    
    # Create install directory
    if (-not (Test-Path $InstallDir)) {
        New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    }
    
    $binaryPath = Join-Path $InstallDir "$BinaryName.exe"
    
    # Download binary
    try {
        Invoke-WebRequest -Uri $downloadUrl -OutFile $binaryPath -UseBasicParsing
        Write-ColorOutput "✓ Download complete" -Color Green
    } catch {
        Write-ColorOutput "Error: Download failed - $_" -Color Red
        exit 1
    }
    
    # Add to PATH if not already there
    $currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($currentPath -notlike "*$InstallDir*") {
        Write-ColorOutput "Adding $InstallDir to PATH..." -Color Cyan
        [Environment]::SetEnvironmentVariable(
            "Path",
            "$currentPath;$InstallDir",
            "User"
        )
        Write-ColorOutput "✓ Added to PATH" -Color Green
        
        # Update current session PATH
        $env:Path = "$env:Path;$InstallDir"
    }
    
    return $binaryPath
}

function Test-Installation {
    param([string]$BinaryPath)
    
    Write-ColorOutput ""
    if (Test-Path $BinaryPath) {
        Write-ColorOutput "✓ Installation successful!" -Color Green
        Write-ColorOutput ""
        & $BinaryPath --help
    } else {
        Write-ColorOutput "Installation may have failed. Please check manually." -Color Yellow
    }
}

function Show-NextSteps {
    Write-ColorOutput ""
    Write-ColorOutput "════════════════════════════════════════════════════════════" -Color Green
    Write-ColorOutput "  Souk CLI installed successfully!" -Color Green
    Write-ColorOutput "════════════════════════════════════════════════════════════" -Color Green
    Write-ColorOutput ""
    Write-ColorOutput "Next steps:" -Color Cyan
    Write-ColorOutput ""
    Write-ColorOutput "  1. RESTART YOUR TERMINAL (to update PATH)" -Color Yellow
    Write-ColorOutput ""
    Write-ColorOutput "  2. Configure the CLI with your GitHub token:"
    Write-ColorOutput "     souk-cli config init" -Color Yellow
    Write-ColorOutput ""
    Write-ColorOutput "  3. Run the full setup to deploy souk-reference:"
    Write-ColorOutput "     souk-cli setup" -Color Yellow
    Write-ColorOutput ""
    Write-ColorOutput "  4. Check the status of your services:"
    Write-ColorOutput "     souk-cli status" -Color Yellow
    Write-ColorOutput ""
    Write-ColorOutput "Need a GitHub token?" -Color Cyan
    Write-ColorOutput "  -> https://github.com/settings/tokens"
    Write-ColorOutput "  -> Select scope: read:packages"
    Write-ColorOutput ""
    Write-ColorOutput "Installation directory: $InstallDir" -Color Gray
    Write-ColorOutput ""
}

# Main
function Main {
    Clear-Host
    Write-ColorOutput ""
    Write-ColorOutput "╔═══════════════════════════════════════╗" -Color Green
    Write-ColorOutput "║       Souk CLI Installer              ║" -Color Green
    Write-ColorOutput "╚═══════════════════════════════════════╝" -Color Green
    Write-ColorOutput ""
    
    Test-Prerequisites
    $version = Get-LatestVersion
    $binaryPath = Install-SoukCli -Version $version
    Test-Installation -BinaryPath $binaryPath
    Show-NextSteps
}

Main
