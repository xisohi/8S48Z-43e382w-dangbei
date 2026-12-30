# 创维 8S48Z_E382W（MStar / Android 4.4.4）root、装第三方软件与桌面固化教程

> 本教程在本机实测整理：设备 `192.168.1.68:5555`，型号 `8S48Z_E382W`，设备名 `sky338_8s48Z`，MStar（硬件名 messi），Android 4.4.4（API 19），armeabi-v7a 32 位，1280×720。
> 适用前提：同机芯 `8S48Z` / `E382W`、同固件 `KTU84P / 018.005.280`、MStar 32 位。**其他机芯/固件不要直接套用**，动手前先按第 1 节核对型号。
> 状态：root 通道、第三方安装、当贝桌面固化均已实测落地；**第 8 节系统精简仅完成侦察，尚未执行任何禁用/删除**。
> 操作纪律：只读侦察可自行进行；任何写入 `/system`、禁用/删除系统应用、重启、刷机操作，必须先列清单并经本人明确指令后再做。

---

## 0. 本机实测最终状态

- 当贝桌面 `com.dangbei.tvlauncher`（8.8.1.8 / versionCode 55）已固化为**系统应用**，开机/主页键落到当贝。
- 已装普通第三方应用（`/data/app`）：

| 包名 | 说明 |
|---|---|
| `com.dangbeimarket` | 当贝市场 6.0.8.1（versionCode 60081） |
| `com.coocaa.guard` | 白名单管家（安装/升级白名单工具） |
| `com.lizongying.mytv0` | MyTV 直播 |
| `com.github.tvbox.osc.xhystv` | XHYSTV 影视（36.2M 原生库包，本机曾加载崩溃，慎用） |

- 原厂桌面 `com.tianci.movieplatform`（`/system/vendor/app/SkyMovie.apk`）全程保留，作为回退底座。
- 本机没有常驻 `su`：shell 身份是 `uid=2000(shell)`，root 只通过第 4 节的守护套接字通道执行。

## 1. 动手前核对机型（必做）

电脑和电视同一局域网，网络 ADB 端口 5555。先连：

```powershell
adb connect 192.168.1.68:5555
adb -s 192.168.1.68:5555 shell "getprop ro.product.model; getprop ro.product.device; getprop ro.build.version.release; getprop ro.product.cpu.abi; getprop ro.build.display.id"
```

核对清单（任一项对不上就不要继续）：

| 项 | 本机值 |
|---|---|
| 机芯/面板号 | `8S48Z_E382W` |
| 设备名 | `sky338_8s48Z` |
| 系统 | Android 4.4.4，API 19 |
| 芯片/架构 | MStar messi，armeabi-v7a 32 位 |
| 构建 | `KTU84P 018.005.280`，userdebug/test-keys |
| 分辨率 | 1280×720 |

身份核对（此时仍是普通 shell）：

```powershell
adb -s 192.168.1.68:5555 shell id
# 预期：uid=2000(shell) gid=2000(shell)
```

分区占用基准（实测，2026-12-30）：

| 分区 | 大小 | 已用 | 剩余 |
|---|---|---|---|
| `/system` | 677.1M | 412.9M | 264.2M |
| `/data` | 1.9G | 384.0M | 1.5G |
| `/cache` | 45.2M | 44.0K | 45.2M |
| `/tvservice` | 94.4M | 38.3M | 56.1M |
| `/tvconfig` | 15.7M | 8.2M | 7.5M |
| `/tvdatabase` | 15.7M | 1.6M | 14.1M |
| `/tvcustomer` | 74.7M | 2.1M | 72.7M |

## 2. 工具与环境限制

### 2.1 PC 工具（本机实际路径）

- adb：`D:\Android\Sdk\platform-tools\adb.exe`（或 PATH 中 adb）
- aapt：`D:\Android\Sdk\build-tools\37.0.0\aapt.exe`
- JBR java：`D:\Program Files\Android\Android Studio\jbr\bin\java.exe`
- apktool：`C:\adb_fw\apktool.jar`（3.0.3）
- 解包/签名临时目录：`C:\adb_fw\`（ASCII 路径）

### 2.2 本机 shell / busybox 限制（踩过坑）

- 无 `sed / head / which / wc / od / xxd / awk / pidof / md5sum`；`grep / ls / df / ls -l` 可用。
- 设备上**不要做文本替换**：XML 在 PC 改好后整体 `cp` 回 `/system`。
- aapt 打不开中文路径：先把 APK 复制到 `C:\adb_fw\` 这类 ASCII 路径再 badging。
- 脚本必须纯 ASCII、LF 换行、无 BOM；否则日志乱码或不执行。
- `cmd` / `resolve-activity` 子命令在本机 4.4 的 pm 上不存在。

## 3. 连接 ADB 与只读侦察命令

```powershell
$d='192.168.1.68:5555'
adb -s $d shell 'df'                                   # 分区占用
adb -s $d shell 'pm list packages -s'                  # 系统应用
adb -s $d shell 'pm list packages -3'                  # 第三方应用
adb -s $d shell 'pm path <包名>'                       # 某包的 codePath（直读，不 dump 全量）
adb -s $d shell 'dumpsys package <包名>' | findstr codePath
```

> 注意：`dumpsys package <包名>` 的输出里 codePath 段落会列出全量 APK 清单，不要逐行当成该包自己的路径；要直读用 `pm path <包名>`。

## 4. Root 通道：`coocaa_guard` 守护套接字提权（核心）

### 4.1 原理

- 开机自启的 root 守护进程：`/system/vendor/bin/coocaa_guard`（ELF32 ARM，root:shell，init 子进程，uid=0 常驻）。
- 它在**抽象命名空间**监听 AF_UNIX 套接字 `@coocaa_guard_ctrl_cmd`（`/proc/net/unix` 可见 LISTEN，不走文件系统路径，目录权限挡不住 shell，SELinux 又 Disabled）。
- 控制报文里有 `shellexec` 命令：守护以 **uid=0(root)** 执行其后的命令。

### 4.2 客户端与调用格式

- 探测客户端：设备侧 `/data/local/tmp/sockprobe`（源码 `probe/sockprobe.c`，NDK armv7 编译）。
- 调用格式（argv 直传，**不要用 `--file`**——该路径有截断 bug，消息会被截到 29 字节）：

```text
/data/local/tmp/sockprobe coocaa_guard_ctrl_cmd shellexec sh /data/local/tmp/<x.sh>
```

- 套接字地址要点：`sun_family=AF_UNIX`；抽象名 `sun_path[0]=0`，名字从 `[1]` 起；connect 的 addrlen 必须 = `offsetof(sun_path)+1+strlen(name)`，不能传整个结构体长度（尾部 0 被当成名字一部分 → `ECONNREFUSED 111`）。
- 报文：一条非空文本，末尾可带换行；守护读完回 2 字节 `ok`（空消息不回，`ok` 不是命令识别标志）。

### 4.3 必须走脚本，不能在报文里写 shell 语法

守护是 `execvp` 直接拆 argv，**不走 `system()` shell**：

- 报文里不能带重定向 `>`、`&&`、引号、管道等 shell 语法（会被当成普通 argv）。
- 多步操作一律：PC 写好 LF 脚本 → `adb push` 到 `/data/local/tmp/x.sh` → 报文 `shellexec sh /data/local/tmp/x.sh`。
- 产物文件默认 `0600 root:root`，shell 读不到；脚本内必须 `chmod 644` 输出文件，再用 adb shell cat 读回。

### 4.4 标准工作流（已验证）

1. PC 写 root 脚本，例如 `root_id.sh`：

```sh
#!/system/bin/sh
LOG=/data/local/tmp/root_id.log
: > $LOG
chmod 644 $LOG
id >> $LOG 2>&1
mount -o remount,rw /system >> $LOG 2>&1
mount | grep system >> $LOG 2>&1
```

2. 推送到设备并发 root 执行：

```powershell
$d='192.168.1.68:5555'
adb -s $d push root_id.sh /data/local/tmp/root_id.sh
adb -s $d shell '/data/local/tmp/sockprobe coocaa_guard_ctrl_cmd shellexec sh /data/local/tmp/root_id.sh'
adb -s $d shell 'cat /data/local/tmp/root_id.log'
```

预期看到 `uid=0(root) gid=0(root)`，且 `/system` 已 remount rw。

> 该通道重启后仍在（守护开机自启），不依赖常驻 su 二进制。`start_telnetd / rcsh` 单发命令在本机未拉起 telnetd，原因未追，不要依赖。

## 5. 安装第三方软件（绕开被白名单拦截的 UI 安装器）

### 5.1 为什么能装上

原厂 UI 安装器（`SkyPackageInstaller`）受安装白名单拦截；`pm install` 走 PackageManager 核心，不经那个 UI 安装器，因此可绕过拦截。库解压到 `/data/app-lib/<pkg>-1/`，次级 dex 解压到 `/data/data/<pkg>/code_cache/secondary-dexes` 并 DexOpt。

### 5.2 安装步骤

```powershell
$d='192.168.1.68:5555'
adb -s $d push dangbeimarket.apk /data/local/tmp/market.apk
adb -s $d shell 'pm install -r -d /data/local/tmp/market.apk'
# 预期：Success
adb -s $d shell 'pm path com.dangbeimarket'
```

参数：`-r` 覆盖重装，`-d` 允许降级。装好后先 `am start` 拉起一次确认主界面正常。

### 5.3 白名单管家 `com.coocaa.guard`

- 作用：把第三方包名加进固件安装器读取的名单；**不在名单内的第三方 App，安装/覆盖升级会被安装器拦截**。
- 本机采用 GitHub 官方备份 `guard.apk`（4,014,298B，MD5 `05B3B643677097725271BB66C4B37EA1`）；另有原配 `guard_tv2.apk`（2,969,501B，MD5 `8BD25FD10D909F5DB530BFB966F54782`）未采用，两份备份勿混用。
- 配置落盘：`/data/data/com.coocaa.guard/shared_prefs/SaveSet.xml`；SDK<24 用 `MODE_WORLD_READABLE`，本机 API19 可读。
- 四个键同值：`installer_whitelist`、`sdialog_whitelist`、`installer_whitelist_tmp`、`thirdapp_whitelist`；JSON 数组项结构 `{packageName, versionCode}`。
- **判定对象是被安装的第三方包，不是安装来源**：当贝市场本身不需要进白名单；市场下载安装别的 App 被拦时，再按那个目标包名补白名单。
- 管家本体和名单都在 `/data`：正常重启不丢；**恢复出厂 / OTA / 清除管家数据会清掉名单**，需重装管家再把包名逐一加回。

### 5.4 两套白名单，不要混

| | 安装/升级白名单 | 自启/后台白名单 |
|---|---|---|
| 管什么 | APK 能否装上、能否覆盖升级 | 已装 App 能否自启、会不会被杀 |
| 入口 | `com.coocaa.guard` | 系统应用启动管理 / SkyRMService 策略 |
| 现象 | 安装/升级被安装器拦截 | 能装上但不自启、后台被清（日志 Boot denial） |

## 6. 系统应用固化的硬坑（实测，先看再动手）

> 这些是把普通 APK 放进 `/system` 前必须知道的限制，避免把软件装成系统应用后打不开。

1. **4.4 包管理器只扫 `/system/vendor/app` 下的平铺 APK**；放进子目录（如 `/system/vendor/app/DangbeiLauncher/xxx.apk`）不被识别，重启后 codePath 仍在 `/data/app`、flags 无 SYSTEM。
2. **系统应用路径不解压 v7a 原生库**：带 `.so` 的包以系统应用身份进 `/system/vendor/app` 后，库不会解压到 `/data/app-lib`；次级 multidex 也有加载风险。
3. **适合固化的包**：纯 Java、单 dex、无 `.so`。对照本机：
   - 当贝桌面 8.8.1.8（纯 Java 单 dex）→ 可固化；
   - 当贝市场（3 套 `.so` + `classes2.dex`）、XHYSTV（原生库包）→ **不要固化为系统应用**，保持用户应用即可。
4. **自签包不能 `pm install -r` 覆盖系统包**：签名不一致报 `INSTALL_PARSE_FAILED_INCONSISTENT_CERTIFICATES`，`pm clear` 也消不掉系统包签名记录；只能直接替换系统 APK，冷启动由 PM 重新登记。

## 7. 默认桌面固化（开机 / 主页键直达当贝）

### 7.1 原厂桌面锁定机制（root 视角已定位）

- 属性：`persist.service.homepage.pkg/.cls`、`persist.service.model.pkg/.cls`、`persist.sys.custom.pkg/.cls`。
- 配置：`/system/pcfg/8S48Z_E382W/config/general_config.xml` 的 `DEFAULT_HOMEPAGE`。
- 开机分支：`/system/etc/bootintent.xml`（file/prop/sp 多分支，最后回退 HOME 属性 activity）。
- 原厂桌面过滤器：MAIN + action `coocaa.intent.action.HOME` + 类别私有 `android.intent.category.HOME.CC` + DEFAULT；当贝只注册标准 HOME，早期 `HOME.CC` 解析不到它。
- 本机实测现象：开机第一次解析走私有 `HOME.CC`，能匹配的只有原厂桌面；开机后主页键 / 二次进入才走 `persist.service.homepage.*` 落到当贝。

### 7.2 开机钩子

- `/init.messi.rc` 里服务 `skyworth-sh /system/bin/sh /system/bin/skyworth_sh.sh`，在 `init.svc.bootanim=stopped` 时由 init 启动，**未指定 user → 默认 root**。
- 原厂 `skyworth_sh.sh` 仅两行：`chmod -R 0700 /data/ccos`、`/system/bin/boa &`。
- 本台没有上一台那种独立 boot-shell 入口，**就用 `skyworth_sh.sh` 作为常驻 root 钩子**。

### 7.3 已部署的固化文件

| 设备路径 | 说明 | 权限 |
|---|---|---|
| `/system/bin/db_home_payload.sh` | 常驻落地脚本：写当贝 home 属性 + 后台 15/30/50/80/120s 延时写回，防固件还原 | root:root 755 |
| `/system/bin/skyworth_sh.sh` | 开机钩子，保留原两行，末尾 source payload | root:root 755 |
| `/system/bin/skyworth_sh.sh.orig` | 原厂钩子备份（回滚用） | root 600 |
| `/system/pcfg/8S48Z_E382W/config/general_config.xml` | `DEFAULT_HOMEPAGE` 已改当贝；`.bak` 为原厂备份 | root:root 644 |
| `/system/etc/dangbei_base.apk` | 当贝底包，payload 兜底恢复 | root:root 644 |
| `/system/vendor/app/DangbeiLauncher.apk` | 当贝系统应用本体（平铺） | root:root 644 |
| `/data/log/db_home_payload.log` | 常驻脚本运行日志 | root |

写的属性：`persist.service.homepage.*`、`persist.service.model.*`、`persist.sys.custom.*`，全部指向当贝组件 `com.dangbei.tvlauncher/com.dangbei.tvlauncher.activity.SplashActivity`（落地后内部跳转 `.IndexActivity`）。

### 7.4 补丁包：补 `HOME.CC` 过滤器（消除早期闪原厂桌面）

原厂桌面靠私有 `HOME.CC` 解析；当贝补丁包给 SplashActivity 过滤器追加：

- action：`coocaa.intent.action.HOME`
- 类别：`android.intent.category.HOME.CC`（保留原 LAUNCHER / HOME / DEFAULT / MONKEY）

流程：apktool 解包 → 改 `AndroidManifest.xml` → 回编译 → keytool 生成 keystore → zipalign 4 对齐 → apksigner v1+v2 签名。校验：classes.dex class_defs 数量、res 条目数与原包一致，`apksigner verify` v1/v2 均 true。

### 7.5 验收（必须拔电冷启动，不能用 `adb reboot`）

> 本机 `adb reboot` / 遥控器重启实际只进红灯待机，**不会自动重启**；验收只能手动拔电冷启动。

1. 冷启动后重连：`adb connect 192.168.1.68:5555`。
2. 开机落点：

```powershell
adb -s $d shell dumpsys activity activities | findstr mResumed
# 预期：mResumedActivity 含 com.dangbei.tvlauncher/.IndexActivity
```

3. 系统包标志：

```powershell
adb -s $d shell dumpsys package com.dangbei.tvlauncher | findstr "codePath flags"
# 预期 codePath=/system/vendor/app/DangbeiLauncher.apk，flags 含 SYSTEM
```

4. 主页键：

```powershell
adb -s $d shell input keyevent KEYCODE_HOME
Start-Sleep -Seconds 3
adb -s $d shell dumpsys activity activities | findstr mResumed
# 预期仍停在当贝
```

### 7.6 已知遗留与退路

- 冷启动可能出现 `ResolverActivity`（桌面选择器）：当贝与原厂并列；该固件 PM **不把“始终使用此桌面”写进 `packages.xml`**，重启可能再弹。
- **不要手写 `packages.xml` 的 `<preferred-activities>` 块**：实测该固件读不进，写错起不来。
- 退路：仅禁用原厂桌面的 `HomePageActivity` **组件**（不卸、不禁整个 `movieplatform`），使当贝成为 `HOME.CC` 唯一匹配。动组件前先备份，且只能在 root 通道执行。

## 8. 系统精简（省空间，侦察完成，未执行）

### 8.1 先分清：禁用不腾空间

- `pm disable-user`：包体保留、可恢复，**不释放 `/system` 空间**；要真正省空间必须删掉 `/system/vendor/app/` 里的 APK 文件。
- 当前 `/system` 剩 264M、`/data` 剩 1.5G，并不紧张；删功能包主要是腾余量、减后台推送。

### 8.2 红线（禁止卸载/整包/组件级禁用）

| 包 / APK | 作用 |
|---|---|
| `com.tianci.movieplatform` / `SkyMovie.apk` | 原厂桌面，动了黑屏只剩信号源、可能进 recovery |
| `com.tianci.tv`、`com.tianci.system`、`com.tianci.ipc`、`com.tianci.user`、`com.mstar.tv.service`、`SkySystemService`、`SkyIPCService`、`SkyUserService`、`SkyDataService`(框架侧) | 系统框架/服务 |
| `com.tianci.setting` / `SkySetting.apk` | 设置 |
| `com.android.packageinstaller` / `SkyPackageInstaller.apk` | 安装器，删了无法装软件 |
| `com.skyworth.tianciime` / `SkyIME.apk` | 输入法 |
| 各 `providers.*`（settings/media/contacts/userdictionary） | 数据 Provider |
| `com.tianci.autoinstaller` / `SkyAutoInstaller.apk`、`SkyAutoPowerOnOffSer.apk` | 开机自装/定时开关机、时间同步 |

### 8.3 可删候选（按大小排序，均在 `/system/vendor/app`）

**第一梯队：家用基本用不到**

| APK | 包名 | 大小 | 用途 |
|---|---|---|---|
| `SkyHotelApp.apk` | `com.skyworth_gz.hotel` | 14.84M | 酒店模式 |
| `SkyBrowser.apk` | `com.skyworth.tv_browser` | 3.15M | 浏览器 |
| `SkyCommonFactory.apk` | `com.coocaa.factory` | 2.36M | 工厂测试 |
| `SkyTaskManager.apk` | `com.tianci.taskmanager` | 1.80M | 任务管理器 |
| `SkyDataService.apk` | `com.tianci.logcatcher` | 0.64M | 日志收集 |
| `SkyTVCaUI.apk` | `com.tianci.tv.ca.external.digitalcaui` | 0.59M | 有线 CA 界面 |

**第二梯队：看使用情况，谨慎**

| APK | 包名 | 大小 | 注意 |
|---|---|---|---|
| `SkyAppStore.apk` | `com.tianci.appstore` | 15.38M | 原厂商店；已有当贝市场，但与 OEM 安装白名单相关，最后再动 |
| `SkyCast.apk` | `com.tianci.de` | 6.17M | 投屏/推送类；不用投屏可删 |
| `SkyLocalMedia.apk` | `com.tianci.localmedia` | 4.79M | 本地媒体播放；不插 U 盘看本地视频可删 |
| `SkyPushService.apk` | `com.tianci.push` | 2.69M | 推送/升级；删了少后台联网 |

**名字有误导，不要删**

- `SkyPayCenter.apk`：实为 `com.coocaa.sky.ccapi`（ccapi 框架服务），不是支付中心。
- `MessageBox.apk`：`com.coocaa.messageprovider`（Provider）。
- `SkyAutoPowerOnOffSer.apk`：`com.skyworth.skygz.timeSync` 时间同步。

### 8.4 推荐流程（每个包都走一遍，等指令后执行）

1. 先把待删 APK 备份到 PC 或 U 盘，保留回滚副本；
2. root 通道 `pm disable-user <包名>` → 拔电冷启动验收桌面、遥控、音量、设置、网络、当贝市场；
3. 确认无异常后，再 remount `/system`、删 APK、回只读；
4. 红线：不动 `movieplatform`、框架服务、安装器、输入法、Provider；**不手写 `packages.xml`**。

## 9. 救砖 / recovery 恢复备忘

> 详细记录见同目录 `第二台_8S48Z\救砖与恢复记录_8S48Z_E382W.md`。

### 9.1 典型故障

开机直接进 recovery，`reboot system now` 后又掉回 recovery，形成循环。recovery 不开 WiFi，网络 ADB（5555）连不上；无 USB 数据线时没有 shell 通道。

### 9.2 进入 recovery（机身物理键）

拔电源 → 按住机身物理键（依次试：`确定` / `待机·电源` / `音量−` / `菜单`）不松手 → 通电；指示灯红转蓝绿、出现英文 recovery 菜单后松手。

### 9.3 双清

`wipe data/factory reset` → 确认；暂不选 `reboot system now`，先准备 U 盘。

### 9.4 U 盘强刷（`MstarUpgrade.bin`）

1. U 盘：**FAT32、USB 2.0、容量 ≤8G、单分区、未做过系统引导盘、无加密**；
2. `MstarUpgrade.bin` 拷到 U 盘**根目录**，文件名必须就是该名；
3. 关机状态插 U 盘；按住触发键再通电，出现“升级中……”或指示灯红蓝交错闪烁后松手；
4. 刷机期间**严禁断电、严禁拔 U 盘**；第一次到 logo 黑一下、再出 logo 即开始升级；
5. 完成后自动重启，第一次开机较慢。

### 9.5 刷前固件核对（对不上不要刷）

机芯 `8S48Z` / `E382W`、设备 `sky338_8s48Z`、Android 4.4.4、`KTU84P / 018.005.280`、MStar 32 位、1280×720。同品牌不同机芯/屏参互刷会黑屏变砖。

> 本地目前**没有**这台机芯的完整强刷包 `MstarUpgrade.bin` 或完整系统镜像；裸镜像（system.img / emmc.img / 整包 dump）不能直接走 U 盘强刷。

## 10. 踩坑与红线汇总

- **不要卸载/禁用原厂桌面 `com.tianci.movieplatform`**：无可用默认桌面时黑屏只剩信号源。
- **不要手写 `packages.xml`**：该固件 PM 不采纳，写错起不来。
- `adb reboot` 本机只进待机/关机，验收一律拔电冷启动。
- 改 `/system` 前先备份原厂配置和入口脚本；回滚脚本见第 11 节。
- 守护 `execvp` 不走 shell：报文里别写 `>`、`&&`、引号；一律推脚本执行。
- 产物文件 `chmod 644` 后再读回。
- `sockprobe --file` 有截断 bug，用 argv 直传。
- 脚本 ASCII / LF / 无 BOM；设备上不做文本替换。
- 恢复出厂 / OTA 会清掉 `/data` 改动（管家、名单、用户应用数据）和部分 `/system` 固化副本；发生后按本教程重做。

## 11. 回滚

### 11.1 回滚桌面固化（root 通道执行 `固化/revert.sh`）

脚本动作：恢复 `skyworth_sh.sh.orig` → 删 `db_home_payload.sh` → 还原 `general_config.xml.bak` → 清 `persist.service.homepage.*`、`persist.service.model.*`、`persist.sys.custom.*` → `/system` 回只读。

```sh
mount -o remount,rw /system
[ -f /system/bin/skyworth_sh.sh.orig ] && cp -f /system/bin/skyworth_sh.sh.orig /system/bin/skyworth_sh.sh
chmod 755 /system/bin/skyworth_sh.sh
rm -f /system/bin/db_home_payload.sh
[ -f /system/pcfg/8S48Z_E382W/config/general_config.xml.bak ] && cp -f /system/pcfg/8S48Z_E382W/config/general_config.xml.bak /system/pcfg/8S48Z_E382W/config/general_config.xml
setprop persist.service.homepage.pkg ""
setprop persist.service.homepage.cls ""
setprop persist.service.model.pkg ""
setprop persist.service.model.cls ""
setprop persist.sys.custom.pkg ""
setprop persist.sys.custom.cls ""
mount -o remount,ro /system
```

### 11.2 回滚单个系统应用

把备份 APK 平铺放回 `/system/vendor/app/<原名>.apk`（root:root 644），删掉对应 `/system/etc` 底包；冷启动由 PM 重新登记。自签补丁包不能 `pm install -r` 覆盖系统包，只能直接替换文件。

## 12. PC 目录与备份对照

项目根：`创维电视_root钩子\第二台_8S48Z\`

| 路径 | 用途 |
|---|---|
| `侦察笔记_8S48Z_E382W.md` | 机型 / root / 固化全过程详录（含套接字协议、钩子、补丁包细节） |
| `救砖与恢复记录_8S48Z_E382W.md` | recovery 救砖、U 盘强刷、备份核对清单 |
| `固化\promote2.sh` | 用户应用提升为平铺系统应用 + 底包兜底 |
| `固化\revert.sh` | 回滚桌面固化 |
| `固化\revert_apk.sh` | 回滚单个系统应用 APK |
| `固化\dangbei_patched.apk` | 自签加固当贝补丁包（5,767,428B） |
| `固化\db.keystore` | 补丁包自签密钥 |
| `固化\deploy_patched.sh` / `deploy_pref.sh` | 补丁包 / 偏好记录部署脚本 |
| `备份_8S48Z\com.dangbei.tvlauncher-1.apk` | 原厂签名当贝桌面备份（5,760,516B） |
| `备份_8S48Z\general_config.xml` | 原厂主页/通道配置 |
| `probe\sockprobe` / `probe\sockprobe.c` | root 探测客户端及源码 |
| `probe\fw\framework.jar`、`probe\init.messi.rc`、`probe\init.rc` | framework 存档与开机 rc 原件 |
| `..\guard_apk\guard.apk` | 白名单管家官方备份（4,014,298B），父级目录 |
| `guard_tv2.apk` | 原配管家备份（2,969,501B，未采用） |
| `dangbeimarket.apk` | 当贝市场 6.0.8.1 安装包 |

> 早期逆向分析用的脚本、反汇编、字符串导出等中间产物已在目录清理时删除；结论以本文档和两份笔记为准。
