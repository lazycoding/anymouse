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

需要已配置 Windows 桌面开发环境的 Flutter 稳定版。`pubspec.yaml` 声明的是最低语法兼容范围，发布所用 SDK 须经 M0 验证后固定。最低 Windows 版本的实际兼容性尚未验证。

```powershell
flutter doctor -v
.\scripts\check.ps1 -IncludeFlutter
cd apps\anymouse_desktop
flutter run -d windows
```

`check.ps1` 默认只验证 C++。附加 `-IncludeFlutter` 时解析本地插件依赖并运行 Flutter 分析、Widget 测试和 Windows Debug 构建。Flutter SDK 由开发者安装；脚本不会安装 SDK 或修改系统配置。

Flutter 生成的缓存和插件注册文件不提交。应用解析依赖后的 `pubspec.lock` 应纳入后续提交，以锁定实际测试的依赖。

## 开发约束

1. 设备组固定单主控，受控机本地键鼠只作用于本机，不能反控主控机。
2. 本地活跃时丢弃远程输入，恢复后不回放；输入策略与 Win32 实际钩子、按键清理仍需集成验证。
3. 默认安全失败：代理未连接或能力未实现时，不显示“可控制”。
4. 首个提交不引入自研加密。TLS、配对协议和系统权限路径按 M0 计划独立验证。
5. 浏览器调试配置、证书、凭据、SDK 缓存和构建产物不进入 Git。

尚未绑定远程托管地址；本地仓库可以在确定托管平台后添加 remote。
