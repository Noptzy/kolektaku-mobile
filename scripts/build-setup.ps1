param(
    [string]$Version = "",
    [string]$Output = "",
    [switch]$SkipBuild
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$app = Join-Path $root "app"
$source = Join-Path $app "windows\installer"
$icon = Join-Path $app "windows\runner\resources\app_icon.ico"
$manifest = Join-Path $source "installer.manifest"
$csc = Join-Path $env:WINDIR "Microsoft.NET\Framework64\v4.0.30319\csc.exe"
$runtime = @("msvcp140.dll", "vcruntime140.dll", "vcruntime140_1.dll")

if ($Version -eq "") {
    if ((Get-Content (Join-Path $app "pubspec.yaml") -Raw) -notmatch "(?m)^version:\s*(\d+\.\d+\.\d+)") {
        Write-Error "versi tidak ditemukan di pubspec.yaml"
        exit 1
    }
    $Version = $Matches[1]
}
if ($Output -eq "") { $Output = Join-Path $root "dist\kolektaku-$Version-setup.exe" }

if (-not $SkipBuild) {
    Push-Location $app
    try { flutter build windows --release } finally { Pop-Location }
    if ($LASTEXITCODE -ne 0) {
        Write-Error "build Windows gagal (exit code $LASTEXITCODE)"
        exit 1
    }
}

$release = Join-Path $app "build\windows\x64\runner\Release"
if (-not (Test-Path -LiteralPath (Join-Path $release "kolektaku.exe"))) {
    Write-Error "kolektaku.exe tidak ditemukan di $release"
    exit 1
}
$studio = & (Join-Path ${env:ProgramFiles(x86)} "Microsoft Visual Studio\Installer\vswhere.exe") -products * -property installationPath
$redist = $studio |
    ForEach-Object { Join-Path $_ "VC\Redist\MSVC" } |
    Where-Object { Test-Path -LiteralPath $_ } |
    ForEach-Object { Get-ChildItem (Join-Path $_ "*\x64\Microsoft.VC*.CRT") -Directory } |
    Sort-Object FullName |
    Select-Object -Last 1
if (-not $redist) {
    Write-Error "komponen Visual C++ tidak ditemukan; pasang Visual Studio Build Tools untuk C++"
    exit 1
}

$work = Join-Path ([IO.Path]::GetTempPath()) "kolektaku-setup-$([guid]::NewGuid().ToString('N'))"
$content = Join-Path $work "isi"
New-Item -ItemType Directory -Path $content | Out-Null
try {
    Copy-Item -Path (Join-Path $release "*") -Destination $content -Recurse -Exclude "*.pdb", "*.lib", "*.exp", "zlib.dll"
    foreach ($name in $runtime) { Copy-Item -LiteralPath (Join-Path $redist.FullName $name) -Destination $content }

    $info = Join-Path $work "Info.cs"
    Set-Content -LiteralPath $info -Encoding UTF8 -Value @"
using System.Reflection;
[assembly: AssemblyTitle("Kolektaku")]
[assembly: AssemblyProduct("Kolektaku")]
[assembly: AssemblyCompany("Noptzy")]
[assembly: AssemblyVersion("$Version.0")]
"@
    $shared = @(
        "/nologo", "/target:winexe", "/platform:x64", "/optimize+", "/codepage:65001",
        "/win32icon:$icon", "/win32manifest:$manifest", "/r:Microsoft.CSharp.dll",
        "/r:System.IO.Compression.dll", "/r:System.IO.Compression.FileSystem.dll",
        "/r:System.Windows.Forms.dll", "/r:System.Drawing.dll"
    )
    $common = @($info, (Join-Path $source "Common.cs"))
    & $csc @shared "/out:$(Join-Path $content 'Copot Kolektaku.exe')" @common (Join-Path $source "Uninstall.cs")
    if ($LASTEXITCODE -ne 0) { Write-Error "pencopot gagal dirakit"; exit 1 }

    $zip = Join-Path $work "isi.zip"
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::CreateFromDirectory($content, $zip, [IO.Compression.CompressionLevel]::Optimal, $false)

    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Output) | Out-Null
    & $csc @shared "/out:$Output" "/resource:$zip,isi.zip" @common (Join-Path $source "Progress.cs") (Join-Path $source "Setup.cs")
    if ($LASTEXITCODE -ne 0) { Write-Error "pemasang gagal dirakit"; exit 1 }
}
finally {
    Remove-Item -Recurse -Force -LiteralPath $work
}
Write-Output "$Output  $((Get-Item -LiteralPath $Output).Length) byte"
