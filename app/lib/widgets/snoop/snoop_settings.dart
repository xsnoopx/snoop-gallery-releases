import 'package:aves/model/source/collection_source.dart';
import 'package:aves/services/snoop_lock_controller.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/settings/common/tiles/sub_page.dart';
import 'package:aves/widgets/settings/settings_definition.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

const _gold = Color(0xFFFFC42E);
const _dim = Color(0xFFA29BB5);
const _danger = Color(0xFFFF6B6B);

class SnoopSection extends SettingsSection {
  @override
  String get key => 'snoop';

  @override
  Widget icon(BuildContext context) => const Icon(Icons.lock_outline, color: _gold);

  @override
  String title(BuildContext context) => 'Modo Privativo';

  @override
  Future<List<SettingsTile>> tiles(BuildContext context) async => [SettingsTileSnoopLock()];
}

class SettingsTileSnoopLock extends SettingsTile {
  @override
  List<String> get settingKeys => const [];

  @override
  String title(BuildContext context) => 'Modo Privativo';

  @override
  Widget build(BuildContext context) => SettingsSubPageTile(
    title: (_) => 'Modo Privativo',
    subtitle: (_) => const Text('Cadeado, escopo e senha'),
    routeName: SnoopLockSettingsPage.routeName,
    builder: (_) => const SnoopLockSettingsPage(),
  );
}

class SnoopLockSettingsPage extends StatefulWidget {
  static const routeName = '/settings/snoop_privative';

  const SnoopLockSettingsPage({super.key});

  @override
  State<SnoopLockSettingsPage> createState() => _SnoopLockSettingsPageState();
}

class _SnoopLockSettingsPageState extends State<SnoopLockSettingsPage> {
  @override
  void initState() {
    super.initState();
    snoopLock.load();
  }

  @override
  Widget build(BuildContext context) {
    return AvesScaffold(
      appBar: AppBar(title: const Text('Modo Privativo')),
      body: AnimatedBuilder(
        animation: snoopLock,
        builder: (context, _) {
          final scope = snoopLock.scope;
          return ListView(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(
                  'O cadeado cobre o app com a tela de bloqueio e bloqueia prints de tela enquanto estiver ativo. Para sair, toque no cadeado e confirme a senha: nao existe gesto nem atalho do sistema para desbloquear.',
                  style: TextStyle(color: _dim, fontSize: 13),
                ),
              ),
              const Divider(),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text('ONDE O CADEADO ATUA', style: TextStyle(color: _dim, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
              RadioListTile<SnoopLockScope>(
                value: SnoopLockScope.general,
                groupValue: scope,
                title: const Text('Geral'),
                subtitle: const Text('Em qualquer tela do app'),
                onChanged: (v) => snoopLock.setScope(v!),
              ),
              RadioListTile<SnoopLockScope>(
                value: SnoopLockScope.folders,
                groupValue: scope,
                title: const Text('So pastas selecionadas'),
                subtitle: Text(snoopLock.folders.isEmpty ? 'Nenhuma pasta escolhida' : snoopLock.folders.length.toString() + ' pasta(s) escolhida(s)'),
                onChanged: (v) => snoopLock.setScope(v!),
              ),
              RadioListTile<SnoopLockScope>(
                value: SnoopLockScope.albums,
                groupValue: scope,
                title: const Text('So albuns selecionados'),
                subtitle: Text(snoopLock.albums.isEmpty ? 'Nenhum album escolhido' : snoopLock.albums.length.toString() + ' album(ns) escolhido(s)'),
                onChanged: (v) => snoopLock.setScope(v!),
              ),
              if (scope != SnoopLockScope.general)
                ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: const Text('Escolher pastas ou albuns'),
                  subtitle: const Text('Marque onde o cadeado pode ser ativado'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      settings: const RouteSettings(name: SnoopScopePickerPage.routeName),
                      builder: (_) => SnoopScopePickerPage(kind: scope == SnoopLockScope.albums ? SnoopScopeKind.albums : SnoopScopeKind.folders),
                    ),
                  ),
                ),
              const Divider(),
              SwitchListTile(
                value: snoopLock.lockOnViewer,
                onChanged: (v) => snoopLock.setLockOnViewer(v),
                title: const Text('Travar ao mostrar fotos'),
                subtitle: const Text('Ativa o Modo Privativo ao abrir uma foto ou video'),
              ),
              ListTile(
                leading: const Icon(Icons.password),
                title: const Text('Senha do cadeado'),
                subtitle: Text(snoopLock.hasCustomPin ? 'Senha propria do Snoop' : 'Senha do celular'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    settings: const RouteSettings(name: SnoopPinPage.routeName),
                    builder: (_) => const SnoopPinPage(),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Text(
                  'Sem senha propria, o app pede a senha do celular (PIN, padrao, senha ou biometria). Com senha propria, so ela destrava - depois de 5 erros a senha do celular e liberada como alternativa.',
                  style: TextStyle(color: _dim, fontSize: 12),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

enum SnoopScopeKind { folders, albums }

class SnoopScopePickerPage extends StatefulWidget {
  static const routeName = '/settings/snoop_privative/scope';

  final SnoopScopeKind kind;

  const SnoopScopePickerPage({super.key, required this.kind});

  @override
  State<SnoopScopePickerPage> createState() => _SnoopScopePickerPageState();
}

class _SnoopScopePickerPageState extends State<SnoopScopePickerPage> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final source = context.read<CollectionSource>();
    final selected = widget.kind == SnoopScopeKind.albums ? snoopLock.albums : snoopLock.folders;
    final dirs = source.visibleEntries.map((e) => e.directory).whereType<String>().toSet().toList()..sort();
    final needle = _query.text.trim().toLowerCase();
    final filtered = needle.isEmpty ? dirs : dirs.where((d) => d.toLowerCase().contains(needle)).toList();

    void toggle(String dir, bool on) {
      final next = {...selected};
      if (on) {
        next.add(dir);
      } else {
        next.remove(dir);
      }
      if (widget.kind == SnoopScopeKind.albums) {
        snoopLock.setAlbums(next);
      } else {
        snoopLock.setFolders(next);
      }
      setState(() {});
    }

    return AvesScaffold(
      appBar: AppBar(
        title: Text(widget.kind == SnoopScopeKind.albums ? 'Albuns protegidos' : 'Pastas protegidas'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _query,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar pasta',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final dir = filtered[index];
                final parts = dir.split('/').where((v) => v.isNotEmpty).toList();
                final name = parts.isEmpty ? dir : parts.last;
                return CheckboxListTile(
                  value: selected.contains(dir),
                  onChanged: (v) => toggle(dir, v ?? false),
                  title: Text(name),
                  subtitle: Text(dir, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: _dim)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class SnoopPinPage extends StatefulWidget {
  static const routeName = '/settings/snoop_privative/pin';

  const SnoopPinPage({super.key});

  @override
  State<SnoopPinPage> createState() => _SnoopPinPageState();
}

class _SnoopPinPageState extends State<SnoopPinPage> {
  static const _pinLength = 4;

  String _first = '';
  String _pin = '';
  String? _error;

  bool get _confirming => _first.isNotEmpty;

  void _append(String digit) {
    if (_pin.length >= _pinLength) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length == _pinLength) _submit();
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _submit() async {
    if (!_confirming) {
      setState(() {
        _first = _pin;
        _pin = '';
      });
      return;
    }
    if (_pin != _first) {
      setState(() {
        _first = '';
        _pin = '';
        _error = 'As senhas nao conferem. Tente de novo.';
      });
      return;
    }
    await snoopLock.setPin(_pin);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text('Senha do cadeado definida')));
  }

  Future<void> _removePin() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover senha do cadeado?'),
        content: const Text('O cadeado volta a pedir a senha do celular.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Remover', style: TextStyle(color: _danger))),
        ],
      ),
    );
    if (confirmed != true) return;
    await snoopLock.setPin(null);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final dots = List.generate(_pinLength, (i) => Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: i < _pin.length ? _gold : Colors.transparent,
        border: Border.all(color: i < _pin.length ? _gold : Colors.white24, width: 1.5),
      ),
    ));

    Widget key(String d) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: AspectRatio(
          aspectRatio: 1.7,
          child: TextButton(
            onPressed: () => _append(d),
            style: TextButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.05)),
            child: Text(d, style: const TextStyle(fontSize: 22)),
          ),
        ),
      ),
    );

    return AvesScaffold(
      appBar: AppBar(title: const Text('Senha do cadeado')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            snoopLock.hasCustomPin ? 'Digite a nova senha de 4 digitos' : 'Defina uma senha de 4 digitos',
            textAlign: TextAlign.center,
            style: TextStyle(color: _dim),
          ),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: dots),
          const SizedBox(height: 12),
          if (_error != null)
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: _danger)),
          const SizedBox(height: 12),
          Row(children: [key('1'), key('2'), key('3')]),
          Row(children: [key('4'), key('5'), key('6')]),
          Row(children: [key('7'), key('8'), key('9')]),
          Row(children: [
            const Spacer(),
            key('0'),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: AspectRatio(
                  aspectRatio: 1.7,
                  child: IconButton(onPressed: _backspace, icon: const Icon(Icons.backspace_outlined)),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          if (snoopLock.hasCustomPin)
            TextButton(
              onPressed: _removePin,
              child: const Text('Remover senha do cadeado', style: TextStyle(color: _danger)),
            ),
        ],
      ),
    );
  }
}