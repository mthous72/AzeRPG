import 'package:material_ui/material_ui.dart';

import '../services/custom_providers.dart';
import '../services/paid_providers.dart';
import '../services/providers_controller.dart';
import '../services/speech/cloud_voice_provider.dart';
import '../theme/open_book.dart';
import 'widgets/catalog_provider_detail.dart';
import 'widgets/custom_provider_widgets.dart';
import 'widgets/link_opener.dart';
import 'widgets/update_dialog.dart' show openOrCopy;
import 'widgets/paid_provider_widgets.dart';
import 'widgets/voice_provider_widgets.dart';

/// One provider's page (#1057): its facts, sign-up link and key.
class ProviderDetailPage extends StatefulWidget {
  const ProviderDetailPage({
    super.key,
    required this.controller,
    required this.providerId,
    required this.openLink,
  });

  final ProvidersController controller;
  final String providerId;
  final LinkOpener openLink;

  @override
  State<ProviderDetailPage> createState() => _ProviderDetailPageState();
}

class _ProviderDetailPageState extends State<ProviderDetailPage> {
  /// The custom provider as last seen: removing it closes the page, which
  /// shows it until then.
  CustomProvider? _custom;

  ProvidersController get _controller => widget.controller;

  Future<void> _open(String url) => openOrCopy(context, widget.openLink, url);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final id = widget.providerId;
      _custom =
          _controller.customProviders.where((p) => p.id == id).firstOrNull ??
          _custom;
      final Widget body;
      if (_custom case final custom?) {
        body = CustomProviderDetail(provider: custom, controller: _controller);
      } else if (paidProvider(id) case final paid?) {
        body = PaidProviderDetail(
          provider: paid,
          controller: _controller,
          open: _open,
        );
      } else if (id == CloudVoiceProvider.elevenlabs.keyProviderId) {
        body = VoiceProviderDetail(
          provider: CloudVoiceProvider.elevenlabs,
          controller: _controller,
          open: _open,
        );
      } else {
        body = CatalogProviderDetail(
          provider: _controller.catalog!.provider(id)!,
          controller: _controller,
          open: _open,
        );
      }
      return OpenBook.pages(
        title: _controller.providerNameOf(id),
        left: [body],
      );
    },
  );
}
