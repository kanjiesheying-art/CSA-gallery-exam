param(
  [string]$ProcessingHome = (Join-Path $env:ProgramFiles 'Processing'),
  [switch]$MeasureFps
)
# Run with a desktop session. The sketch and test need the same P3D context.
$project = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$qa = Join-Path ([IO.Path]::GetTempPath()) ('ChordCheck-' + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $qa -ErrorAction Stop
$build = Join-Path $qa 'build'
$resources = Join-Path $ProcessingHome 'app/resources'
$cp = "$qa;$build;$resources/core/library/*"
Write-Output "Temporary build and result images in $qa"
& "$ProcessingHome/Processing.exe" cli "--sketch=$project" "--output=$build" --build | Out-Host
if ($LASTEXITCODE -ne 0) { throw 'Processing build failed' }
# Keep the snapshot test out of the visitor's own photos directory.
Copy-Item -LiteralPath (Join-Path $project 'data') -Destination $qa -Recurse -ErrorAction Stop
& "$resources/jdk/bin/javac.exe" -encoding UTF-8 -cp $cp -d $qa "$PSScriptRoot/MuseumChecks.java"
if ($LASTEXITCODE -ne 0) { throw 'Check compilation failed' }
& "$resources/jdk/bin/java.exe" -Xmx1600m '-Dchord.test=true' --enable-native-access=ALL-UNNAMED -cp $cp MuseumChecks $qa
if ($LASTEXITCODE -ne 0) { throw 'Gallery check failed' }

if ($MeasureFps) {
  & "$resources/jdk/bin/javac.exe" -encoding UTF-8 -cp $cp -d $qa "$PSScriptRoot/Timing.java"
  if ($LASTEXITCODE -ne 0) { throw 'Timing compilation failed' }
  & "$resources/jdk/bin/java.exe" -Xmx1600m '-Dchord.test=true' --enable-native-access=ALL-UNNAMED -cp $cp Timing $qa
  if ($LASTEXITCODE -ne 0) { throw 'Timing run failed' }
}
