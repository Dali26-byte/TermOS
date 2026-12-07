#!/usr/bin/env bash
# Builds the TermOS live/install ISO with Debian live-build.
# Runs as root in a debian:bookworm container (see .github/workflows/build-iso.yml).
set -euxo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  live-build debootstrap squashfs-tools xorriso isolinux syslinux-common syslinux-utils \
  grub-pc-bin grub-efi-amd64-bin grub-efi-amd64-signed shim-signed mtools dosfstools \
  curl ca-certificates cpio

W=/tmp/termos-iso
rm -rf "$W"; mkdir -p "$W"; cd "$W"

lb config \
  --distribution bookworm \
  --archive-areas "main contrib non-free non-free-firmware" \
  --mirror-bootstrap http://deb.debian.org/debian/ \
  --mirror-binary http://deb.debian.org/debian/ \
  --apt-recommends false \
  --binary-images iso-hybrid \
  --bootloaders "syslinux,grub-efi" \
  --debian-installer live \
  --debian-installer-gui false \
  --memtest none \
  --iso-application "TermOS" \
  --iso-volume "TermOS 1.0" \
  --iso-publisher "TermOS - https://github.com/Dali26-byte/TermOS" \
  --image-name termos-1.0 \
  --bootappend-live "boot=live components quiet splash username=termos user-fullname=TermOS hostname=termos locales=en_IN.UTF-8 keyboard-layouts=us timezone=Asia/Kolkata noautologin"

# Our package list, hooks and files
cp -r "$ROOT/iso/config/." config/
INC=config/includes.chroot
install -d "$INC/usr/local/bin" "$INC/usr/local/share/termos" \
  "$INC/etc/skel/.config/xfce4/terminal" "$INC/usr/local/lib/site_perl"
S="$ROOT/.devcontainer/screen"
cp "$S/termos-screen" "$S/termos-session" "$S/termos-lock" "$INC/usr/local/bin/"
cp "$S/tmux.conf" "$S/neofetch.conf" "$S/termos-logo.txt" "$S/kbdconfig" "$INC/usr/local/share/termos/"
cp "$ROOT/.devcontainer/termos-bashrc.sh" "$INC/usr/local/share/termos/bashrc-block"
cp "$ROOT/.devcontainer/termos-terminalrc" "$INC/etc/skel/.config/xfce4/terminal/terminalrc"

# pipes.sh and asciiquarium (+ its Term::Animation module) are not in Debian
curl -fsSL -o "$INC/usr/local/bin/pipes.sh" https://raw.githubusercontent.com/pipeseroni/pipes.sh/v1.3.0/pipes.sh
curl -fsSL -o "$INC/usr/local/bin/asciiquarium" https://raw.githubusercontent.com/cmatsuoka/asciiquarium/master/asciiquarium
curl -fsSL https://cpan.metacpan.org/authors/id/K/KB/KBAUCOM/Term-Animation-2.6.tar.gz | tar xz -C /tmp
cp -r /tmp/Term-Animation-2.6/lib/Term "$INC/usr/local/lib/site_perl/"
chmod -R a+rX "$INC/usr/local/lib/site_perl"
chmod 755 "$INC/usr/local/bin/"*

# Boot menu branding
cp -r /usr/share/live/build/bootloaders config/
cp "$ROOT/iso/branding/splash.png" "$ROOT/iso/branding/splash800x600.png" config/bootloaders/syslinux_common/
rm -f config/bootloaders/syslinux_common/splash.svg
sed -i 's/^menu title .*/menu title TermOS/' config/bootloaders/syslinux_common/menu.cfg
sed -i 's/#76a1d0ff/#2f8f6aff/g' config/bootloaders/syslinux_common/stdmenu.cfg
sed -i 's/title-text: .*/title-text: "TermOS"/; s/selected_item_color= .*/selected_item_color= "#5affaf"/' \
  config/bootloaders/grub-pc/live-theme/theme.txt
{ grep -rl "Live system" config/bootloaders || true; } | xargs -r sed -i "s/Live system/Start TermOS/g"
{ grep -rl "Debian GNU/Linux" config/bootloaders || true; } | xargs -r sed -i "s%Debian GNU/Linux%TermOS%g"

lb build

mkdir -p "$ROOT/out"
mv ./*.iso "$ROOT/out/termos-1.0-amd64.iso"
cd "$ROOT/out" && sha256sum termos-1.0-amd64.iso > termos-1.0-amd64.iso.sha256
ls -lh "$ROOT/out"
