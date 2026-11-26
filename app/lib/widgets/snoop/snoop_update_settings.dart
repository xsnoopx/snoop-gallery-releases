import 'package:aves/services/common/services.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/settings/common/tiles/sub_page.dart';
import 'package:aves/widgets/settings/settings_definition.dart';
import 'package:aves/widgets/snoop/snoop_update_dialog.dart';
import 'package:material_ui/material_ui.dart';

const _gold = Color(0xFFFFC42E);
const _dim = Color(0xFFA29BB5);

class SnoopUpdateSection extends SettingsSection {
  @override
  String get key => 'snoop_update';

  @override
  Widget icon(BuildContext context) => const Icon(Icons.system_update_outlined, color: _gold);

  @override
  String title(BuildContext context) => 'Atualizações';

  @override
  Future<List<SettingsTile>> tiles(BuildContext context) async => [SettingsTileSnoopUpdate()];
}

class SettingsTileSnoopUpdate extends SettingsTile {
  @override
  List<String> get settingKeys => const [];

  @override
  String title(BuildContext context) => 'Atualizações';

  @override
  Widget build(BuildContext context) => SettingsSubPageTile(
    title: (_) => 'Atualizações',
    subtitle: (_) => const Text('Versão instalada e checagem manual'),
    routeName: SnoopUpdateSettingsPage.routeName,
    builder: (_) => const SnoopUpdateSettingsPage(),
  );
}

class SnoopUpdateSettingsPage extends StatefulWidget {
  static const routeName = '/settings/snoop_update';

  const new({super.key});

  @override
  State<SnoopUpdateSettingsPage> createState() => _SnoopUpdateSettingsPageState();
}

class _SnoopUpdateSettingsPageState extends State<SnoopUpdateSettingsPage> {
  String? _version;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await deviceService.getPackageInfo();
      if (!mounted) return;
      setState(() => _version = info.version);
    } catch (_) {}
  }

  Future<void> _check() async {
    if (_checking) return;
    setState(() => _checking = true);
    await checkSnoopUpdate(context, manual: true);
    if (!mounted) return;
    setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) {
    return AvesScaffold(
      appBar: AppBar(title: const Text('Atualizações')),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'O Snoop Gallery procura uma versão nova ao abrir e, quando encontra, oferece o download e a instalação do APK assinado pelo próprio app.',
              style: TextStyle(color: _dim, fontSize: 13),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.smartphone, color: _gold),
            title: const Text('Versão instalada'),
            subtitle: Text(_version ?? '…'),
          ),
          ListTile(
            leading: const Icon(Icons.cloud_download_outlined, color: _gold),
            title: const Text('Verificar atualizações'),
            subtitle: Text(_checking ? 'Verificando…' : 'Consulta o release mais recente'),
            trailing: _checking
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.chevron_right),
            onTap: _checking ? null : _check,
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Text(
              'Se o Android avisar sobre instalação de app desconhecido, permita a instalação para o Snoop Gallery em Ajustes > Apps > Snoop Gallery > Instalar apps desconhecidos.',
              style: TextStyle(color: _dim, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
