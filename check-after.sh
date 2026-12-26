#!/bin/bash
set -Eeuo pipefail
source "$(dirname "$0")/bin/load-host.sh" || exit 1
export PATH=/usr/bin:/bin LC_ALL=C
cd /
trap 'echo "STOP line $LINENO，先别重启，检查更新日志。"' ERR
[[ $EUID == 0 && ! -e /var/lib/pacman/db.lck ]]
[[ $(findmnt -no UUID -M /boot) == ${EFI_UUID} ]]
exec 9>>/run/lock/boot-partition.lock
flock -w 120 9
df -h /boot
pacman -Q linux-cachyos linux-cachyos-lts limine systemd
for pkg in linux-cachyos linux-cachyos-lts; do
  kernel=$(pacman -Qlq "$pkg" | grep -E '^/usr/lib/modules/[^/]+/vmlinuz$')
  test -s "$kernel"
  test -s "${kernel%/*}/modules.dep"
  echo "$kernel"
done
conf=$(find /boot -iname limine.conf -type f -print -quit)
test -s "$conf"
out=${1:-$(cat /var/lib/cachy-rescue/last-manual)}
[[ $out =~ ^/root/pre-upgrade-[[:alnum:]]{8}$ ]]
id=$(cat "$out/snapshot-id")
[[ $id =~ ^[1-9][0-9]*$ ]]
grep -Fqm1 "/.snapshots/$id/snapshot" "$conf"
grep -iq 'cachyos-lts' "$conf"
test -s /.snapshots/$id/snapshot/etc/fstab
find /boot -type f \( -iname '*initramfs*' -o -iname 'vmlinuz*' -o -iname '*.efi' \) -not -path '*/limine_history/*' -printf '%s %p\n' | head -30
(cd "$out" && sha256sum -c SHA256SUMS)
systemctl --failed --no-legend
echo "基础检查结束，仍需核对更新输出及启动文件。"
