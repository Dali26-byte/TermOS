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
  --iso-volume "TermOS 1.3" \
  --iso-publisher "TermOS - https://github.com/Dali26-byte/TermOS" \
  --image-name termos-1.3 \
  --bootappend-live "boot=live components quiet splash username=termos user-fullname=TermOS hostname=termos locales=en_IN.UTF-8 keyboard-layouts=us timezone=Asia/Kolkata noautologin persistence loglevel=3 vt.global_cursor_default=0"

# Our package list, hooks and files
cp -r "$ROOT/iso/config/." config/
INC=config/includes.chroot
install -d "$INC/etc/skel/.config/xfce4/terminal" "$INC/usr/local/lib/site_perl"
# TermOS screen, commands and pictures (same installer the Codespace uses)
bash "$ROOT/.devcontainer/install-files.sh" --root "$INC"
cp "$ROOT/.devcontainer/termos-terminalrc" "$INC/etc/skel/.config/xfce4/terminal/terminalrc"
# Boot splash (Plymouth theme)
install -d "$INC/usr/share/plymouth/themes/termos"
cp "$ROOT"/iso/branding/plymouth/* "$INC/usr/share/plymouth/themes/termos/"

# pipes.sh and asciiquarium (+ its Term::Animation module) are not in Debian
curl -fsSL -o "$INC/usr/local/bin/pipes.sh" https://raw.githubusercontent.com/pipeseroni/pipes.sh/v1.3.0/pipes.sh
curl -fsSL -o "$INC/usr/local/bin/asciiquarium" https://raw.githubusercontent.com/cmatsuoka/asciiquarium/master/asciiquarium
curl -fsSL https://cpan.metacpan.org/authors/id/K/KB/KBAUCOM/Term-Animation-2.6.tar.gz | tar xz -C /tmp
cp -r /tmp/Term-Animation-2.6/lib/Term "$INC/usr/local/lib/site_perl/"
chmod -R a+rX "$INC/usr/local/lib/site_perl"
# i3lock-color (lock ring size, place and font) is not in Debian: the
# source goes in, the 0500 hook builds it inside the image
install -d "$INC/usr/src"
curl -fsSL -o "$INC/usr/src/i3lock-color.tar.gz" https://github.com/Raymo111/i3lock-color/archive/refs/tags/2.13.c.5.tar.gz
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
# Installer entry: "Start installer" -> "Install TermOS"
{ grep -rl "Start ^installer\|Start installer" config/bootloaders || true; } | \
  xargs -r sed -i "s/Start ^installer/^Install TermOS/; s/'Start installer'/'Install TermOS'/"

lb build

mkdir -p "$ROOT/out"
mv ./*.iso "$ROOT/out/termos-1.3-amd64.iso"
cd "$ROOT/out" && sha256sum termos-1.3-amd64.iso > termos-1.3-amd64.iso.sha256
ls -lh "$ROOT/out"
