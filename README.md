# anymouse

面向 Windows 的局域网键鼠共享应用。首发 Windows 10 1809 x64 与 Windows 11 x64，Flutter 提供界面，C++ 提供公共核心，Windows 差异封装为 Flutter 平台插件。

## 当前状态

当前仓库处于 M0 工程骨架阶段。保留了已确认的 [PRD](PRD.md)、[开发方案](tech-stack.md)、[验收用例](test-cases.md) 和 [可点击原型](prototype/index.html)。

- C++ 公共核心已实现纯逻辑输入策略：受控机不转发本地输入、主控不接收远程注入、本地操作优先、按键松开后静默 1 秒才允许远程、断线和手动暂停时拒绝远程输入。
- Windows 插件已定义能力查询接口，初始能力均为未实现或未连接；Flutter 工程提供导航、未连接状态和能力诊断壳。
- 原生代理目前只有可构建的入口。真实 IPC、设备发现、网络传输、键鼠捕获与注入、托盘常驻、UAC、安装包尚未实现。关闭 Flutter 后后台会话继续运行是后续验收目标。

## 目录

```text
apps/anymouse_desktop/       Flutter 桌面应用与 Windows runner
packages/anymouse_platform/  Dart 平台接口与 Windows C++ 插件
native/core/                不依赖 Flutter 的 C++20 公共核心
native/agent/               原生代理入口
scripts/                    构建、检查脚本
prototype/                  已确认的 HTML 交互原型和截图
```

平台插件只处理配置、能力及会话状态接口。逐个键鼠事件由原生代理处理，后续 macOS 通过相同平台边界适配，首发不包含 macOS。

## 构建 C++ 核心

需要 CMake 3.24+、Visual Studio C++ 桌面开发工具和 Windows SDK。无需 Flutter SDK，也无需下载第三方 C++ 库。

```powershell
cmake --preset native
cmake --build --preset native-debug
ctest --preset native-debug
.\build\native\native\agent\Debug\anymouse_agent.exe --version
```

默认使用 CMake 在本机发现的编译器。也可从对应开发者终端显式选择生成器。

## Flutter 开发

项目跟随官方 stable 通道，当前固定 **Flutter 3.50.4 / Dart 3.14.4**。版本、官方修订号和下载校验值见 [toolchain.json](toolchain.json)，轻量版本标识见 [.flutter-version](.flutter-version)。最低 Windows 版本的实际兼容性仍需真机验证。

SDK 根目录为 `D:\SDKs`，缓存根目录为 `D:\cache`。安装脚本默认选择项目固定版本，校验官方 SHA-256 后并行安装，不覆盖其他 SDK。

```powershell
.\scripts\flutter-sdk.ps1 -Action Install -SetUserEnvironment
. .\scripts\flutter-env.ps1
```

```powershell
. .\scripts\flutter-env.ps1
flutter doctor -v
.\scripts\check.ps1 -IncludeFlutter
cd apps\anymouse_desktop
flutter run -d windows
```

`check.ps1` 默认只验证 C++。附加 `-IncludeFlutter` 时自动选择固定 SDK，检查版本和格式、解析本地插件依赖并运行 Flutter 分析、测试和 Windows Debug 构建。验证脚本不安装 SDK；安装操作由 `flutter-sdk.ps1 -Action Install` 显式执行。

Flutter 生成的缓存和插件注册文件不提交。应用已生成 `pubspec.lock`，与源码一起纳入版本管理，以锁定实际测试的依赖。

本机已通过 Flutter 3.50.4 的平台插件/应用分析、4 项 Dart/Widget 测试、Windows Debug 构建及窗口启动检查。C++ 核心构建及 17 条输入策略断言也已通过。真实跨设备控制和 Win10 1809 兼容性仍需 M0 真机验证。

按需手动检查官方 stable，升级前运行完整验证，旧版 SDK 保留用于回退。目录和升级步骤见 [Flutter 工具链维护](docs/flutter-toolchain.md)。

## 开发约束

1. 设备组固定单主控，受控机本地键鼠只作用于本机，不能反控主控机。
2. 本地活跃时丢弃远程输入，恢复后不回放；输入策略与 Win32 实际钩子、按键清理仍需集成验证。
3. 默认安全失败：代理未连接或能力未实现时，不显示“可控制”。
4. 首个提交不引入自研加密。TLS、配对协议和系统权限路径按 M0 计划独立验证。
5. 浏览器调试配置、证书、凭据、SDK 缓存和构建产物不进入 Git。

尚未绑定远程托管地址；本地仓库可以在确定托管平台后添加 remote。
