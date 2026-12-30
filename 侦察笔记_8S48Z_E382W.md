# 8S48Z_E382W 侦察笔记（192.168.1.68）

## 一、机型与系统（实测）

| 项 | 值 |
|---|---|
| 型号 | `8S48Z_E382W`，设备 `sky338_8s48Z`，Skyworth |
| 平台 | **MStar**（硬件名 messi；`com.mstar.tv.service`、libmstaradec/vdec） |
| 系统 | Android 4.4.4（API 19），`armeabi-v7a` 32 位 |
| 构建 | `aosp_sky338_8s48Z-userdebug 4.4.4 KTU84P 018.005.280 test-keys`，userdebug/test-keys |
| 安全 | `ro.secure=1`，`ro.debuggable=1`，`ro.adb.secure=0`，SELinux **Disabled**，`service.adb.root=1` 但 `adb root` 仍压回 `uid=2000(shell)` |
| ADB | `service.adb.tcp.port=5555`，`persist.adb.tcp.port=5555`，`persist.service.adb.enable=0`（adb 仍可连） |

## 二、已装相关应用

- 当贝桌面：`com.dangbei.tvlauncher` **4.1.7**，入口 `com.dangbei.launcher.ui.main.MainActivity`（注意：与上一台的 `IndexActivity` 不同），`/data/app/com.dangbei.tvlauncher-1.apk`
- 当贝市场：`com.dangbeimarket`
- 安装白名单工具：`com.coocaa.guard` 1.0，`/data/app/com.coocaa.guard-1.apk`，2,969,501 字节，MD5 `8BD25FD10D909F5DB530BFB966F54782`——**与上一台 GitHub 版（4,014,298 字节，MD5 `05B3B643…B37EA1`）不是同一构建**，勿混用备份
- 原厂桌面：`com.tianci.movieplatform/com.coocaa.homepage.vast.HomePageActivity`，私有类别 `android.intent.category.HOME.CC`
- 工厂/工程包（均 `sharedUser=android.uid.system`，userId=1000，**非 root(0)**）：
  - `com.skyworth.factory` → `/system/app/PlatformFactory.apk` 4.4.4-018.005.280，主界面 `.SkyFactoryMainActivity`，action `skyworth.intent.action.PLATFORM_FACTORY`
  - `com.coocaa.factory` → `/system/vendor/app/SkyCommonFactory.apk` 1.2.1，action `skyworth.intent.action.FACTORY` / `HOTEL_MENU`
  - `com.skyworth_gz.hotel` → `/system/vendor/app/SkyHotelApp.apk`，`BootBroadcastReceiver` 收 `BOOT_COMPLETED`/`SendHotKey`
  - `com.example.autostart_test` → `/system/app/RTC_apk.apk`

## 三、默认桌面锁定机制

- 属性：`persist.service.homepage.pkg=com.tianci.movieplatform`、`persist.service.homepage.cls=...HomePageActivity`
- 配置：`/system/pcfg/8S48Z_E382W/config/general_config.xml` 的 `DEFAULT_HOMEPAGE` 指向原厂
- 原厂桌面只注册私有 `HOME.CC`；当贝只注册标准 HOME，标准 HOME 意图 `unable to resolve`
- 开机队列：`/system/etc/bootintent.xml`（skylauncher 多分支 file/prop/sp，最后回退 HOME 属性 activity）

## 四、已确认的免 root 死路

- `setprop persist.service.homepage.*`：返回 0 但值不变，被静默拒绝
- `pm disable com.tianci.movieplatform`：被 `Killed`（权限不足）
- 标准 HOME 意图落不到当贝
- `/data/ccos` 为 `drwx------ system:system`，shell 不可访问
- 无 `su`/`sudo`；全盘仅 librank/procmem/procrank 是 setuid；`/system/bin/skysudo` 是 25 字节脚本 `#!/system/bin/sh\n$@ &`，非 setuid，不提权

## 五、本机潜在 root 线索：root 守护 `coocaa_guard`

- 路径 `/system/vendor/bin/coocaa_guard`（ELF32 ARM，67116 字节，root:shell），开机以 root 常驻（进程 PID 1099）
- 同目录 root 原生：`smobsd`、`VirtualEvent`、`DEServiceBin`、`checksys`、`sirius`
- 字符串里的控制命令（本地套接字 `coocaa_guard_ctrl_cmd`）：`shellexec`、`start_telnetd`、`rcsh`、`stop_telnetd`、`accredit_read_input_event`、`notify_standby`、`recovery_start`、`direct_run`、`guard_bin`
- 套接字目录：`/var/socket`、`/mnt/obb/socket`、`/tmp/socket`，`chown system:system 770`；**实测 `/proc/net/unix` 里控制套接字是抽象命名空间 `@coocaa_guard_ctrl_cmd`（状态 LISTEN）**，不走文件系统路径，目录权限不挡 shell，SELinux 又 Disabled，理论上 shell 可连；仍需逆向帧格式/鉴权
- **skydebugtool 机制**：
  - 路径 `/data/ccos/skydebugtool`，经格式/MD5 校验（关键串 `838E976B5CD5FF01B8C6789532972781`，`%02X...` 十六进制比对）
  - `decrypt_run_usb_content`：扫描 vfat/ntfs 盘（读 `/proc/mounts`），处理 U盘内容后立即运行或重启后运行
  - 属性 `persist.sys.skydebug.boot=1` 保留 skydebugtool；跑完广播 `sky.action.skydebugtoolrunfinish` 给 `com.tianci.system/.tcfunction.TCUsbDebugFunction`
  - 未命中时 `unlink skydebugtool`
- 守护自身还能 `mount -o remount,rw /system`、读 `/data/system/packages.xml`、按 `/system/etc/skysecurity.list` 清包；可把主页切到 `com.coocaa.homeshell/...CoocaaHomeShellActivity`（本机未装 homeshell）
- **未闭环**：套接字协议/鉴权、skydebugtool 文件格式与来源、U盘解密方式均未逆向；公开资料（社区/gitee）无现成利用说明

## 六、其他配置文件

- `/system/etc/appwhitelist.xml`：后台保活/系统服务白名单（非安装白名单）
- `/system/etc/skysecurity.list`：高安需删除的包名清单
- `/system/etc/bootintent.xml`：开机启动分支
- MStar 数据/定制：`/Database -> /tvdatabase/Database`、`/Customer -> /tvcustomer/Customer`

## 七、可行路线（待选）

1. **工厂菜单**：已能进 PlatformFactory / SkyCommonFactory；「通用设置→开机启动」只切主页/信号源，不选第三方桌面；「高级设置/图片测试」多为屏参调校，未见 root 开关。
2. **社区成熟 root**：安卓 4.4 一键 root（360root 等老 exploit），test-keys/userdebug 是有利条件；或 PC 端电视助手（开心电视助手类）解锁 system。需在电视上配合操作。
3. **自制提权（后备）**：逆向 `coocaa_guard` 套接字协议或 skydebugtool 格式，借 root 守护落 su / 改默认桌面；工作量大、不确定。

## 八、风险

- **切勿卸载/禁用 `com.tianci.movieplatform`**：无可用默认桌面时会黑屏只剩信号源（上一台同教训）。
- OTA / 恢复出厂会清掉 `/data` 改动与固化副本。

## 九、本地已拉取文件（第二台_8S48Z 目录）

- `PlatformFactory.apk`、`SkyCommonFactory.apk`、`SkyHotelApp.apk`（原厂系统包备份）
- `coocaa_guard.bin`（root 守护原件）
- `probe\sockprobe` / `probe\sockprobe.c`（root 探测客户端及源码）、`probe\fw\framework.jar`（framework 存档）、`init.messi.rc`、`init.rc`
- 逆向分析用的脚本、反汇编、字符串导出等中间产物已在清理时删除；结论以本文档为准。
- `RTC_apk.apk` 当时本地拉取失败，待补

## 2026-12-30 复核（当贝重装 + 免 root 结论）
- 当贝桌面已不在；用本地 `D:\迅雷下载\Dangbei.apk`（8.8.1.8 / versionCode 55 / targetSdk22 / 纯 Java 无 lib）经 `adb install` 成功装回，入口 `com.dangbei.tvlauncher/.IndexActivity`，已声明标准 HOME 类别。
- 标准 HOME 意图 `am start -a MAIN -c HOME` 可进当贝；但 `input keyevent KEYCODE_HOME` 立即被拉回 `com.tianci.movieplatform/...HomePageActivity`。
- 默认桌面仍写死：`persist.service.homepage.pkg=com.tianci.movieplatform`、`.cls=...HomePageActivity`；general_config.xml 的 DEFAULT_HOMEPAGE 同源。
- 无标准 `com.android.settings`；`pm` 4.4 版无 set-home-activity / set-preferred；酒店应用 `com.skyworth_gz.hotel` 只做热键/定时开关机，不提供主页选择。免 root 改默认桌面确认走不通。
- 守护实测：`coocaa_guard` pid 1099 以 root 运行；抽象套接字 `@coocaa_guard_ctrl_cmd` LISTEN。守护字符串内含 `shellexec`、`start_telnetd`、`rcsh`、`stop_telnetd`、`mount -o remount,rw /system`、`/data/system/packages.xml`、`/system/etc/skysecurity.list`，即 root 重挂载/删包能力都在该守护内。
- 待逆向：套接字帧格式、是否校验 SO_PEERCRED 调用方 uid、命令语法；NDK armv7 clang 可交叉编译最小客户端（本机无 nc/socat/telnet）。
- 风险红线：勿禁用/卸载 `com.tianci.movieplatform`，否则黑屏只剩信号源。

## 十、2026-12-30 下午：root 已打通（coocaa_guard 套接字提权）

### 10.1 协议（已实测闭环）
- 抽象套接字 `@coocaa_guard_ctrl_cmd`，`SOCK_STREAM`，AF_UNIX。
- 客户端要点：`sockaddr_un.sun_family=AF_UNIX`；抽象名 `sun_path[0]=0`，名字从 `[1]` 起；**connect 的 addrlen 必须 = `offsetof(sun_path)+1+strlen(name)`**，不能传整个结构体长度（尾部 0 被当成名字一部分 → ECONNREFUSED 111）。这是首次连不上的根因。
- 报文：一条非空文本，末尾可带换行；守护读完即回 2 字节 `ok`（任何非空消息都回 ok，空消息不回，ok 不是命令识别标志）。
- **root 执行命令**：报文前缀 `shellexec `，剩余部分由守护以 **uid=0(root)** 执行。实测：`shellexec touch /data/local/tmp/gproof` → 文件属主 `root:root`（shell 为 uid=2000）。
- 守护是 `execvp` 直接拆分 argv、**不走 system() shell**：消息里不能带重定向 `>`、`&&` 等 shell 语法（会被当成普通 argv）；要跑多步就把脚本推到 `/data/local/tmp/x.sh`，报文 `shellexec sh /data/local/tmp/x.sh`。
- 产物文件默认 `0600 root:root`，shell 读不到，脚本内要 `chmod 644` 输出文件。
- `start_telnetd` / `rcsh` 单发命令未拉起 telnetd、未开新 TCP 端口（原因未追）。
- 守护开机自启（`/system/vendor/bin/coocaa_guard`，init 子进程），重启后套接字通道仍在，**不依赖常驻 su 二进制**。

### 10.2 可用 root 通道工作模式（已验证）
1. 本地写 LF 换行的 root 脚本 → `adb push` 到 `/data/local/tmp/xxx.sh`。
2. 推一个命令文件（或直接 argv）：报文 `shellexec sh /data/local/tmp/xxx.sh`。
3. 经探测客户端 `/data/local/tmp/sockprobe`（NDK armv7 编译，源码在 `probe/sockprobe.c`）发往套接字；脚本把结果写 `/data/local/tmp/` 并 chmod 644，再用 adb shell cat 读回。
- 注：探测客户端 `--file` 读取路径有截断 bug（消息被截到 29 字节），**改用直接 argv 传命令**，勿用 `--file`。
- 已验证：`id` = `uid=0(root) gid=0(root)`；`mount -o remount,rw /system` rc=0，system 分区 rw。

### 10.3 桌面锁定项（root 视角复核）
- `persist.service.homepage.pkg=com.tianci.movieplatform`
- `persist.service.homepage.cls=com.coocaa.homepage.vast.HomePageActivity`
- `general_config.xml` 第 9 行 `DEFAULT_HOMEPAGE=com.tianci.movieplatform/com.coocaa.homepage.vast.HomePageActivity`
- `/data/system/packages.xml` 无 `<preferred-activities>` 标准偏好锁定。
- 原厂桌面包：`/system/vendor/app/SkyMovie.apk`，sharedUserId 1000；其 HOME 过滤器：MAIN + action `coocaa.intent.action.HOME` + 类别 `android.intent.category.HOME.CC` + DEFAULT。
- 当贝现装：`/data/app/com.dangbei.tvlauncher-1.apk`，versionCode 55 / 8.8.1.8，userId 10026（用户应用）。
  - **带 HOME 类别的入口是 `com.dangbei.tvlauncher.activity.SplashActivity`**（launchable-activity）；`.IndexActivity` 只有 MAIN，不是 HOME 入口。
  - SplashActivity 过滤器：MAIN + LAUNCHER + HOME + DEFAULT + MONKEY；**未声明** HOME.CC 类别，也未声明 `coocaa.intent.action.HOME`。

### 10.4 待办 / 下一步
- 目标：把默认桌面切到当贝 SplashActivity，开机/主页键直达，可回退，不动 movieplatform。
- 候选改动：① 两个 `persist.service.homepage.*` 指向当贝组件；② `general_config.xml` 的 `DEFAULT_HOMEPAGE` 指向当贝组件；③ 必要时把当贝 APK 提升为 `/system/vendor/app` 系统应用（避免信任校验拒绝）。
- 备份：`备份_8S48Z/general_config.xml`、`com.dangbei.tvlauncher-1.apk`；`bootintent.xml` 内容见侦察输出（未单独拉文件）。
- 风险：改后若当贝拉不起，立即回退 props/config 再重启；movieplatform 全程保留，不卸载不禁用。

## 十一、2026-12-30 下午：固化落地成功（开机/主页键直达当贝）

### 11.1 开机钩子（MStar 4.4，等价于上一台的 boot-shell）
- `/init.messi.rc` 里 `service skyworth-sh /system/bin/sh /system/bin/skyworth_sh.sh`，在 `init.svc.bootanim=stopped` 时由 init 启动，**未指定 user → 默认 root**。
- 原厂 `skyworth_sh.sh` 仅两行：`chmod -R 0700 /data/ccos`、`/system/bin/boa &`。
- 其他可参考服务：`boottime`(user system)、`kill_back_process.sh`(循环杀特定禁用包)、`drop_cache.sh`、`coocaa_guard`(root)。
- 本台没有上一台那种独立 boot-shell 脚本入口，**就用 skyworth_sh.sh 作为常驻 root 钩子**。

### 11.2 已部署的固化文件
| 设备路径 | 说明 | 权限 |
|---|---|---|
| `/system/bin/db_home_payload.sh` | 常驻落地脚本：写当贝 home 属性 + 后台 15/30/50/80/120s 延时写回，防固件还原 | root:root 755 |
| `/system/bin/skyworth_sh.sh` | 开机钩子，保留原两行，末尾 source payload | root:root 755 |
| `/system/bin/skyworth_sh.sh.orig` | 原厂钩子备份（回滚用） | root 600 |
| `/system/pcfg/8S48Z_E382W/config/general_config.xml` | DEFAULT_HOMEPAGE 已改当贝；`.bak` 为原厂备份 | root:root 644 |
| `/data/log/db_home_payload.log` | 常驻脚本运行日志 | root |

- 当贝组件：`com.dangbei.tvlauncher/com.dangbei.tvlauncher.activity.SplashActivity`（落地后 resumed 为 `.IndexActivity`，Splash 内部跳转）。
- 写的属性：`persist.service.homepage.pkg/.cls`、`persist.service.model.pkg/.cls`、`persist.sys.custom.pkg/.cls`，全部指向当贝。
- 实测重启后：开机直接进当贝 IndexActivity；按 KEYCODE_HOME 留在当贝；payload 日志显示 +15s、+30s re-applied。
- 守护 root 通道（第十节）重启后仍在，可随时回滚。

### 11.3 待办 / 可加固项
- 当贝仍是用户应用：`codePath=/data/app/com.dangbei.tvlauncher-1.apk`，flags 无 SYSTEM，可在设置里被卸载/被清理。可选：提升为 `/system/vendor/app` 系统应用 + 留 `/system/etc` 底包由 payload 兜底恢复。`/system` 剩 275M，APK 5.76M，空间充足。
- 本机 busybox 无 sed（sed_rc=127），XML 改动在本地改好后整体 cp 回 `/system`，不要在设备上做文本替换。
- 回滚：`固化/revert.sh`（root 执行）恢复钩子/XML/清属性；备份在 `备份_8S48Z/`。

## 十二、2026-12-30 下午晚：系统应用加固完成 + 开机先闪原厂桌面的原因定位

### 12.1 加固结果（已验收）
- 首次把当贝放进子目录 `/system/vendor/app/DangbeiLauncher/DangbeiLauncher.apk` 无效：4.4 包管理器**只扫描 /system/vendor/app 下的平铺 APK**（原厂 SkyMovie.apk 等同级平铺），子目录不识别，重启后 codePath 仍 /data/app、flags 无 SYSTEM。
- 改为平铺 `/system/vendor/app/DangbeiLauncher.apk` 后重启验收：`dumpsys package com.dangbei.tvlauncher` → codePath/resourcePath=`/system/vendor/app/DangbeiLauncher.apk`，flags 含 **SYSTEM**，userId 10026，versionCode 55/8.8.1.8。**卸载保护落地**。
- 底包 `/system/etc/dangbei_base.apk`（5,760,516B，root:root 644）由 payload 兜底恢复。
- 注意：`adb shell reboot` 在本机 shell uid=2000 下实际进入关机/待机而非重启，两次如此；固化文件在 /system 断电不丢，验收靠用户手动拔电冷启动。

### 12.2 “开机先看到原厂桌面、过一会才到当贝”的原因
- logcat 开机早期：`START u0 {act=android.intent.action.MAIN cat=[android.intent.category.HOME.CC] flg=0x10000000 cmp=com.tianci.movieplatform/...HomePageActivity} from pid 0`。
- 原厂 HomePageActivity 过滤器：action `coocaa.intent.action.HOME` + 类别 `android.intent.category.HOME.CC`（私有）+ DEFAULT；当贝 SplashActivity 过滤器：MAIN + LAUNCHER/HOME/DEFAULT/MONKEY，**未声明 HOME.CC / HOME.TC**。
- 即：框架开机第一次选桌面走的是私有 HOME.CC 解析，能匹配的只有原厂桌面；当贝只匹配标准 HOME，早期解析不到。开机后主页键 / 二次进入才走 persist.service.homepage.* 属性路径落到当贝。
- 已排查所有残留来源：persist.service.homepage/model/custom.* 全指当贝；general_config.xml DEFAULT_HOMEPAGE=当贝；com.tianci.system/system_data.xml 无存 movieplatform 组件（仅 `boot_start_home_page=true`）；无 preferred-activity 记录。
- services.dex（services.jar）内可定位串：`android.intent.category.HOME.CC`、`HOME.TC`、`persist.service.homepage.pkg`、`persist.sys.skylauncher.support`、`sky_launcher`、`skylauncher support:`。

### 12.3 消除早期闪原厂桌面的可选路线（未实施）
- 路线 A（社区常用）：重打包当贝 APK，给 SplashActivity 的过滤器再加 action `coocaa.intent.action.HOME` + 类别 `HOME.CC`/`HOME.TC`，使私有 CC 解析也能落到当贝；作为系统应用放 /system/vendor/app。需 JDK + apktool/baksmali + aapt2/d8/apksigner 重签。
- 路线 B：另做一个极简“跳转 stub”系统应用，声明 HOME.CC/HOME.TC 过滤器，onCreate 直接 start 当贝 Splash 后 finish；但与原厂在 CC 解析中的优先级不确定，可能仍被原厂压过。
- 路线 C：框架侧把 HOME.CC 解析改为标准 HOME（改 framework.jar/services.jar，风险高，不在建议范围）。
- 本机已有：Android Studio JBR java（`D:\Program Files\Android\Android Studio\jbr\bin\java.exe`，OpenJDK 25）、SDK build-tools（aapt2/d8/apksigner/zipalign，D:\Android\Sdk\build-tools）；缺 baksmali/apktool。

### 12.4 本轮顺手修正
- payload 兜底恢复路径由旧子目录写法改为平铺 `/system/vendor/app/DangbeiLauncher.apk`（fix_payload.sh 已覆盖部署，root:root 755）。

### 12.5 路线 A 实施：重打包当贝 APK 补 HOME.CC 过滤器（已部署，待冷启动验收）
- 原厂 HomePageActivity 过滤器（aapt2 dump SkyMovie.apk 确认）：action `android.intent.action.MAIN` + `coocaa.intent.action.HOME`，类别 `android.intent.category.HOME.CC` + `DEFAULT`（**无 HOME.TC**）。
- 工具链：Android Studio JBR java（`D:\Program Files\Android\Android Studio\jbr\bin\java.exe`，OpenJDK 25）；SDK build-tools 37.0.0（aapt2/dexdump/zipalign/apksigner）；apktool 3.0.3（`C:\adb_fw\apktool.jar`，GitHub iBotPeaches/Apktool v3.0.3）；Python 3.13 备用。
- 流程：apktool d 解包 → 改 `AndroidManifest.xml` 的 SplashActivity intent-filter，加 `<action android:name="coocaa.intent.action.HOME"/>` 和 `<category android:name="android.intent.category.HOME.CC"/>`（保留原 LAUNCHER/HOME/DEFAULT/MONKEY）→ apktool b 回编译 → keytool 生成 keystore（alias=db，口令 android）→ zipalign 4 对齐 → apksigner v1+v2 签名。
- 校验：原始/重建 classes.dex class_defs_size 均 5739（无丢类）；res 条目 719 一致；apksigner verify 显示 v1(JAR)=true、v2=true；badging 包名 `com.dangbei.tvlauncher` versionCode 55 / 8.8.1.8，入口 SplashActivity，与原包一致。
- 部署：root 通道 `deploy_patched.sh` 把补丁包铺到 `/system/vendor/app/DangbeiLauncher.apk` 和 `/system/etc/dangbei_base.apk`（root:root 644，5,767,428B）；电视侧旧原厂包备份在 `/data/local/tmp/backup_system_dangbei.apk`（5,760,516B）；PC 原始签名包在 `备份_8S48Z/com.dangbei.tvlauncher-1.apk`。
- 注意：补丁包用自签密钥（与原包签名不同），不能 `pm install -r` 覆盖（INSTALL_PARSE_FAILED_INCONSISTENT_CERTIFICATES，pm clear 也消不掉系统包签名记录）；只能直接替换系统包，冷启动由 PM 重新登记。
- **待冷启动验收**：① 开机是否直接落当贝（不再先闪原厂）；② HOME.CC 解析中当贝是否压过 movieplatform（两者现都声明 HOME.CC，优先级不确定；若出选择器或仍进原厂，下一步考虑禁用 movieplatform 的 HomePageActivity 组件，而非整个包）。
- 产物：`固化/dangbei_patched.apk`（签名补丁包）、`固化/db.keystore`（自签密钥）、`固化/deploy_patched.sh`；解包目录 `C:\adb_fw\db\decoded`。

### 12.6 冷启动验收结果与“桌面选择器”处理
- 冷启动后：补丁包被 PM 正常登记（pm list 含 tvlauncher，flags=SYSTEM，codePath 系统分区），当贝可启动，主页键回当贝；dumpsys 显示 SplashActivity 过滤器已带 action `coocaa.intent.action.HOME` + 类别 `HOME.CC`。
- 但本次开机日志出现 `ResolverActivity`（桌面选择器）：HOME.CC 解析候选 = 当贝 SplashActivity + 原厂 HomePageActivity，二者并列；选择器记录了“默认=当贝”（mAlways=true），**但没写进 packages.xml**（文件里无 `<preferred-activities>` 区块，PM 未落盘），下次重启可能再弹选择器。
- 处理：在 `/data/system/packages.xml` 的 `<last-platform-version>` 后手写 `<preferred-activities>` 块，把 MAIN/HOME.CC/DEFAULT 显式钉到 `com.dangbei.tvlauncher/.activity.SplashActivity`。packages.xml 属主 system:system、权限 660，SELinux Disabled。部署脚本 `固化/deploy_pref.sh`，设备侧旧包备份 `/data/local/tmp/packages.xml.orig`，PC 备份 `C:\adb_fw\packages_orig_backup.xml`。
- **待再次冷启动确认**：不再弹选择器、直接进当贝。若 packages.xml 记录不被该固件 PM 采纳（仍弹选择器），退路：只禁用 movieplatform 的 HomePageActivity 组件（不卸不禁整个包），使当贝成为 HOME.CC 唯一匹配。
- 注意：守护 execvp 不走 shell，不能用 `sh -c "..."` 和引号/&&；一律推脚本到 /data/local/tmp 再 `shellexec sh /data/local/tmp/x.sh`。
