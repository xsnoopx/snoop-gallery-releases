import 'package:aves/model/settings/settings.dart';
import 'package:aves/services/snoop_launcher_icon_controller.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:material_ui/material_ui.dart';

const _gold = Color(0xFFFFC42E);
const _dim = Color(0xFFA29BB5);

/// Snoop Gallery: pick the launcher icon and the name shown next to it.
///
/// The names start with the local word for "gallery" so the app is listed
/// right next to the device gallery app, and they follow the language chosen
/// inside the app.
class SnoopAppIconPage extends StatefulWidget {
  static const routeName = '/settings/snoop_icon';

  const SnoopAppIconPage({super.key});

  @override
  State<SnoopAppIconPage> createState() => _SnoopAppIconPageState();
}

class _SnoopAppIconPageState extends State<SnoopAppIconPage> {
  @override
  void initState() {
    super.initState();
    snoopLauncherIcon.load();
  }

  Future<void> _select(SnoopAppIconOption option) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final applied = await snoopLauncherIcon.setPreset(option.id);
    messenger?.showSnackBar(
      SnackBar(
        content: Text(applied ? 'Ícone alterado para "${option.label}"' : 'Não foi possível alterar o ícone agora. Tente de novo.'),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageCode = settings.resolvedLocale.languageCode;
    final theme = Theme.of(context);
    return AvesScaffold(
      appBar: AppBar(title: const Text('Ícone e nome do app')),
      body: AnimatedBuilder(
        animation: snoopLauncherIcon,
        builder: (context, _) {
          final options = snoopLauncherIcon.options(languageCode);
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 6),
                child: Text(
                  'Escolha como o Snoop Gallery aparece na tela inicial. Os nomes começam com G para ficar listados ao lado da galeria do celular, e mudam junto com o idioma do app.',
                  style: TextStyle(color: _dim, fontSize: 13),
                ),
              ),
              for (final option in options) _buildOption(context, theme, option),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(
                  'O launcher pode levar alguns segundos para atualizar o ícone. O nome também é atualizado quando você troca o idioma do app.',
                  style: TextStyle(color: _dim, fontSize: 12),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPreview(SnoopAppIconOption option, bool selected) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: selected ? [BoxShadow(color: _gold.withValues(alpha: 0.35), blurRadius: 16, spreadRadius: 1)] : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.asset(
          option.preview,
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => Container(
            width: 56,
            height: 56,
            color: const Color(0xFF241B33),
            child: const Icon(Icons.image_not_supported_outlined, size: 22, color: _dim),
          ),
        ),
      ),
    );
  }

  Widget _buildOption(BuildContext context, ThemeData theme, SnoopAppIconOption option) {
    final selected = option.id == snoopLauncherIcon.preset;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Material(
        color: selected ? _gold.withValues(alpha: 0.10) : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _select(option),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                _buildPreview(option, selected),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    option.label,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? _gold : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle, color: _gold)
                else
                  Icon(Icons.circle_outlined, color: theme.colorScheme.onSurface.withValues(alpha: 0.25)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
