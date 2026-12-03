[CmdletBinding()]
param([switch]$CopyBase64ToClipboard)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$android = Join-Path $root 'android'
$app = Join-Path $android 'app'
$keystore = Join-Path $app 'motozone-release.jks'
$properties = Join-Path $android 'motozone-release.properties'

function Convert-SecureStringToText([Security.SecureString]$Value) {
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($Value)
    try { [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
}
function ConvertTo-PropertyValue([string]$Value) {
    $builder = [Text.StringBuilder]::new()
    foreach ($c in $Value.ToCharArray()) {
        switch ([int][char]$c) {
            92 { [void]$builder.Append('\\') }
            9 { [void]$builder.Append('\t') }
            10 { [void]$builder.Append('\n') }
            13 { [void]$builder.Append('\r') }
            32 { [void]$builder.Append('\ ') }
            35 { [void]$builder.Append('\#') }
            58 { [void]$builder.Append('\:') }
            61 { [void]$builder.Append('\=') }
            default {
                $n = [int][char]$c
                if ($n -lt 32 -or $n -gt 126) {
                    [void]$builder.AppendFormat(([string][char]92 + 'u{0:X4}'), $n)
                } else { [void]$builder.Append($c) }
            }
        }
    }
    $builder.ToString()
}
function Copy-KeystoreBase64([string]$Path) {
    $value = [Convert]::ToBase64String([IO.File]::ReadAllBytes($Path))
    Set-Clipboard -Value $value
    Write-Host 'Keystore Base64 copied to clipboard. Paste it into ANDROID_KEYSTORE_BASE64, then clear the clipboard.'
}
function Protect-File([string]$Path) {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    & icacls.exe $Path /inheritance:r /grant:r "$($identity):(F)" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not restrict access to $Path." }
}

New-Item -ItemType Directory -Path $app -Force | Out-Null
$hasKey = Test-Path -LiteralPath $keystore
$hasProps = Test-Path -LiteralPath $properties
if ($hasKey -xor $hasProps) {
    throw 'Partial Motozone signing files exist. No files were changed; inspect them before continuing.'
}
if ($hasKey -and $hasProps) {
    Write-Host 'The new Motozone signing files already exist; they were not changed.'
    if ($CopyBase64ToClipboard) { Copy-KeystoreBase64 $keystore }
    else { Write-Host 'Use -CopyBase64ToClipboard to copy the keystore Base64 without displaying it.' }
    return
}

$keytool = $null
if (-not [string]::IsNullOrWhiteSpace($env:JAVA_HOME)) {
    $candidate = Join-Path $env:JAVA_HOME 'bin\keytool.exe'
    if (Test-Path -LiteralPath $candidate) { $keytool = $candidate }
}
if (-not $keytool) {
    $found = Get-Command keytool.exe -ErrorAction SilentlyContinue
    if ($null -eq $found) { throw 'Install a JDK and set JAVA_HOME so keytool.exe is available.' }
    $keytool = $found.Source
}
$store = Convert-SecureStringToText (Read-Host 'Keystore password (minimum 6 characters)' -AsSecureString)
$store2 = Convert-SecureStringToText (Read-Host 'Confirm keystore password' -AsSecureString)
$key = Convert-SecureStringToText (Read-Host 'Key password (minimum 6 characters)' -AsSecureString)
$key2 = Convert-SecureStringToText (Read-Host 'Confirm key password' -AsSecureString)
if ($store.Length -lt 6 -or $key.Length -lt 6) { throw 'Passwords must contain at least 6 characters.' }
if ($store -cne $store2 -or $key -cne $key2) { throw 'Password confirmation did not match; nothing was created.' }
$dname = Read-Host 'Certificate owner in X.500 form (example: CN=Your Name, O=Your Organization, C=CO)'
if ([string]::IsNullOrWhiteSpace($dname)) { throw 'Certificate owner is required; nothing was created.' }

$tempKey = Join-Path $app "motozone-release.$([guid]::NewGuid().ToString('N')).tmp.jks"
$tempProps = Join-Path $android "motozone-release.$([guid]::NewGuid().ToString('N')).tmp.properties"
$env:MOTOZONE_STORE_PASSWORD = $store
$env:MOTOZONE_KEY_PASSWORD = $key
try {
    $arguments = @('-genkeypair','-noprompt','-alias','motozone','-keyalg','RSA','-keysize','2048','-validity','10000','-storetype','JKS','-keystore',$tempKey,'-dname',$dname,'-storepass:env','MOTOZONE_STORE_PASSWORD','-keypass:env','MOTOZONE_KEY_PASSWORD')
    & $keytool @arguments
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $tempKey)) { throw 'keytool failed; no existing signing file was overwritten.' }
    & $keytool -list -keystore $tempKey -storetype JKS -storepass:env MOTOZONE_STORE_PASSWORD -alias motozone *> $null
    if ($LASTEXITCODE -ne 0) { throw 'The new keystore failed validation.' }
    $lines = @(
        "storePassword=$(ConvertTo-PropertyValue $store)"
        "keyPassword=$(ConvertTo-PropertyValue $key)"
        'keyAlias=motozone'
        'storeFile=motozone-release.jks'
    )
    [IO.File]::WriteAllLines($tempProps, $lines, [Text.Encoding]::ASCII)
    Protect-File $tempKey
    Protect-File $tempProps
    if ((Test-Path -LiteralPath $keystore) -or (Test-Path -LiteralPath $properties)) { throw 'A destination appeared; existing files were left untouched.' }
    Move-Item -LiteralPath $tempKey -Destination $keystore
    Move-Item -LiteralPath $tempProps -Destination $properties
}
finally {
    Remove-Item -LiteralPath $tempKey -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $tempProps -Force -ErrorAction SilentlyContinue
    Remove-Item Env:\MOTOZONE_STORE_PASSWORD -ErrorAction SilentlyContinue
    Remove-Item Env:\MOTOZONE_KEY_PASSWORD -ErrorAction SilentlyContinue
}
Write-Host 'New signing files created. The existing upload keystore and android/key.properties were left untouched.'
Write-Host 'The properties file contains local passwords and is ignored by Git. Back it up securely.'
if ($CopyBase64ToClipboard) { Copy-KeystoreBase64 $keystore }
else { Write-Host 'Use -CopyBase64ToClipboard to copy the keystore Base64 without displaying it.' }