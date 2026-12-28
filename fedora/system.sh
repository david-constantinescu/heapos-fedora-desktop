#!/bin/bash
# Runs inside the image being built (see Containerfile), after packages.sh: adds HeapOS itself and
# prepares the live system.
set -euo pipefail

tools=/tmp/build/tools
install -m755 "$tools/regreet" /usr/bin/regreet
install -m755 "$tools/nwg-drawer" /usr/bin/nwg-drawer # over the packaged one
install -m755 "$tools/mbpfan" /usr/sbin/mbpfan
[ -f /etc/mbpfan.conf ] || install -m644 "$tools/mbpfan.conf" /etc/mbpfan.conf

# the Broadcom driver, built now for this kernel, so Wi-Fi works from the stick
kver=$(ls /usr/lib/modules | sort -V | tail -1)
if rpm -q akmod-wl >/dev/null 2>&1; then # Broadcom chips are a PC thing
  akmods --force --kernels "$kver" --akmod wl || { cat /var/cache/akmods/wl/*.log; exit 1; }
  depmod "$kver"
  modinfo -k "$kver" wl >/dev/null
fi

npm install -g opencode-ai

/bin/bash /tmp/heapos/fedora/install-files.sh /
flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo

# (usbmuxd is started by udev when a phone is plugged in)
# some package sets bring another login screen along (on ARM, gdm): the HeapOS one takes its place
systemctl disable gdm >/dev/null 2>&1 || true
systemctl enable NetworkManager bluetooth greetd keyd cups avahi-daemon tailscaled \
  fstrim.timer power-profiles-daemon akmods heap-live heap-broadcom-wl heap-wifi-on heap-update.timer \
  heap-flatpaks.timer heap-adblock.timer heap-names.path heap-nvidia.timer mbpfan ydotool
# an unattended kernel update must rebuild the Wi-Fi driver
[ -x /usr/lib/kernel/install.d/95-akmodsposttrans.install ]
systemctl set-default graphical.target
# NetworkManager's own dnsmasq answers this computer's lookups (the ad blocker), and nothing waits for the network
systemctl mask systemd-resolved NetworkManager-wait-online >/dev/null 2>&1
systemctl disable sshd || true

# the initramfs that starts from the stick: every driver, and the live system support
dracut --force --no-hostonly --add "dmsquash-live" /boot/initramfs-live.img "$kver"
cp "/usr/lib/modules/$kver/vmlinuz" /boot/vmlinuz-live
dnf clean all
rm -rf /var/cache/akmods/wl/*.src.rpm /root/.npm /tmp/akmods*
