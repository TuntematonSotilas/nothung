# Builds the Android APK from the command line (docs/technical/10-build-and-release.md).
#
#   powershell -ExecutionPolicy Bypass -File tools\build_apk.ps1           # debug APK   -> build\nothung-debug.apk
#   powershell -ExecutionPolicy Bypass -File tools\build_apk.ps1 -Release  # release APK -> build\nothung-release.apk
#
# Godot: $env:GODOT_BIN (main executable, not _console.exe), else `godot` on the PATH, else a
# Godot*.exe in a Godot folder next to the repo or in Program Files.
# Release signing: the release keystore set in the editor (.godot\export_credentials.cfg, git-ignored)
# or the environment variables GODOT_ANDROID_KEYSTORE_RELEASE_PATH / _USER / _PASSWORD.
# Passwords never go in export_presets.cfg.
param(
	[switch]$Release
)
$ErrorActionPreference = 'Stop'

$mode = if ($Release) { 'release' } else { 'debug' }
$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root 'game'

## Godot: $env:GODOT_BIN, else `godot` on the PATH, else a Godot*.exe (not _console) in a Godot folder
## next to the repo or in Program Files.
function Find-Godot {
	if ($env:GODOT_BIN) { return $env:GODOT_BIN }
	$command = Get-Command godot, godot4 -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
	if ($command) { return $command.Source }
	$folders = @((Join-Path (Split-Path -Parent $root) 'Godot'), (Join-Path $env:ProgramFiles 'Godot'))
	foreach ($folder in $folders) {
		if (-not (Test-Path $folder)) { continue }
		$exe = Get-ChildItem -Path $folder -Filter 'Godot*.exe' -File |
			Where-Object { $_.Name -notmatch '_console' } |
			Sort-Object Name -Descending | Select-Object -First 1
		if ($exe) { return $exe.FullName }
	}
	return $null
}

$godot = Find-Godot
if (-not $godot -or -not (Test-Path $godot)) {
	Write-Error ('Godot not found: set GODOT_BIN to the Godot 4.7.2 executable, e.g. ' +
		'[Environment]::SetEnvironmentVariable("GODOT_BIN", "C:\path\to\Godot_v4.7.2-stable_win64.exe", "User")')
	exit 1
}
# Godot.exe is a GUI program: piping it makes PowerShell wait for it.
$version = (& $godot --version | Out-String).Trim()
Write-Host "Godot: $godot ($version)"
if (-not $version.StartsWith('4.7.2.')) {
	Write-Warning "The project is pinned to Godot 4.7.2 (docs/adr/0001-godot-gdscript-android.md)."
}

if ($Release -and -not $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH) {
	$credentials = Join-Path $game '.godot\export_credentials.cfg'
	$hasKeystore = (Test-Path $credentials) -and (Select-String -Path $credentials -Pattern '^keystore/release="[^"]' -Quiet)
	if (-not $hasKeystore) {
		Write-Error ('No release keystore: set GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER and _PASSWORD, ' +
			'or set it in the editor (Project > Export > Android Debug > Keystore > Release).')
		exit 1
	}
}

$build = Join-Path $root 'build'
New-Item -ItemType Directory -Force $build | Out-Null
$output = Join-Path $build "nothung-$mode.apk"
if (Test-Path $output) { Remove-Item $output -Force }

Write-Host 'Importing the project...'
# Godot.exe is a GUI program: piping it makes PowerShell wait for it and set $LASTEXITCODE.
& $godot --headless --path $game --import | Out-Host
if ($LASTEXITCODE -ne 0) { Write-Error "Import failed (exit code $LASTEXITCODE)."; exit 1 }

Write-Host "Exporting the $mode APK..."
# The "Android Debug" preset is the plain APK one; --export-release builds it with the release
# template and keystore ("Android Release" is the Gradle AAB for Google Play).
& $godot --headless --path $game "--export-$mode" 'Android Debug' $output | Out-Host

if (-not (Test-Path $output)) {
	Write-Error "Export failed: $output was not created."
	exit 1
}
Write-Host "Done: $output"
