# Flutter 工具链维护

## 当前基线

- Flutter：3.50.4 stable，官方发布于 2026-12-21。
- Dart：3.14.4，随 Flutter 分发，不单独安装。
- Windows SDK 包：官方 `flutter_windows_3.50.4-stable.zip`。
- C++：C++20；语言标准不随 Flutter 小版本自动改变。
- 官方发布清单：<https://storage.googleapis.com/flutter_infra_release/releases/releases_windows.json>。
- 项目版本依据为根目录 `toolchain.json`；`.flutter-version` 保持相同版本。`pubspec.yaml` 的下界跟随已采用的基线，实际执行的 SDK 由脚本校验。

## SDK 与缓存目录

| 路径 | 内容 |
|---|---|
| `D:\SDKs\flutter\3.50.4` | 当前 Flutter SDK 源码和命令 |
| `D:\cache\downloads\flutter` | 官方 SDK 安装压缩包 |
| `D:\cache\flutter\3.50.4` | 对应版本的 Dart、引擎和 Flutter 工具缓存 |
| `D:\cache\pub` | Dart / Flutter 包缓存，用户变量 `PUB_CACHE` |
| `D:\cache\tmp` | 仓库脚本启动的 Flutter 进程临时目录 |
| `D:\cache\anymouse\flutter-update.json` | 手动检查结果 |

Flutter 要求从自身 `bin\cache` 读取缓存，安装脚本通过目录联接将它指向 `D:\cache\flutter\<版本>`，不依赖未受支持的缓存环境变量。每个 SDK 对应独立引擎缓存。

`-SetUserEnvironment` 只配置用户级 `FLUTTER_ROOT`、`PUB_CACHE` 和 PATH，不修改系统级配置，不迁移已有 Node/NuGet 缓存，也不改变全局 TEMP/TMP。新终端或重启 IDE 后使用新的 PATH；当前 PowerShell 可点引用 `flutter-env.ps1` 立即生效。

项目的 `build`、`.dart_tool` 和 Windows `ephemeral` 是与源码绑定的构建输出，继续留在项目目录并由 Git 忽略。Flutter 的少量用户设置也可能保存在用户配置目录；缓存根目录不等于所有配置文件的位置。

## 安装与检查

```powershell
# 安装项目固定版本；校验 SHA-256；已有 SDK 不覆盖。
.\scripts\flutter-sdk.ps1 -Action Install -SetUserEnvironment

# 当前终端使用固定版本与 D 盘缓存。
. .\scripts\flutter-env.ps1
flutter --version
flutter doctor -v

# C++、Dart 格式、平台插件和应用分析/测试、Windows Debug 构建。
.\scripts\check.ps1 -IncludeFlutter
```

首发只需要 Windows 桌面工具链。Android Studio、Android SDK、Java、Xcode 不属于本轮安装范围；`doctor` 对未安装移动平台工具的提示不应被当成 Windows 构建失败。

本机安装核验（2026-12-29）：Flutter 3.50.4、Dart 3.14.4 和官方修订号匹配，`bin\cache` 联接指向指定的 D 盘目录。`flutter doctor -v` 的 Flutter、Windows、Visual Studio 和网络项均通过；Visual Studio Community 2026 18.13.2，Windows SDK 10.0.26100.0。未安装 Android SDK。

本机工程验证结果：

- C++ 核心与代理编译通过，CTest 通过（17 条输入策略断言）。
- 平台插件与应用 `flutter analyze` 均无问题。
- 平台通道测试 2 项、应用 Widget 测试 2 项全部通过。
- `flutter build windows --debug` 成功，产物位于 `apps/anymouse_desktop/build/windows/x64/runner/Debug/anymouse_desktop.exe`。
- 在本机启动 Debug 产物，约 2.4 秒创建标题为 `anymouse` 的窗口，窗口有响应；测试结束后已关闭本次启动的进程。
- 应用实际依赖已记录在 `apps/anymouse_desktop/pubspec.lock`，应与源码一起提交。

上述结果覆盖本机工程构建与启动，不代表真实跨设备键鼠、UAC 或 Win10 1809 真机验收已经完成。

## Flutter 直接依赖

| 包 | 约束 / 来源 | 用途 |
|---|---|---|
| `flutter` | SDK | 基础框架、平台通道 |
| `material_ui` | `^1.14.0`，官方 `flutter/packages` | Material 界面组件 |
| `anymouse_platform` | 本地包 `0.1.0` | Windows C++ 平台插件 |
| `flutter_test` | SDK，开发依赖 | 插件与 Widget 测试 |

Flutter 3.50 已弃用旧的 `package:flutter/material.dart` 导入入口。界面按 SDK 官方模板迁移到 `package:material_ui/material_ui.dart`，并显式声明官方 Material 包；平台插件本身不依赖界面包。间接依赖的实际版本以应用 `pubspec.lock` 为准。

## 手动检查 stable

按需手动检查，不注册定时任务。检查只读取官方清单，不改动项目代码、SDK 或依赖；需要保存报告时使用报告脚本。

```powershell
# 立即检查。
.\scripts\flutter-sdk.ps1 -Action Check

# 手动检查并生成报告。
.\scripts\check-flutter-update.ps1

# 随时查看报告。
Get-Content D:\cache\anymouse\flutter-update.json
```

## 升级步骤

1. 需要升级时手动检查 stable，并查看官方 breaking changes、Windows 平台支持变化。
2. 用 `flutter-sdk.ps1 -Action Install -Version latest` 并行安装候选 stable。它不修改项目版本，也不切换用户 PATH。
3. 用候选版本执行 `check.ps1 -IncludeFlutter -FlutterVersion <版本>`。检查原生插件、输入核心、Widget、Windows 构建和 Win10/Win11 真机。
4. 通过后更新 `toolchain.json` 中的版本、Dart 版本、修订号、日期、归档和 SHA-256，同时更新 `.flutter-version` 与两个 `pubspec.yaml` 的基线。解析依赖并提交应用 `pubspec.lock`，再次执行默认检查。
5. 用 `flutter-sdk.ps1 -Action Install -SetUserEnvironment` 激活已采用的版本。保留旧 SDK；需要回退时恢复项目版本文件和锁文件，再重新选择旧版本。

不要直接在固定版本目录执行 `flutter upgrade`：它会改变目录内容而保留旧目录名，使版本标识失真。SDK 升级和第三方包升级分别验证；`flutter pub upgrade` 不属于版本检查动作。
