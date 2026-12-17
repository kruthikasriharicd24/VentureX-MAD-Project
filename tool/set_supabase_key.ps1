# Stores the Supabase publishable key in the gitignored local defines file.
#
# Run from any directory:
#   .\tool\set_supabase_key.ps1
#
# The key is read with hidden input, validated, and written only to
# dart_defines.local.json (ignored by Git). It is never printed back.
param(
    [string]$Key
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$path = Join-Path $root 'dart_defines.local.json'

if (-not (Test-Path $path)) {
    throw "Missing $path. Restore it from dart_defines.example.json first."
}

if ([string]::IsNullOrWhiteSpace($Key)) {
    $secure = Read-Host -AsSecureString 'Paste the Supabase publishable key (input hidden)'
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try {
        $Key = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
    }
    finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
}

$Key = $Key.Trim()
if ([string]::IsNullOrWhiteSpace($Key)) {
    throw 'No key entered.'
}
if ($Key.StartsWith('sb_secret_') -or $Key.Contains('service_role')) {
    throw 'Refusing a secret/service_role key. Use the publishable (or legacy anon) key.'
}
if (-not ($Key.StartsWith('sb_publishable_') -or $Key.StartsWith('eyJ'))) {
    throw 'That does not look like a publishable (sb_publishable_) or legacy anon (eyJ...) key.'
}

$json = Get-Content $path -Raw | ConvertFrom-Json
if ([string]::IsNullOrWhiteSpace($json.SUPABASE_URL)) {
    throw "SUPABASE_URL is empty in $path; restore it before adding the key."
}
$json.SUPABASE_ANON_KEY = $Key

$text = $json | ConvertTo-Json
[IO.File]::WriteAllText(
    $path,
    $text + [Environment]::NewLine,
    (New-Object System.Text.UTF8Encoding($false))
)

Write-Host "Saved the publishable key to $path (gitignored; not committed)."
Write-Host 'Launch with: flutter run --dart-define-from-file=dart_defines.local.json'
