#!/bin/bash
set -Eeuo pipefail
source "$(dirname "$0")/bin/load-host.sh" || exit 1
export PATH=/usr/bin:/bin LC_ALL=C
umask 077
cd /
trap 'echo "STOP line $LINENO，先不要升级。"' ERR
[[ $EUID == 0 && ! -e /var/lib/pacman/db.lck ]]
[[ $(findmnt -no UUID -M /boot) == ${EFI_UUID} ]]
[[ $(findmnt -no UUID -M /) == ${ROOT_UUID} ]]
[[ $(findmnt -no FSROOT -M /) == /@ ]]
[[ $(df -BM --output=avail /boot | tail -1 | tr -dc 0-9) -gt 1024 ]]
[[ $(df -BM --output=avail /root | tail -1 | tr -dc 0-9) -gt 8192 ]]
btrfs device stats -c /
case ${1:-} in
  --resume|--resume-147)
    id=${2:-${1#--resume-}}
    [[ $id =~ ^[1-9][0-9]*$ ]]
    tag=$(grep -oE 'before-upgrade-pre-upgrade-[[:alnum:]]{8}' "/.snapshots/$id/info.xml")
    [[ $tag =~ ^before-upgrade-pre-upgrade-[[:alnum:]]{8}$ ]]
    out=/root/${tag#before-upgrade-}
    grep -Fq "before-upgrade-${out##*/}" /.snapshots/$id/info.xml
    pacman -Q | cmp "$out/packages" -
    ;;
  '') out=$(mktemp -d /root/pre-upgrade-XXXXXXXX) ;;
  *) echo "Unknown option"; exit 2 ;;
esac
echo "Backup: $out"
if [[ -z ${1:-} ]]; then
pacman -Q > "$out/packages"
cp /etc/fstab "$out/"
lsblk -f > "$out/disks"
for pkg in linux-cachyos linux-cachyos-lts limine; do
  ver=$(pacman -Q "$pkg" | awk '{print $2}')
  cp -- /var/cache/pacman/pkg/"$pkg-$ver-"*.pkg.tar.zst "$out/"
done
id=$(snapper -c root create -t single -d "before-upgrade-${out##*/}" -p)
fi
for pkg in linux-cachyos linux-cachyos-lts limine; do
  files=("$out/$pkg-""$(pacman -Q "$pkg" | awk '{print $2}')-"*.pkg.tar.zst)
  test -s "${files[0]}"
done
echo "Snapshot: $id"
[[ $id =~ ^[0-9]+$ ]]
snap=/.snapshots/$id/snapshot
btrfs property get "$snap" ro | grep -x ro=true
test -s "$snap/etc/fstab"
for k in /usr/lib/modules/*-cachyos{,-lts}; do
  test -s "$snap$k/modules.dep"
done
# The Snapper plugin starts Limine asynchronously. Wait for the menu
# before taking its lock, so a newly scheduled writer can run first.
menu_ready() {
  for conf in /boot/limine.conf /boot/limine/limine.conf /boot/EFI/{BOOT,limine}/limine.conf; do
    if [[ -s $conf ]] && grep -Fq "/.snapshots/$id/snapshot" "$conf"; then
      return 0
    fi
  done
  return 1
}
echo "Waiting for Limine snapshot $id..."
for ((n=0; n<30; n++)); do
  if menu_ready; then break; fi
  sleep 1
done
exec 9>>/run/lock/boot-partition.lock
flock -w 120 9
if ! menu_ready; then
  echo "STOP: snapshot $id missing in Limine menu. Config paths:"
  find /boot -iname limine.conf
  exit 1
fi
grep -iEm2 'cachyos-lts' "$conf" | cut -c1-100
grep -Fm1 "/.snapshots/$id/snapshot" "$conf" | cut -c1-130
tmp=$(mktemp "$out/boot.tar.XXXXXXXX")
tar -C /boot -cf "$tmp" .
tar -C /boot -df "$tmp"
mv -fT "$tmp" "$out/boot.tar"
exec 9>&-
cd "$out"
sha256sum boot.tar *.zst > SHA256SUMS
sha256sum -c SHA256SUMS
echo "$id" > snapshot-id
sync
[[ ! -e /var/lib/pacman/db.lck ]]
pacman -Q | cmp "$out/packages" -
install -d -m700 /var/lib/cachy-rescue
echo "$out" > /var/lib/cachy-rescue/last-manual
echo "READY snapshot=$id backup=$out"
