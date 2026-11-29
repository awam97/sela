# Creates the Google Play upload key for the Sela app (run once, on your own PC).
# Usage: right-click > "Run with PowerShell", or: powershell -ExecutionPolicy Bypass -File Create_Play_Upload_Key.ps1
# KEEP the .jks file and the password safe (e.g. in a password manager). Never commit them to git.

$ErrorActionPreference = "Stop"
$alias = "upload"
$outDir = Join-Path $env:USERPROFILE "sela-play-key"
$jks = Join-Path $outDir "sela-upload-keystore.jks"
$b64 = Join-Path $outDir "ANDROID_KEYSTORE_BASE64.txt"

# Find keytool: PATH, JAVA_HOME, or the Java that ships with Android Studio.
$keytool = (Get-Command keytool -ErrorAction SilentlyContinue).Source
if (-not $keytool) {
    $candidates = @()
    if ($env:JAVA_HOME) { $candidates += Join-Path $env:JAVA_HOME "bin\keytool.exe" }
    $candidates += "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
    $candidates += "C:\Program Files\Android\Android Studio\jre\bin\keytool.exe"
    $keytool = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
}
if (-not $keytool) {
    Write-Host "keytool not found. Install Android Studio or a Java JDK 17, then run this again." -ForegroundColor Red
    exit 1
}
if (Test-Path $jks) {
    Write-Host "A key already exists at $jks - not overwriting it." -ForegroundColor Yellow
    exit 1
}
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$sec = Read-Host "Choose a password for the key (min 6 characters)" -AsSecureString
$pass = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))

& $keytool -genkeypair -v -keystore $jks -storetype JKS -alias $alias -keyalg RSA -keysize 2048 -validity 10000 `
    -storepass $pass -keypass $pass -dname "CN=Sela Plus, O=Sela Plus, C=LY"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

[Convert]::ToBase64String([IO.File]::ReadAllBytes($jks)) | Set-Content -NoNewline $b64

Write-Host ""
Write-Host "Done. Key file: $jks" -ForegroundColor Green
Write-Host "Now add these 4 secrets on GitHub (repo Settings > Secrets and variables > Actions > New repository secret):"
Write-Host "  ANDROID_KEYSTORE_BASE64   = the whole content of $b64"
Write-Host "  ANDROID_KEYSTORE_PASSWORD = the password you just chose"
Write-Host "  ANDROID_KEY_PASSWORD      = the same password"
Write-Host "  ANDROID_KEY_ALIAS         = $alias"
Write-Host "Then delete the .txt file. Keep the .jks and the password in a safe place."
