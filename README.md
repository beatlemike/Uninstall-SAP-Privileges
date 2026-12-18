<img src="Uninstall%20SAP%20Privileges%20Icon.png" alt="Uninstall SAP Privileges" width="128">

# Uninstall SAP Privileges
![platform][platform-Jamf-shield] ![language][language-zshell-shield]

**macOS** script for use in **Jamf** that fully removes SAP Privileges, its LaunchDaemon/LaunchAgent, and all associated system-wide and user-specific files.

---

## Overview

| Script | SEXT Disable | Daemon/Agent Unload | Process Kill | App Removal | Receipt Cleanup | User Cleanup |
|--------|--------------|---------------------|--------------|-------------|-----------------|--------------|
| [Uninstall SAP Privileges](Uninstall%20Privileges.zsh) | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |

---

## Table of Contents

- [What It Does](#what-it-does)
- [Where It Looks](#where-it-looks)
- [How It Works](#how-it-works)
- [Usage](#usage)
- [Notes for Developers](#notes-for-developers)

---

## What It Does

- Unloads the Privileges LaunchDaemon and the logged-in user's LaunchAgent
- Disables the Privileges system extension, or uninstalls it when it's MDM-managed
- Stops any running `Privileges`, `PrivilegesDaemon`, and `PrivilegesAgent` processes
- Removes `Privileges.app`, its plists, the VoiceOver script, the `PrivilegesCLI` path entry, and the installer receipt
- Removes the logged-in user's group container and preferences
- Restores the LaunchDaemon/LaunchAgent and fails the policy if `Privileges.app` can't be removed

---

## Where It Looks

**Application:**
```
/Applications/Privileges.app
```

**System-level paths:**
- `/Applications/Privileges.app/Contents/MacOS/PrivilegesCLI`
- `/Library/LaunchDaemons/corp.sap.privileges.*`
- `/Library/LaunchAgents/corp.sap.privileges.*`
- `/Library/Scripts/VoiceOver/Privileges Time Left.scpt`
- `/private/etc/paths.d/PrivilegesCLI`
- System extension `corp.sap.privileges.extension` (Team ID `7R5ZEU67FQ`)
- Installer receipt `corp.sap.privileges.pkg`

**User paths (logged-in user only):**
- `~/Library/Group Containers/7R5ZEU67FQ.corp.sap.privileges`
- `~/Library/Preferences/corp.sap.privileges*`

**Log file:**
```
~/Library/Logs/ORG/Uninstall Privileges <date>.log
```
Falls back to `/Library/Logs/ORG` when no one is logged in.

---

## How It Works

1. **Unload LaunchDaemon and LaunchAgent**
   - Boots out the system LaunchDaemon and the user's `gui/<uid>` LaunchAgent
   - Not-loaded results are expected and ignored

2. **Disable System Extension**
   - Checks `PrivilegesCLI -e status` for `(managed)`
   - Managed: falls back to `systemextensionsctl uninstall`
   - Not managed: runs `PrivilegesCLI -e off`
   - Skipped with a warning if `PrivilegesCLI` isn't found

3. **Stop Privileges Processes**
   - Kills `Privileges`, `PrivilegesDaemon`, and `PrivilegesAgent`
   - Not running is informational only

4. **Remove System Files**
   - Removes `Privileges.app` first
   - If that works, removes the plists, VoiceOver script, `PrivilegesCLI` path, and forgets the receipt
   - If it fails, skips all remaining removals and restarts the LaunchDaemon/LaunchAgent

5. **Remove User Files**
   - Removes the group container and preferences for the logged-in user
   - Skipped if the app wasn't removed or no one is logged in

6. **Exit**
   - Logs the error and warning counts
   - Exits `0` if `Privileges.app` is gone, `1` if it's still there

---

## Usage

Intended to be deployed as a Jamf policy:

- Must be run as root
- Scope to computers with SAP Privileges installed
- No logged-in user required, user cleanup only runs when one is logged in

---

## Notes for Developers

- `removeItem` and `stopProcess` handle the repeated remove/kill steps and log every result
- `logError` (❌) is for real failures, `logWarn` (⚠️) is for expected or non-fatal conditions, and both bump a counter for the closing summary
- Only a failed `Privileges.app` removal fails the policy, every other step can fail on its own without ending the script
- `NO_NOMATCH` is set so wildcard removals with no matches don't error
- The `systemextensionsctl` fallback exists because a Jamf-pushed `EnableSystemExtension` profile locks out `PrivilegesCLI -e off`

[platform-Jamf-shield]: https://img.shields.io/badge/platform-Jamf-blue
[language-zshell-shield]: https://img.shields.io/badge/language-zshell-green
