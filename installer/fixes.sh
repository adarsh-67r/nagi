# shellcheck shell=bash
# Signed fixes for an ISO that is already out. menu.sh offers them; dev/make-fix makes them.
# A fix is a tar of files that replace those in /usr/share/nagi, in memory only, plus FIX.txt saying what it fixes.
# Keep this file small: it is the one part a fix can't repair.

FIXES_URL=https://raw.githubusercontent.com/adarsh-67r/nagi/main/fixes

# fetch_fix <base url> <iso version> <signers file> <empty folder>: leaves a verified fix.tar.gz in the folder.
# Returns 1 when there is no fix (or no connection), 2 when there is one that must not be trusted.
fetch_fix() {
  local url=$1/$2.tar.gz version=$2 signers=$3 dir=$4
  curl -fsL --max-time 20 --max-filesize 20M -o "$dir/fix.tar.gz" "$url" || return 1
  curl -fsL --max-time 20 --max-filesize 20M -o "$dir/fix.sig" "$url.sig" || return 2
  # The version is part of what is signed, so a fix for one ISO is refused by every other.
  ssh-keygen -q -Y verify -f "$signers" -I nagi -n "nagi-fix-$version" -s "$dir/fix.sig" < "$dir/fix.tar.gz" &>/dev/null || return 2
}

# offer_fix <nagi folder>: ask about a fix if there is one. Returns 0 only when it was applied.
offer_fix() {
  local share=$1 dir code=0
  [[ -s $share/installer/fix-signers && -s $share/version ]] || return 1
  dir=$(mktemp -d)
  fetch_fix "$FIXES_URL" "$(<"$share/version")" "$share/installer/fix-signers" "$dir" || code=$?
  if (( code == 2 )); then
    gum confirm --affirmative "Continue without it" --negative "Quit" \
      "A fix for this ISO was found, but its signature is wrong, so it was NOT used." || exit 1
  elif (( code == 0 )); then
    echo "A fix for this version of the installer is available:"; echo
    tar -xzOf "$dir/fix.tar.gz" ./FIX.txt; echo
    if gum confirm "Use it? (only in memory, the USB stick doesn't change)"; then
      tar -xzf "$dir/fix.tar.gz" -C "$share" --no-same-owner || code=3
    else
      code=1
    fi
  fi
  rm -r "$dir"
  return "$code"
}
