# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at http://mozilla.org/MPL/2.0/.

param([switch]$PrepareOnly)

$ErrorActionPreference = 'Stop'
$source = Split-Path -Parent $PSScriptRoot
$cache = Join-Path $source '.stylized-writer'
$runtime = Join-Path $cache 'runtime'
$writer = Join-Path $runtime 'program\swriter.exe'
$registry = Join-Path $runtime 'share\registry'
$ribbon = Join-Path $runtime 'share\config\soffice.cfg\modules\swriter\ui\notebookbar.ui'
$shortcuts = Join-Path $runtime 'share\config\soffice.cfg\modules\swriter\toolbar\notebookbarshortcuts.xml'
$packageName = 'LibreOffice_26.8.3_Win_x86-64.msi'
$packageHash = '0e6918c273eabbdbbd800ee0dacbbf130a14c13c2e4cec861b06dd59e015bf94'
$package = Join-Path $cache $packageName
$ready = Join-Path $cache 'runtime-26.8.3.ready'

New-Item -ItemType Directory -Path $cache -Force | Out-Null
$lockPath = Join-Path $cache 'setup.lock'
try {
    $setupLock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
} catch [IO.IOException] {
    throw "Could not lock the Writer preview workspace at $lockPath. If another launch is setting it up, wait for it to finish."
}

try {
    if (!(Test-Path -LiteralPath $ready) -or !(Test-Path -LiteralPath $writer) -or
        !(Test-Path -LiteralPath $ribbon) -or !(Test-Path -LiteralPath (Join-Path $registry 'main.xcd'))) {
        if (!(Test-Path -LiteralPath $package) -or
            (Get-FileHash -LiteralPath $package -Algorithm SHA256).Hash -ne $packageHash) {
            $download = "$package.partial"
            $url = "https://download.documentfoundation.org/libreoffice/stable/26.8.3/win/x86_64/$packageName"
            Write-Host 'Downloading LibreOffice 26.8.3 for the Writer preview...'
            & curl.exe --fail --location --retry 2 --output $download $url
            if ($LASTEXITCODE -ne 0) {
                throw "LibreOffice download failed (curl exit code $LASTEXITCODE)."
            }
            if ((Get-FileHash -LiteralPath $download -Algorithm SHA256).Hash -ne $packageHash) {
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
    foreach ($target in $resources.Keys) {
        $resource = $resources[$target]
        if (Test-Path -LiteralPath $target) {
            if ((Get-FileHash -LiteralPath $resource).Hash -eq (Get-FileHash -LiteralPath $target).Hash) {
                continue
            }
            $pending = "$target.new"
            Copy-Item -LiteralPath $resource -Destination $pending
            [IO.File]::Replace($pending, $target, [NullString]::Value)
        } else {
            Copy-Item -LiteralPath $resource -Destination $target
        }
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
  <oor:component-data oor:name="ToolbarMode" oor:package="org.openoffice.Office.UI">
    <node oor:name="Applications">
      <node oor:name="Writer">
        <prop oor:name="Active"><value>$escapedMode</value></prop>
      </node>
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
    $hashes = Get-FileHash -LiteralPath $ribbon, $shortcuts, $theme, $previewConfig
    $revisionBytes = [Text.Encoding]::ASCII.GetBytes($hashes.Hash -join ' ')
    $sha256 = [Security.Cryptography.SHA256]::Create()
    try {
        $revision = [BitConverter]::ToString($sha256.ComputeHash($revisionBytes), 0, 12).Replace('-', '').ToLowerInvariant()
    } finally {
        $sha256.Dispose()
    }
} finally {
    $setupLock.Dispose()
}

if (!$PrepareOnly) {
    $profile = [Uri]::new((Join-Path $cache "profile-$revision")).AbsoluteUri
    Start-Process -FilePath $writer -ArgumentList "-env:UserInstallation=$profile", '--nologo'
}
