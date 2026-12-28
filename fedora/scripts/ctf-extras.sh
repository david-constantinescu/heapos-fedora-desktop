#!/usr/bin/env bash
# Fedora: the CTF tools that Fedora's repositories do not have. Run it as yourself (no sudo),
# after "heap install ctf-pack". Safe to run again.
set -uo pipefail

[ "$(id -u)" -ne 0 ] || { echo "Run this as your own user, not with sudo." >&2; exit 1; }
for cmd in pipx gem flatpak git; do
  command -v "$cmd" >/dev/null || { echo "$cmd is missing. Run: heap install ctf-pack" >&2; exit 1; }
done

failed=()
try() { echo "==> $*"; "$@" || failed+=("$*"); }

for p in sqlmap volatility3 ropper dirsearch mitmproxy arjun hashid updog; do
  try pipx install "$p"
done
pipx ensurepath >/dev/null

for g in zsteg one_gadget; do
  try gem install --user-install --bindir "$HOME/.local/bin" "$g"
done

try flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
for app in org.ghidra_sre.Ghidra org.zaproxy.ZAP net.portswigger.BurpSuite-Community; do
  try flatpak install --user -y --noninteractive flathub "$app"
done

mkdir -p "$HOME/wordlists" "$HOME/tools"
[ -d "$HOME/wordlists/SecLists" ] || try git clone --depth 1 https://github.com/danielmiessler/SecLists "$HOME/wordlists/SecLists"
[ -d "$HOME/tools/nikto" ] || try git clone --depth 1 https://github.com/sullo/nikto "$HOME/tools/nikto"

if [ ${#failed[@]} -gt 0 ]; then
  echo; echo "These did not install:" >&2
  printf '  %s\n' "${failed[@]}" >&2
  exit 1
fi
echo "Done. Open a new terminal so the new commands are found."
echo "Wordlists: ~/wordlists/SecLists   nikto: perl ~/tools/nikto/program/nikto.pl"
