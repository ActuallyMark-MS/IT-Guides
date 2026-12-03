# Lenovo Commercial Vantage – Intune Win32 package

Deploy Commercial Vantage with automatic system updates disabled. Users can manually install drivers, software, BIOS and firmware. No ADMX/ADML import is required.

## Step 1 – Download and extract

Download the [Lenovo enterprise package](https://pcsupport.lenovo.com/us/en/products/laptops-and-netbooks/thinkpad-t-series-laptops/thinkpad-t490-type-20q9-20qh/solutions/hf003321) and the [Microsoft Win32 Content Prep Tool](https://github.com/microsoft/Microsoft-Win32-Content-Prep-Tool).

Create the following structure, retaining the original installer folder contents:

```text
LenovoCommercialVantage/
  Source/
    AppPackage/
    LVSAddins/
    SystemUpdate/
    config.json
    Lenovo.CertificateValidation.Native.dll
    VantageInstaller.exe
    VantageDisableAutomaticSystemUpdates.reg
    Install.ps1
  Output/
  IntuneWinAppUtil.exe
```

Documentation, Group Policy Settings and sample-policy-config.reg can be kept outside Source. Retain any additional installer dependencies supplied with newer releases. Remove conflicting consumer Lenovo Vantage installations first and ensure WebView2 Runtime is installed (minimum 122.0.2365.46 per Lenovo's guide).

## Step 2 – Create Install.ps1

Save the following script in Source. It imports Lenovo's supplied registry policy before installing the application.

```powershell
$ErrorActionPreference = "Stop"
try {
    $RegistryFile = Join-Path $PSScriptRoot "VantageDisableAutomaticSystemUpdates.reg"
    & reg.exe import $RegistryFile /reg:64
    if ($LASTEXITCODE -ne 0) {
        throw "Registry import failed."
    }

    $Policy = Get-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Lenovo\Commercial Vantage" -Name "AutoUpdateEnabled"
    if ($Policy.AutoUpdateEnabled -ne 0) {
        throw "Automatic updates are not disabled."
    }

    $Installer = Start-Process -FilePath "$PSScriptRoot\VantageInstaller.exe" -ArgumentList "Install -Vantage" -WorkingDirectory $PSScriptRoot -Wait -PassThru
    exit $Installer.ExitCode
}
catch {
    Write-Error $_ -ErrorAction Continue
    exit 1
}
```

## Step 3 – Build the package

Run from the LenovoCommercialVantage directory:

```powershell
.\IntuneWinAppUtil.exe -c ".\Source" -s "Install.ps1" -o ".\Output" -q
```

Rename Output/Install.intunewin to LenovoCommercialVantage.intunewin.

## Step 4 – Configure Intune

Go to **Apps > Windows > Add > Windows app (Win32)** and upload the package.

| Setting | Value |
| --- | --- |
| Name | Lenovo Commercial Vantage |
| Publisher | Lenovo |
| Install behavior | System |
| Restart behavior | Determine behavior based on return codes |
| Architecture | x64 |

Install command:
```cmd
%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe -NoProfile -ExecutionPolicy Bypass -File Install.ps1
```

Uninstall command:
```cmd
VantageInstaller.exe Uninstall -Vantage
```

## Step 5 – Detection and assignment

Select **Use a custom detection script** and upload [Detection.ps1](Detection.ps1) separately (not inside the .intunewin). Set 32-bit execution and signature enforcement to No.

Assign as Required to a pilot group, then All devices with a Lenovo manufacturer inclusion filter: `(device.manufacturer -eq "LENOVO")`.

## Step 6 – Verify

Confirm the application opens and manual updates remain available while automatic updates are disabled. Before production, verify the registry path/value against the supplied .reg file and the AppX and service names against the pilot device; the scripts have not been tested against the downloaded binaries. A detection failure can trigger reinstallation. The registry policy remains after uninstall. Windows Update is unaffected. English UI is not forced by this installer; verify language on the pilot.

Reference: [Lenovo Commercial Vantage configuration](https://docs.lenovocdrt.com/guides/lcv/configuration/).
