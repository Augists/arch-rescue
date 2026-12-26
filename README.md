# CachyOS 与 NAS 救援手册
本仓库记录一套已运行的家庭 NAS。先读 [配置分离](docs/配置分离.md) 和 [部署步骤](docs/部署.md)，再按自己的设备填写 [配置模板](config/host.example.json)。真实配置、密钥和业务备份不随代码分发。

进 Live 系统时，在 Ventoy 的 10 秒倒计时内选择 CachyOS ISO。若工具缺失，先读 docs/恢复.md 末尾的工具准备说明。
作者 Augists，示例账户 augists。入口在 ~/Downloads/arch-rescue 和 Ventoy 的 CachyOS-Rescue。nas-plan 仍在原路径，用户服务依赖它，归档内含其副本。

## 系统出故障时
1. 更新失败仍能操作时保留终端输出和 /var/log/pacman.log，不要清缓存或直接重启。检查 df -h / /boot 和 systemctl --failed。
2. 只有新内核失败时先从 Limine 选 LTS。若仍失败选 Snapshots 里故障前已验证的版本。147 仅对应 2026-12-23 本次更新，详见 RESCUE-147.txt。快照启动不代表永久恢复，@home 中的数据库不会跟随 @ 回退。较老软件打开新数据库前先另存当前业务状态。
3. 无法引导时从 UEFI 选 Flash Disk → Ventoy → CachyOS ISO，进入 Live 桌面，不点安装。先读 docs/恢复.md。用另一台机器或纸质记录保留私钥或应急口令。
4. NAS 文件突然消失时先停写，确认挂载，勿初始化、格式化、自动修复数据库或运行 snapraid sync。详见 docs/服务.md。
5. 在硬盘柜数据盘检索 数据盘的 SEED 目录 或 .cachy-rescue 时可直接按 UUID 只读挂载 ext4，不需要 Samba 或 mergerfs。

## 备份的实际状态
- CachyOS-Rescue-147 是旧内核和 Limine 安装包。快照 147 与 /root/pre-upgrade-XXXXXXXX/boot.tar 初始位置都在 NVMe。
- bootstrap 是 2026-12-23 加密应急包，带核心配置、数据库与运行清单。没有完整系统和 Docker 镜像。ISO 哈希仅为本机读回基线。
- 只有成功安装且 restic snapshots 列出还原点后，才有完整系统卷备份。每次操作以仓库记录为准。完整系统卷也不包含硬盘柜中的照片、媒体、文档和下载内容。两块 NAS 盘同时丢失需另找数据备份。
- docs/部署.md 说明安装、密钥、频率、保留政策和验收。切勿公开归档解密结果或把私钥发给他人。

## U 盘上的恢复密钥与常用命令
在 Live 环境打开 Ventoy 数据分区的 CachyOS-Rescue 目录，并在此目录打开终端。先按 docs/恢复.md 准备 restic。下列两条命令任选一条查看还原点。

使用自选密码
```bash
sudo bash bin/recover --password ./restic list
```

使用随盘私钥
```bash
sudo bash bin/recover ./cachyos/rescue/age.key ./restic list
```

U 盘救援目录的 cachyos/ 是 2026-12-25 手动复制的 ~/.config/cachyos/ 明文副本，含 nas-plan/、rescue/ 和 cachyos-hello/。密钥更新后应再次同步。rescue-passphrase.txt 是旧 recovery-key.age 的解密口令，不是自选 Restic 密码。exFAT 不保留 Linux 文件权限，恢复私钥时应把文件权限设为 600，私有目录设为 700。
