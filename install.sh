#!/usr/bin/env bash
# Run via the flake (nix run github:MikhaD/nixos-config), which wraps this in writeShellApplication (strict mode + PATH)

USERNAME=mikha                 # must match details.username in flake.nix
REPO_DIR=/home/$USERNAME/nix  # must match details.flakePath in flake.nix
REPO_URL=git@github.com:MikhaD/nixos-config.git
export NIX_CONFIG="extra-experimental-features = nix-command flakes pipe-operators"

in_array() {
	# needle is $1, remaining arguments form the list
	local needle=$1 h
	shift
	for h in "$@"; do
		[[ $h == "$needle" ]] && return 0
	done
	return 1
}

github_ok() {
	# ssh -T always exits 1 on github, so check the greeting instead
	local out
	out=$(ssh -T -o StrictHostKeyChecking=accept-new git@github.com 2>&1 || true)
	[[ $out == *"successfully authenticated"* ]]
}

new_host() {
	# Prompt for a new host name and create hosts/nixos/<name> as a copy of $1. Sets the global $host.
	local src=$1 current_host state_version dest
	current_host=$(hostname)
	while true; do
		if in_array "$current_host" "${hosts[@]}"; then
			read -rp "Enter new host name: " host
		else
			read -rp "Enter new host name [$current_host]: " host
			host=${host:-$current_host}
		fi
		if [[ ! $host =~ ^[a-zA-Z0-9-]+$ ]]; then
			echo "Host name must be non empty and contain only letters, numbers and hyphens."
		elif in_array "$host" "${hosts[@]}"; then
			echo "Host name '$host' already exists. Please choose a different name."
		else
			break
		fi
	done
	dest=$REPO_DIR/hosts/nixos/$host
	echo "Creating $dest from $src"
	cp -r "$src" "$dest"
	# The source's hardware config belongs to another machine; removing it forces regeneration below
	rm -f "$dest/hardware-configuration.nix"
	# stateVersion must match the release this machine was installed with, e.g. 25.05.
	# nixos-version is the current release, so prefer the installer-written value in /etc/nixos
	state_version=$(sed -n 's/^[^#]*system\.stateVersion *= *"\([0-9.]*\)".*/\1/p' /etc/nixos/configuration.nix 2>/dev/null || true)
	state_version=${state_version:-$(nixos-version | cut -d. -f1,2)}
	# Replaces both the template's @STATE_VERSION@ placeholder and a copied host's existing value
	sed -i -E "s/(system\.stateVersion *= *\")[^\"]*\"/\1$state_version\"/" "$dest/configuration.nix"
}

echo " ____      _                __        ___                  _ "
echo "/ ___|  ___| |_ _   _ _ __   \ \      / (_)______ _ _ __ __| |"
echo "\___ \ / _ \ __| | | | '_ \   \ \ /\ / /| |_  / _\` | '__/ _\` |"
echo " ___) |  __/ |_| |_| | |_) |   \ V  V / | |/ / (_| | | | (_| |"
echo "|____/ \___|\__|\__,_| .__/     \_/\_/  |_/___\__,_|_|  \__,_|"
echo "                     |_|                                      "

if [[ $(whoami) != "$USERNAME" ]]; then
	echo "This script must be run as $USERNAME (create the user first, it is where the config expects to live)."
	exit 1
fi

# GitHub SSH access is needed to clone the repo and to fetch the private secrets flake input
if github_ok; then
	echo "GitHub SSH access OK."
else
	key=$HOME/.ssh/id_ed25519
	if [[ ! -f $key ]]; then
		echo "No SSH key found, generating $key..."
		ssh-keygen -t ed25519 -f "$key" -C "$USERNAME@$(hostname)"
	fi
	read -rp "Add $key.pub to GitHub using the gh cli? [Y/n]: " use_gh
	if [[ $use_gh == "n" || $use_gh == "N" ]]; then
		echo "Add this key at https://github.com/settings/ssh/new :"
		cat "$key.pub"
		read -rp "Press enter once it has been added..."
	else
		# gh uses GH_TOKEN directly, avoiding the interactive (browser) login flow
		token_file=$HOME/gh_token
		if [[ -z ${GH_TOKEN:-} && -f $token_file ]]; then
			GH_TOKEN=$(<"$token_file")
			export GH_TOKEN
		fi
		if [[ -z ${GH_TOKEN:-} ]]; then
			echo "No GitHub token found. Create one at https://github.com/settings/tokens with the admin:public_key scope, then either:"
			echo "  save it to $token_file, or"
			echo "  run: export GH_TOKEN=\"<token>\""
			echo "and re-run this script."
			exit 1
		fi
		if ! gh ssh-key add "$key.pub" --title "$(hostname)"; then
			echo "Failed to add the key. Check the token is valid and has the admin:public_key scope."
			exit 1
		fi
		if [[ -f $token_file ]]; then
			echo "Key added. You can now delete $token_file."
		fi
	fi
	if ! github_ok; then
		echo "Still unable to authenticate with GitHub over SSH. Aborting."
		exit 1
	fi
fi

echo
if [[ -d $REPO_DIR/.git ]]; then
	echo "Using existing repository at $REPO_DIR, pulling latest..."
	git -C "$REPO_DIR" pull --ff-only || echo "Could not fast-forward (local changes or diverged), continuing with local state."
elif [[ -d $REPO_DIR && -n $(ls -A "$REPO_DIR") ]]; then
	echo "$REPO_DIR exists and is not a git repository. Move it out of the way and re-run. Aborting."
	exit 1
else
	echo "Cloning into: $REPO_DIR..."
	git clone "$REPO_URL" "$REPO_DIR"
fi

echo
echo "Select a host to set up:"
match=""
hosts=()
for dir in "$REPO_DIR"/hosts/nixos/*/; do
	hosts+=("$(basename "$dir")")
	i=${#hosts[@]}
	if [[ ${hosts[-1]} == "$(hostname)" ]]; then
		echo -e "[$i] \e[1m${hosts[-1]}\e[0m (matches hostname)"
		match=$i
	else
		echo "[$i] ${hosts[-1]}"
	fi
done
echo
echo "[n] New host from template"
echo "[c] New host based on current system config"
echo
if [[ -n $match ]]; then
	read -rp "Enter number or letter to select host option [$match]: " host_choice
	host_choice=${host_choice:-$match}
else
	read -rp "Enter number or letter to select host option: " host_choice
fi

host=""
if [[ $host_choice =~ ^[0-9]+$ ]] && ((host_choice >= 1 && host_choice <= ${#hosts[@]})); then
	host=${hosts[host_choice - 1]}
	echo "Existing host selected: $host"
	if [[ $host != "$(hostname)" ]]; then
		read -rp "Use $host's config for a new host instead of $host itself? [y/N]: " reuse
		if [[ $reuse == "y" || $reuse == "Y" ]]; then
			new_host "$REPO_DIR/hosts/nixos/$host"
		fi
	fi
elif [[ $host_choice == "n" || $host_choice == "N" ]]; then
	new_host "$REPO_DIR/hosts/TEMPLATE"
elif [[ $host_choice == "c" || $host_choice == "C" ]]; then
	echo "Option 'c' (based on current system config) is not implemented yet."
	exit 1
else
	echo "Unrecognized selection: $host_choice"
	exit 1
fi
host_dir=$REPO_DIR/hosts/nixos/$host

hw=$host_dir/hardware-configuration.nix
regen=y
if [[ -f $hw && $host == "$(hostname)" ]]; then
	read -rp "Regenerate $hw for this machine? [y/N]: " regen
elif [[ -f $hw ]]; then
	# hostname mismatch (e.g. fresh install named "nixos") means the stored disk UUIDs are likely stale
	read -rp "Regenerate $hw for this machine? [Y/n]: " regen
	regen=${regen:-y}
fi
if [[ $regen == "y" || $regen == "Y" ]]; then
	nixos-generate-config --show-hardware-config >"$hw"
fi

# Flakes only see files tracked by git
git -C "$REPO_DIR" add "hosts/nixos/$host"

echo
read -rp "Build and switch to $host now? [Y/n]: " switch
if [[ $switch == "n" || $switch == "N" ]]; then
	echo "Run this when ready: nixos-rebuild switch --sudo --flake $REPO_DIR#$host"
	exit 0
fi
# --sudo evaluates as this user (whose SSH key can fetch the secrets input) and only activates as root
nixos-rebuild switch --sudo --flake "$REPO_DIR#$host"

if [[ -f $host_dir/home.nix ]]; then
	read -rp "Apply standalone home-manager config $USERNAME@$host? [Y/n]: " hm
	if [[ $hm != "n" && $hm != "N" ]]; then
		# --inputs-from resolves home-manager to the version pinned in flake.lock, not the registry
		nix run --inputs-from "$REPO_DIR" home-manager -- switch --flake "$REPO_DIR#$USERNAME@$host"
	fi
fi

echo "Done. Review and commit the changes in $REPO_DIR."
