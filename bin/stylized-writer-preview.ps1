# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at http://mozilla.org/MPL/2.0/.

param([switch]$PrepareOnly, [string]$NativeRuntime, [switch]$DesktopAcrylic)

$ErrorActionPreference = 'Stop'
$source = Split-Path -Parent $PSScriptRoot
$cache = Join-Path $source '.stylized-writer'
$runtime = Join-Path $cache 'runtime'
$publishedNative = Join-Path $cache 'native-runtime'
if (!$NativeRuntime -and (Test-Path -LiteralPath (Join-Path $publishedNative 'program\swriter.exe') -PathType Leaf)) {
    $NativeRuntime = $publishedNative
}
if ($NativeRuntime) {
    $runtime = (Resolve-Path -LiteralPath $NativeRuntime).ProviderPath
}
$writer = Join-Path $runtime 'program\swriter.exe'
$registry = Join-Path $runtime 'share\registry'
$ribbon = Join-Path $runtime 'share\config\soffice.cfg\modules\swriter\ui\notebookbar.ui'
$shortcuts = Join-Path $runtime 'share\config\soffice.cfg\modules\swriter\toolbar\notebookbarshortcuts.xml'
$iconsDirectory = Join-Path $runtime 'share\config'
$packageName = 'LibreOffice_26.8.3_Win_x86-64.msi'
$packageHash = '0e6918c273eabbdbbd800ee0dacbbf130a14c13c2e4cec861b06dd59e015bf94'
$package = Join-Path $cache $packageName
$ready = Join-Path $cache 'runtime-26.8.3.ready'

function Get-FileSha256([string]$path) {
    $sha256 = [Security.Cryptography.SHA256]::Create()
    try {
        $stream = [IO.File]::OpenRead($path)
        try {
            return [BitConverter]::ToString($sha256.ComputeHash($stream)).Replace('-', '')
        } finally {
            $stream.Dispose()
        }
    } finally {
        $sha256.Dispose()
    }
}

function Get-PreviewKey([string[]]$paths) {
    $hashes = foreach ($path in $paths) { Get-FileSha256 $path }
    $bytes = [Text.Encoding]::ASCII.GetBytes($hashes -join ' ')
    $sha256 = [Security.Cryptography.SHA256]::Create()
    try {
        return [BitConverter]::ToString($sha256.ComputeHash($bytes), 0, 12).Replace('-', '').ToLowerInvariant()
    } finally {
        $sha256.Dispose()
    }
}

New-Item -ItemType Directory -Path $cache -Force | Out-Null
$lockPath = Join-Path $cache 'setup.lock'
try {
    $setupLock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
} catch [IO.IOException] {
    throw "Could not lock the Writer preview workspace at $lockPath. If another launch is setting it up, wait for it to finish."
}

try {
    $runtimeComplete = (Test-Path -LiteralPath $writer -PathType Leaf) -and
        (Test-Path -LiteralPath $ribbon -PathType Leaf) -and
        (Test-Path -LiteralPath (Join-Path $registry 'main.xcd') -PathType Leaf)
    if ($NativeRuntime -and !$runtimeComplete) {
        throw "The native Writer build is incomplete at $runtime."
    }
    if (!$NativeRuntime -and (!$runtimeComplete -or !(Test-Path -LiteralPath $ready))) {
        if (!(Test-Path -LiteralPath $package) -or
            (Get-FileSha256 $package) -ne $packageHash) {
            $download = "$package.partial"
            $url = "https://download.documentfoundation.org/libreoffice/stable/26.8.3/win/x86_64/$packageName"
            Write-Host 'Downloading LibreOffice 26.8.3 for the Writer preview...'
            & curl.exe --fail --location --retry 2 --output $download $url
            if ($LASTEXITCODE -ne 0) {
                throw "LibreOffice download failed (curl exit code $LASTEXITCODE)."
            }
            if ((Get-FileSha256 $download) -ne $packageHash) {
                throw 'The LibreOffice download did not match the published SHA-256 checksum.'
            }
            Move-Item -LiteralPath $download -Destination $package -Force
        }

        Write-Host 'Extracting the Writer preview...'
        $log = Join-Path $cache 'extract.log'
        $arguments = '/a "{0}" /qn TARGETDIR="{1}" /l*v "{2}"' -f $package, $runtime, $log
        $extract = Start-Process msiexec.exe -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
        if ($extract.ExitCode -ne 0 -or !(Test-Path -LiteralPath $writer) -or
            !(Test-Path -LiteralPath $ribbon)) {
            throw "Windows Installer could not extract the preview (exit code $($extract.ExitCode)). See $log."
        }
        New-Item -ItemType File -Path $ready -Force | Out-Null
    }

    $writerResources = Join-Path $source 'sw\uiconfig\swriter'
    $theme = Join-Path $registry 'stylized-writer-theme.xcd'
    $resources = @{
        $ribbon = Join-Path $writerResources 'ui\notebookbar.ui'
        $shortcuts = Join-Path $writerResources 'toolbar\notebookbarshortcuts.xml'
        $theme = Join-Path $writerResources 'stylized-writer-theme.xcd'
    }
    $ribbonFields = @()
    if ($NativeRuntime) {
        foreach ($name in @('fontnamebox.ui', 'fontsizebox.ui', 'paralrspacing.ui', 'paraulspacing.ui')) {
            $target = Join-Path $runtime "share\config\soffice.cfg\svx\ui\$name"
            $resources[$target] = Join-Path $source "svx\uiconfig\ui\$name"
            $ribbonFields += $target
        }
        $zoomField = Join-Path $runtime 'share\config\soffice.cfg\modules\swriter\ui\zoombox.ui'
        $resources[$zoomField] = Join-Path $writerResources 'ui\zoombox.ui'
        $ribbonFields += $zoomField
    }
    foreach ($target in $resources.Keys) {
        $resource = $resources[$target]
        if (Test-Path -LiteralPath $target) {
            if ((Get-FileSha256 $resource) -eq (Get-FileSha256 $target)) {
                continue
            }
            $pending = "$target.new"
            Copy-Item -LiteralPath $resource -Destination $pending
            [IO.File]::Replace($pending, $target, [NullString]::Value)
        } else {
            Copy-Item -LiteralPath $resource -Destination $target
        }
    }

    $artworkDirectory = Join-Path $source 'icon-themes\breeze_svg\sw\res\writer-ribbon'
    $artwork = @(Get-ChildItem -LiteralPath $artworkDirectory -File |
        Where-Object { $_.Extension -in '.png', '.svg' } | Sort-Object Name)
    $baseIcons = Join-Path $iconsDirectory 'images_colibre_svg.zip'
    $artworkKey = Get-PreviewKey (@($baseIcons) + $artwork.FullName)
    $iconTheme = "writer_ribbon_${artworkKey}_svg"
    $icons = Join-Path $iconsDirectory "images_$iconTheme.zip"
    if (!(Test-Path -LiteralPath $icons)) {
        Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
        $pendingIcons = "$icons.new"
        Copy-Item -LiteralPath $baseIcons -Destination $pendingIcons -Force
        $archive = [IO.Compression.ZipFile]::Open($pendingIcons, [IO.Compression.ZipArchiveMode]::Update)
        try {
            foreach ($asset in $artwork) {
                $name = "sw/res/writer-ribbon/$($asset.Name)"
                $entry = $archive.GetEntry($name)
                if ($entry) { $entry.Delete() }
                [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $asset.FullName, $name) | Out-Null
            }
        } finally {
            $archive.Dispose()
        }
        Move-Item -LiteralPath $pendingIcons -Destination $icons
    }

    $modePath = Join-Path $source 'officecfg\registry\data\org\openoffice\Office\UI\ToolbarMode.xcu'
    $modeConfig = New-Object System.Xml.XmlDocument
    $modeConfig.XmlResolver = $null
    $modeConfig.LoadXml([IO.File]::ReadAllText($modePath))
    $namespaces = New-Object System.Xml.XmlNamespaceManager($modeConfig.NameTable)
    $namespaces.AddNamespace('oor', 'http://openoffice.org/2001/registry')
    $writerMode = $modeConfig.SelectSingleNode(
        '/oor:component-data/node[@oor:name="Applications"]/node[@oor:name="Writer"]/prop[@oor:name="Active"]/value',
        $namespaces
    ).InnerText

    # Apply the source default after the upstream packaged registry has been loaded.
    $escapedMode = [Security.SecurityElement]::Escape($writerMode)
    $configuration = @"
<?xml version="1.0" encoding="UTF-8"?>
<oor:data xmlns:oor="http://openoffice.org/2001/registry" xmlns:xs="http://www.w3.org/2001/XMLSchema">
  <dependency file="main"/>
  <dependency file="stylized-writer-theme"/>
  <oor:component-data oor:name="ToolbarMode" oor:package="org.openoffice.Office.UI">
    <node oor:name="Applications">
      <node oor:name="Writer">
        <prop oor:name="Active"><value>$escapedMode</value></prop>
      </node>
    </node>
  </oor:component-data>
  <oor:component-data oor:package="org.openoffice.Office" oor:name="Common">
    <node oor:name="Misc">
      <prop oor:name="SymbolStyle"><value>$iconTheme</value></prop>
    </node>
  </oor:component-data>
</oor:data>
"@
    $previewConfig = Join-Path $registry 'stylized-writer.xcd'
    if (!(Test-Path -LiteralPath $previewConfig) -or [IO.File]::ReadAllText($previewConfig) -cne $configuration) {
        $pendingConfig = "$previewConfig.new"
        [IO.File]::WriteAllText($pendingConfig, $configuration)
        if (Test-Path -LiteralPath $previewConfig) {
            [IO.File]::Replace($pendingConfig, $previewConfig, [NullString]::Value)
        } else {
            Move-Item -LiteralPath $pendingConfig -Destination $previewConfig
        }
    }

    # Writer shares a process for each profile. Give each preview revision its own
    # profile so an open preview cannot intercept a launch with newer resources.
    $revisionFiles = @($ribbon, $shortcuts, $theme, $previewConfig) + $ribbonFields
    if ($NativeRuntime) {
        foreach ($library in @('program\vcllo.dll', 'program\vclplug_winlo.dll', 'program\swlo.dll', 'program\svxcorelo.dll', 'program\svxlo.dll', 'program\mergedlo.dll')) {
            $file = Join-Path $runtime $library
            if (Test-Path -LiteralPath $file -PathType Leaf) {
                $revisionFiles += $file
            }
        }
    }
    $revision = Get-PreviewKey $revisionFiles
} finally {
    $setupLock.Dispose()
}

if (!$PrepareOnly) {
    $useDesktopAcrylic = $false
    if ($NativeRuntime -and $DesktopAcrylic) {
        $windows = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
        $appearance = Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -ErrorAction SilentlyContinue
        $useDesktopAcrylic = [int]$windows.CurrentBuild -ge 26100 -and $appearance.EnableTransparency -ne 0
    }
    $profileName = if ($useDesktopAcrylic) { "profile-acrylic-$revision" }
        elseif ($NativeRuntime) { "profile-native-$revision" }
        else { "profile-$revision" }
    $profile = [Uri]::new((Join-Path $cache $profileName)).AbsoluteUri
    if ($NativeRuntime) {
        $env:SAL_WRITER_NEUTRAL_INTERACTION = '1'
        if ($useDesktopAcrylic) {
            $env:SAL_WRITER_DESKTOP_ACRYLIC = '1'
            $env:SAL_SKIA = 'raster'
        }
    }
    Start-Process -FilePath $writer -ArgumentList "-env:UserInstallation=$profile", '--nologo'
}
