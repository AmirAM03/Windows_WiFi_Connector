<#
.SYNOPSIS
A comprehensive function to check Wi-Fi status and connect to a specific SSID.

.DESCRIPTION
This function performs a series of checks to robustly handle Wi-Fi connections.
It verifies:
- If a Wi-Fi adapter exists and is enabled.
- If the PC is already connected to the target SSID.
- If the target SSID is actually in range by scanning available networks.
It then attempts a connection only if necessary and possible, providing clear status updates for each scenario.

.PARAMETER SSID
The name (SSID) of the Wi-Fi network you want to connect to. This is mandatory.

.EXAMPLE
PS C:\> Connect-To-SpecificSSID -SSID "MyOfficeWiFi"
This command will check all conditions and attempt to connect to the "MyOfficeWiFi" network if it's available and you're not already connected to it.

.NOTES
Author: Gemini
Date: 2025-06-10
Version: 2.0
- Requires PowerShell to be run with sufficient permissions to scan and connect networks.
- For networks that have never been connected to before, a profile must be created first. This script is designed to connect to known networks.
#>
function Connect-To-SpecificSSID {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "Enter the Wi-Fi network name (SSID).")]
        [string]$SSID
    )

    try {
        Write-Host "--------------------------------------------------"
        Write-Host "Starting Wi-Fi connection check for SSID: '$SSID'"
        Write-Host "--------------------------------------------------"

        # --- 1. Check for the Wi-Fi Adapter and its fundamental status ---
        $wifiInterface = Get-NetAdapter -PhysicalMediaType 'Native 802.11' -ErrorAction SilentlyContinue | Select-Object -First 1

        if (-not $wifiInterface) {
            Write-Warning "No Wi-Fi adapter found on this system. Cannot proceed."
            return
        }

        if ($wifiInterface.Status -eq 'Disabled') {
            Write-Warning "Wi-Fi adapter '$($wifiInterface.Name)' is currently disabled. Please enable it to connect."
            # For automation, you could add: Enable-NetAdapter -Name $wifiInterface.Name
            return
        }

        # --- 2. Check if already connected to the desired network ---
        if ($wifiInterface.Status -eq 'Up') {
            $currentProfile = Get-NetConnectionProfile -InterfaceIndex $wifiInterface.ifIndex -ErrorAction SilentlyContinue
            if ($currentProfile -and $currentProfile.Name -eq $SSID) {
                Write-Host "✔️ STATUS: Already connected to the target network '$SSID'." -ForegroundColor Green
                return
            }
             Write-Host "ℹ️ INFO: Currently connected to '$($currentProfile.Name)'. Checking for '$SSID'..."
        } else {
             Write-Host "ℹ️ INFO: Wi-Fi adapter is not currently connected to any network."
        }


        # --- 3. Scan for available networks to see if the target SSID is in range ---
        Write-Host "Scanning for available Wi-Fi networks..."
        # The netsh command can be slow, so inform the user.
        $availableNetworks = netsh wlan show networks

        if ($availableNetworks -notmatch "\s$SSID\s") {
            Write-Warning "❌ FAILURE: The specified network '$SSID' is not in range. Please check the SSID name or move closer to the access point."
            return
        }

        Write-Host "✔️ SUCCESS: Target network '$SSID' is in range." -ForegroundColor Green


        # --- 4. Attempt to connect ---
        Write-Host "Attempting to connect to '$SSID'..."
        netsh wlan connect name="$SSID" | Out-Null

        # The 'netsh' command is asynchronous. We'll add a small delay and re-check for confirmation.
        Start-Sleep -Seconds 5
        
        $newProfile = Get-NetConnectionProfile -InterfaceIndex $wifiInterface.ifIndex -ErrorAction SilentlyContinue
        if ($newProfile -and $newProfile.Name -eq $SSID) {
            Write-Host "✔️ SUCCESS: Connection to '$SSID' established." -ForegroundColor Green
        } else {
            Write-Warning "❌ FAILURE: Failed to connect to '$SSID'. Please check the network password/profile and try again."
        }

    }
    catch {
        Write-Error "An unexpected error occurred: $_"
        Write-Error "Please ensure you have the necessary permissions to manage network adapters."
    }
    finally {
        Write-Host "--------------------------------------------------"
        Write-Host "Wi-Fi connection check finished."
        Write-Host "--------------------------------------------------"
    }
}

# --- HOW TO USE ---
#
# 1. Save this script as a .ps1 file (e.g., Connect-WiFi.ps1).
# 2. Open PowerShell and navigate to the directory where you saved the file.
# 3. If this is your first time running a script, you may need to set the execution policy. Run this command once:
#    Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
# 4. Load the function into your session by "dot-sourcing" the file:
#    . .\Connect-WiFi.ps1
#
# 5. Now you can call the function with the desired SSID.

# --- EXAMPLES ---

# Example 1: Connect to a network named "MyHomeWiFi"
# Connect-To-SpecificSSID -SSID "MyHomeWiFi"

# Example 2: Connect to a network named "GuestNetwork"
Connect-To-SpecificSSID -SSID "Sharif-WiFi"