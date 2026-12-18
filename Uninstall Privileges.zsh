#!/bin/zsh --no-rcs

####################################################################################################
#
# Uninstall SAP Privileges
#
####################################################################################################
#
# Description
#
#   Removes the SAP Privileges application, its LaunchDaemon/LaunchAgent, and all associated
#   system-wide and user-specific files.
#
####################################################################################################
#
# HISTORY
#
#   Version 1.0.0, 12.17.2026, Mike Fredette (@beatlemike)
#
####################################################################################################

####################################################################################################
#
# Global Variables
#
####################################################################################################

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Variable Types
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Let unmatched globs pass through as-is instead of erroring zsh
setopt NO_NOMATCH

# Privileges paths and identifiers
app_path="/Applications/Privileges.app"
cli_path="$app_path/Contents/MacOS/PrivilegesCLI"
daemon_plist="/Library/LaunchDaemons/corp.sap.privileges.plist"
agent_plist="/Library/LaunchAgents/corp.sap.privileges.plist"
team_id="7R5ZEU67FQ"
extension_id="corp.sap.privileges.extension"
pkg_id="corp.sap.privileges.pkg"

# Tracks how many errors and warnings were logged, without ever stopping the script
error_count=0
warning_count=0

# Tracks whether Privileges.app itself was removed
app_removed=true

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# User
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Get the logged in user and their home folder
logged_in_user=$(/usr/bin/stat -f %Su /dev/console)
user_home=$(/usr/bin/dscl . -read "/Users/$logged_in_user" NFSHomeDirectory | /usr/bin/awk '{print $2}')

# Only touch the LaunchAgent and user files when a real user is logged in
if [[ -z "$logged_in_user" || "$logged_in_user" == "root" || "$logged_in_user" == "loginwindow" ]]; then
	user_logged_in=false
else
	user_logged_in=true
	user_uid=$(/usr/bin/id -u "$logged_in_user")
fi

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Logging
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Use the user's Logs folder if someone's logged in, otherwise the system Logs folder
if [[ -z "$logged_in_user" || "$logged_in_user" == "root" || "$logged_in_user" == "loginwindow" ]]; then
	log_dir="/Library/Logs/ORG"
else
	log_dir="$user_home/Library/Logs/ORG"
fi
log_name="Uninstall Privileges $(/bin/date "+%Y-%m-%d %H.%M.%S").log"
logfile="$log_dir/$log_name"

####################################################################################################
#
# Functions
#
####################################################################################################

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Logging
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Logs a timestamped message to terminal
logMe() {
	local msg="$1"
	local notimestamp="$2"

	if [[ -z "$msg" || -n "$notimestamp" ]]; then
		echo "$msg"
		[[ -n "$logfile" ]] && echo "$msg" >> "$logfile"
		return
	fi

	local ts
	ts=$(date "+%b %e %T")

	echo "$ts $msg"
	[[ -n "$logfile" ]] && echo "$ts $msg" >> "$logfile"
}

# Logs a success message
logSuccess() {
	logMe "✅ $1"
}

# Logs a warning message and bumps the warning counter
logWarn() {
	logMe "⚠️ $1"
	(( warning_count++ ))
}

# Logs an error message and bumps the error counter, but never stops the script
logError() {
	logMe "❌ $1"
	(( error_count++ ))
}

# Logs the closing banner and exits with the given code
exitScript() {
	logMe ""
	logMe "================================================================" "banner"
	if [[ "$1" -eq 0 ]]; then
		logMe " ✅ Uninstall SAP Privileges Complete" "banner"
	else
		logMe " ❌ Uninstall SAP Privileges Failed ($1)" "banner"
	fi
	logMe "================================================================" "banner"

	exit "$1"
}

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Processes
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Kills a process by name, not running is informational only
stopProcess() {
	/usr/bin/killall "$1" 2>/dev/null

	if [[ $? -ne 0 ]]; then
		logMe "$1 not running"
	else
		logSuccess "Stopped $1"
	fi
}

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Removal
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Removes one or more paths, logs the result under the given label, and returns 1 on failure
removeItem() {
	local label="$1"
	shift

	/bin/rm -rf "$@" 2>/dev/null

	if [[ $? -ne 0 ]]; then
		logError "Failed to remove $label"
		return 1
	fi

	logSuccess "Removed $label"
}

####################################################################################################
#
# Do The Thing
#
####################################################################################################

/bin/mkdir -p "$log_dir"
[[ "$log_dir" == "$user_home"* ]] && /usr/sbin/chown -R "$logged_in_user" "$log_dir"
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Begin Log
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "================================================================" "banner"
logMe " Uninstall SAP Privileges" "banner"
logMe "================================================================" "banner"
logMe ""

logSuccess "Logged in user: $logged_in_user"
logSuccess "User home: $user_home"
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Unload LaunchDaemon and LaunchAgent
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Unload LaunchDaemon and LaunchAgent" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

# Not-loaded is expected/normal here, so we don't treat a bootout failure as an error
if [[ -f "$daemon_plist" ]]; then
	logMe "Unloading LaunchDaemon..."
	/bin/launchctl bootout system "$daemon_plist" 2>/dev/null
fi

if [[ "$user_logged_in" == true && -f "$agent_plist" ]]; then
	logMe "Unloading LaunchAgent for $logged_in_user..."
	/bin/launchctl bootout gui/"$user_uid" "$agent_plist" 2>/dev/null
fi

logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Disable System Extension
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Disable System Extension" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

if [[ -x "$cli_path" ]]; then
	extension_status=$("$cli_path" -e status 2>&1)

	# MDM-managed extensions can't be toggled off by the CLI, so uninstall them instead
	if [[ "$extension_status" == *"(managed)"* ]]; then
		logWarn "System extension is MDM-managed"

		/usr/bin/systemextensionsctl uninstall "$team_id" "$extension_id" >/dev/null 2>&1

		if [[ $? -ne 0 ]]; then
			logWarn "Failed to uninstall system extension"
		else
			logSuccess "Uninstalled system extension"
			# Give macOS a moment to actually release the extension's files
			/bin/sleep 2
		fi
	else
		"$cli_path" -e off >/dev/null 2>&1

		if [[ $? -ne 0 ]]; then
			logError "Failed to disable system extension"
		else
			logSuccess "Disabled system extension"
			# Give macOS a moment to actually release the extension's files
			/bin/sleep 2
		fi
	fi
else
	logWarn "PrivilegesCLI not found - skipping"
fi

logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Stop Processes
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Stop Privileges Processes" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

stopProcess "Privileges"
stopProcess "PrivilegesDaemon"
stopProcess "PrivilegesAgent"

logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Remove System Files
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Remove System Files" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

# Everything else hinges on the app actually going away
removeItem "Privileges.app" "$app_path" || app_removed=false

if [[ "$app_removed" == true ]]; then
	removeItem "LaunchAgent" /Library/LaunchAgents/corp.sap.privileges.*
	removeItem "LaunchDaemon" /Library/LaunchDaemons/corp.sap.privileges.*
	removeItem "VoiceOver script" "/Library/Scripts/VoiceOver/Privileges Time Left.scpt"
	removeItem "PrivilegesCLI path" "/private/etc/paths.d/PrivilegesCLI"

	# Forget the installer receipt
	/usr/sbin/pkgutil --forget "$pkg_id" &>/dev/null

	if [[ $? -ne 0 ]]; then
		logWarn "Receipt not present"
	else
		logSuccess "Forgot pkgutil receipt"
	fi
else
	# App is still here, so put the LaunchDaemon and LaunchAgent back the way we found them
	logMe "Restarting Privileges..."

	if [[ -f "$daemon_plist" ]]; then
		/bin/launchctl bootstrap system "$daemon_plist" 2>/dev/null

		if [[ $? -ne 0 ]]; then
			logError "Failed to restart LaunchDaemon"
		else
			logSuccess "Restarted LaunchDaemon"
		fi
	fi

	if [[ "$user_logged_in" == true && -f "$agent_plist" ]]; then
		/bin/launchctl bootstrap gui/"$user_uid" "$agent_plist" 2>/dev/null

		if [[ $? -ne 0 ]]; then
			logError "Failed to restart LaunchAgent"
		else
			logSuccess "Restarted LaunchAgent"
		fi
	fi
fi

logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Remove User Files
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "----------------------------------------------------------------" "banner"
logMe " Remove User Files" "banner"
logMe "----------------------------------------------------------------" "banner"
logMe ""

if [[ "$app_removed" != true ]]; then
	logMe "No user cleanup necessary"
elif [[ "$user_logged_in" != true ]]; then
	logMe "No active user session, skipping"
else
	logMe "Removing for $logged_in_user..."
	removeItem "Group Containers" "$user_home/Library/Group Containers/$team_id.corp.sap.privileges"
	removeItem "Preferences" "$user_home"/Library/Preferences/corp.sap.privileges*
fi

####################################################################################################
#
# Exit
#
####################################################################################################

logMe ""
logMe "Finished with ${error_count} error(s) and ${warning_count} warning(s)"

# Fail the policy only when Privileges.app itself is still present
if [[ "$app_removed" == true ]]; then
	exitScript 0
else
	exitScript 1
fi
