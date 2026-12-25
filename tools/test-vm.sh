#!/usr/bin/env bash
# One command to try a TermOS ISO in a virtual machine, with a sound card, and check it.
#   bash tools/test-vm.sh                 the newest release ISO (downloaded once to out/)
#   bash tools/test-vm.sh FILE.iso        that ISO
#   bash tools/test-vm.sh FILE.iso --install   also install it to a virtual disk and boot that
#   bash tools/test-vm.sh --look [FILE]   just open it in a window to use yourself (sound on)
# Screenshots, the recorded sound and result.json land in out/qemu-test/.
set -euo pipefail
cd "$(dirname "$0")/.."
need=()
command -v qemu-system-x86_64 >/dev/null || need+=(qemu-system-x86 qemu-utils)
python3 -c 'import PIL' 2>/dev/null || need+=(python3-pil)
if [ ${#need[@]} -gt 0 ]; then
  echo ">> Installing: ${need[*]}"; sudo apt-get install -y "${need[@]}"
fi
LOOK=0; [ "${1:-}" = --look ] && { LOOK=1; shift; }
ISO=${1:-}
if [ -z "$ISO" ] || [[ "$ISO" == --* ]]; then
  tag=$(curl -fsSL https://api.github.com/repos/Dali26-byte/TermOS/releases/latest | python3 -c 'import json,sys; print(json.load(sys.stdin)["tag_name"])')
  ISO="out/termos-${tag#v}-amd64.iso"
  if [ ! -f "$ISO" ]; then
    mkdir -p out; echo ">> Downloading TermOS ${tag#v} (about 1.8 GB)..."
    curl -fL -o "$ISO" "https://github.com/Dali26-byte/TermOS/releases/download/$tag/termos-${tag#v}-amd64.iso"
  fi
else shift; fi
if [ "$LOOK" = 1 ]; then
  KVM=(); [ -w /dev/kvm ] && KVM=(-accel kvm -cpu host)
  exec qemu-system-x86_64 -m 3072 -smp 2 "${KVM[@]}" -vga std -cdrom "$ISO" -boot d \
    -audiodev pa,id=snd0 -device intel-hda -device hda-duplex,audiodev=snd0 \
    -netdev user,id=n0 -device virtio-net-pci,netdev=n0
fi
python3 tools/qemu-test.py "$ISO" "$@"
echo ">> Screenshots and sound: out/qemu-test/"
