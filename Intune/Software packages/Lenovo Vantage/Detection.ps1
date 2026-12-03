<#
.SYNOPSIS
    Detects Lenovo Commercial Vantage and its manual-only update configuration.
.CONTEXT
    Microsoft Intune - SYSTEM
#>
$ErrorActionPreference = "Stop"
try {
    $App = Get-AppxPackage -AllUsers -Name "E046963F.LenovoSettingsforEnterprise"
    $Service = Get-Service -Name "LenovoVantageService"
    $Policy = Get-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Lenovo\Commercial Vantage" -Name "AutoUpdateEnabled"
    if ($App -and $Service -and ($Policy.AutoUpdateEnabled -eq 0)) {
        Write-Output "Lenovo Commercial Vantage installed and configured."
        exit 0
    }
    exit 1
}
catch {
    exit 1
}
