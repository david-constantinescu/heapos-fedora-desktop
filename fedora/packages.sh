#!/bin/bash
# Runs inside the image being built: installs Fedora and the apps from packages.txt. Kept apart from
# system.sh so that changing HeapOS does not download everything again.
set -euo pipefail

section() { sed -n "/^\[$1\]/,/^\[/p" /tmp/build/packages.txt | grep -vE '^(\[|#|$)'; }

release=$(rpm -E %fedora)
dnf -y install "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$release.noarch.rpm" \
               "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$release.noarch.rpm"
# ARM computers: other boot files, and none of the parts that exist only for PCs
wanted() {
  if [ "$(uname -m)" = aarch64 ]; then
    { section base; section desktop; } | sed -e 's/^\(grub2-efi\|shim\)-x64/\1-aa64/' |
      grep -vxE 'akmod-wl|broadcom-wl|microcode_ctl|libva-intel-driver|intel-media-driver|google-chrome-stable'
  else
    section base; section desktop
  fi
}
# tuned-ppd would take the place of power-profiles-daemon, whose command the control center uses
# shellcheck disable=SC2046
dnf -y --exclude=tuned-ppd --setopt=keepcache=True install $(wanted)
mkdir -p /usr/share/heapos
section desktop > /usr/share/heapos/desktop-packages.txt
