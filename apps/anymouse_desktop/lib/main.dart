import 'package:anymouse_platform/anymouse_platform.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const AnymouseApp());

class AnymouseApp extends StatelessWidget {
  const AnymouseApp({
    super.key,
    this.platform = const MethodChannelAnymousePlatform(),
  });

  final AnymousePlatform platform;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'anymouse',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Microsoft YaHei',
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff225bd7)),
        scaffoldBackgroundColor: const Color(0xfff5f7fa),
      ),
      home: Workspace(platform: platform),
    );
  }
}

class Workspace extends StatefulWidget {
  const Workspace({super.key, required this.platform});
  final AnymousePlatform platform;

  @override
  State<Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<Workspace> {
  static const labels = ['设备布局', '切换设置', '快捷键', '连接诊断'];
  static const icons = [
    Icons.desktop_windows_outlined,
    Icons.tune,
    Icons.keyboard_outlined,
    Icons.monitor_heart_outlined,
  ];
  int selected = 0;
  PlatformCapabilities? capabilities;
  bool loading = true;
  bool queryFailed = false;

  @override
  void initState() {
    super.initState();
    queryCapabilities();
  }

  Future<void> queryCapabilities() async {
    try {
      final result = await widget.platform.getCapabilities();
      if (!mounted) return;
      setState(() {
        capabilities = result;
        loading = false;
        queryFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        capabilities = null;
        loading = false;
        queryFailed = true;
      });
    }
  }

  String get capabilityText {
    if (loading) return '正在查询平台能力…';
    if (queryFailed) return '平台接口不可用，请检查插件注册和原生构建。';
    final value = capabilities!;
    return '平台：${value.platform}\n'
        '原生代理：${value.agentConnected ? "已连接" : "未连接"}\n'
        '输入捕获：${value.canCapture ? "可用" : "未实现"}\n'
        '输入注入：${value.canInject ? "可用" : "未实现"}\n'
        'UAC 控制：${value.canControlUac ? "可用" : "未启用"}';
  }

  Widget content() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          labels[selected],
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        const Text('Windows 首发 · 固定单主控 · 受控机本地键鼠优先'),
        const SizedBox(height: 24),
        if (selected == 0)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.desktop_windows_outlined, size: 48),
                  SizedBox(height: 16),
                  Text('本机工作空间'),
                  SizedBox(height: 8),
                  Text('尚未接入设备发现与原生代理。连接真实设备后显示屏幕布局。'),
                  SizedBox(height: 16),
                  Tooltip(
                    message: '设备发现与配对将在 M0 后续实现',
                    child: FilledButton(onPressed: null, child: Text('添加设备')),
                  ),
                ],
              ),
            ),
          ),
        if (selected == 1)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                '默认边缘停留 150 ms。受控机本地操作期间丢弃远程输入，'
                '本地释放并静默满 1 秒后恢复；本地输入不改变主控角色。',
              ),
            ),
          ),
        if (selected == 2)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('快捷键尚未注册。Ctrl + Alt + Del 始终由本机 Windows 处理。'),
            ),
          ),
        if (selected == 3) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(capabilityText),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: loading
                  ? null
                  : () {
                      setState(() => loading = true);
                      queryCapabilities();
                    },
              child: const Text('重新查询'),
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Text('当前为工程骨架，不捕获或转发真实键鼠。'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 800;
        return Scaffold(
          appBar: AppBar(title: const Text('anymouse')),
          body: Row(
            children: [
              if (wide) ...[
                NavigationRail(
                  selectedIndex: selected,
                  onDestinationSelected: (value) =>
                      setState(() => selected = value),
                  labelType: NavigationRailLabelType.all,
                  destinations: List.generate(
                    labels.length,
                    (index) => NavigationRailDestination(
                      icon: Icon(icons[index]),
                      label: Text(labels[index]),
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),
              ],
              Expanded(child: content()),
            ],
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: selected,
                  onDestinationSelected: (value) =>
                      setState(() => selected = value),
                  destinations: List.generate(
                    labels.length,
                    (index) => NavigationDestination(
                      icon: Icon(icons[index]),
                      label: labels[index],
                    ),
                  ),
                ),
        );
      },
    );
  }
}
