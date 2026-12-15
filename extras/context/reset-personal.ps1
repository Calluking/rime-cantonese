# Exit the input service before resetting so its cache cannot restore old entries.
[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory)][string]$ProfilePath)
$ErrorActionPreference = 'Stop'
$folder = (Get-Item -LiteralPath $ProfilePath).FullName
if (!(Test-Path -LiteralPath (Join-Path $folder ".synthetic-cantonese-test")) -and
    (Get-Process -Name WeaselServer -ErrorAction SilentlyContinue)) {
    throw 'Exit WeaselServer before resetting preferences.'
}
foreach ($suffix in @('', '.tmp', '.bak')) {
    $file = Join-Path $folder ("cantonese-preferences-v1.txt" + $suffix)
    if ((Test-Path -LiteralPath $file -PathType Leaf) -and $PSCmdlet.ShouldProcess($file, 'Remove Cantonese preference data')) {
        Remove-Item -LiteralPath $file
    }
}
