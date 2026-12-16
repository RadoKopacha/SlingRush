$ErrorActionPreference="Stop"
$root=$PWD.Path
$cache=New-Item -ItemType Directory -Force "$root\GodotBuild"
$base="https://github.com/godotengine/godot-builds/releases/download/4.4.1-stable"
function Get-GodotAsset($name) {
    $path=Join-Path $cache.FullName $name
    if (!(Test-Path $path)) {
        Write-Host "Downloading $name"
        curl.exe -fL --retry 2 -o "$path.part" "$base/$name"
        if ($LASTEXITCODE) {throw "Download failed for $name"}
        Move-Item "$path.part" $path
    }
    return $path
}
$checks=Get-GodotAsset "SHA512-SUMS.txt"
function Confirm-GodotAsset($filename) {
    $file=Get-GodotAsset $filename
    $digest=(Get-FileHash $file -Algorithm SHA512).Hash
    if (!(Select-String -LiteralPath $checks -Pattern ("^"+$digest+"\s+\*?"+[regex]::Escape($filename)+"$"))) {throw "Checksum failed: $filename"}
    return $file
}
$editor=Confirm-GodotAsset "Godot_v4.4.1-stable_win64.exe.zip"
Expand-Archive $editor $cache.FullName -Force
$godot=Join-Path $cache.FullName "Godot_v4.4.1-stable_win64_console.exe"
New-Item -ItemType File -Force "$cache\_sc_" | Out-Null
$dest=New-Item -ItemType Directory -Force "$cache\editor_data\export_templates\4.4.1.stable"
$pack=Confirm-GodotAsset "Godot_v4.4.1-stable_export_templates.tpz"
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip=[IO.Compression.ZipFile]::OpenRead($pack)
try {
    foreach ($entry in $zip.Entries) {
        if ($entry.Name -like "windows_*x86_64*.exe") {
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,(Join-Path $dest.FullName $entry.Name),$true)
        }
    }
} finally {$zip.Dispose()}
& $godot --headless --path "$root\Rush" --import
if ($LASTEXITCODE) {throw "Godot import failed"}
& $godot --headless --path "$root\Rush" --export-release "Windows Desktop" "$root\SlingRush.exe"
if ($LASTEXITCODE -or !(Test-Path "$root\SlingRush.exe")) {throw "Export failed"}
Write-Host "Built $root\SlingRush.exe"
