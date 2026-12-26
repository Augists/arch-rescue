#!/bin/bash
set -euo pipefail
export PATH=/usr/bin:/bin
umask 077
cd "$(dirname "$0")"
[[ $EUID == 0 ]] || { echo 'sudo bash install.sh'; exit 1; }
[[ ! -e /var/lib/pacman/db.lck ]] || { echo '等待当前 pacman 结束后再安装'; exit 1; }
base=/usr/local/lib/cachy-rescue
state=/var/lib/cachy-rescue
profile=$(getent passwd "${SUDO_UID:-$UID}" | cut -d: -f6)/.config/cachyos/rescue/host.json
source bin/load-host.sh || exit 1
key=/home/${ACCOUNT}/.config/cachyos/rescue/age.key
test -s "$key"
test -s iso.sha256
# Stage untrusted removable/NAS files privately and verify before installation.
source_dir=${1:-${DATA_MOUNT}/${SEED}}
if [[ $# == 0 ]]; then
  [[ $(findmnt -no UUID -M ${DATA_MOUNT}) == ${DATA_UUID} ]] || { echo '请先挂载 NAS 数据盘'; exit 1; }
fi
bundle=$(mktemp -d /var/tmp/cachy-install.XXXXXXXX)
cleanup_bundle() {
  unlink "$bundle/restic" 2>/dev/null || true
  unlink "$bundle/SHA256SUMS" 2>/dev/null || true
  rmdir "$bundle"
}
trap cleanup_bundle EXIT
for file in restic SHA256SUMS; do
  [[ -f $source_dir/$file && ! -L $source_dir/$file ]]
  cp -- "$source_dir/$file" "$bundle/$file"
done
(cd "$bundle" && echo "$SEED_SHA256  SHA256SUMS" | sha256sum -c -)
(cd "$bundle" && echo '20d4142678d0d95ec11a4759def1b73fd9190abc9ca19e4b62d067c0b387e639  restic' | sha256sum -c -)
install -d -m700 "$base" "$state"
install -m700 bin/host-config bin/load-host.sh "$base/"
install -m600 "$profile" "$base/host.json"
[[ $("$base/host-config") == "$(bin/host-config)" ]]
install -m700 "$bundle/restic" bin/{backup,inventory,validate,boot-check,post} "$base/"
install -m700 bin/drill bin/derive "$base/"
install -m600 ventoy/ventoy.json "$base/"
install -m600 "$bundle/SHA256SUMS" "$base/bootstrap.sha256"
cleanup_bundle
trap - EXIT
install -m600 iso.sha256 "$base/"
bash bin/derive "$key" > "$state/password.new"
if [[ -f $state/password ]]; then cmp "$state/password" "$state/password.new"; fi
mv -T "$state/password.new" "$state/password"
install -m644 units/*.service units/*.timer /etc/systemd/system/
systemctl daemon-reload
echo '正在创建首份整机备份。可用 journalctl -fu cachy-rescue@daily.service 查看。'
systemctl start cachy-rescue@daily.service
test -s "$state/nas-ok"
systemctl enable --now cachy-rescue@daily.timer cachy-rescue@check.timer cachy-rescue-boot.timer
mkdir -p /etc/pacman.d/hooks
install -m644 units/*.hook /etc/pacman.d/hooks/
echo 'READY: USB + NAS + timers + upgrade hooks'
