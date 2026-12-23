import 'package:material_ui/material_ui.dart';

import '../services/model_router.dart';
import '../services/openrouter_model_catalog.dart';
import '../services/providers_controller.dart';
import '../theme/open_book.dart';
import 'widgets/default_models_section.dart';
import 'widgets/messages.dart';

/// Default models (#510) on a page of their own (#1057).
class DefaultModelsPage extends StatelessWidget {
  const DefaultModelsPage({
    super.key,
    required this.controller,
    required this.router,
    this.openRouterModels,
    this.advanced = false,
  });

  final ProvidersController controller;
  final ModelRouter router;
  final OpenRouterModelCatalog? openRouterModels;
  final bool advanced;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => OpenBook.pages(
      title: 'Story model',
      left: [
        if (controller.storyError case final error?) ErrorText(error),
        DefaultModelsSection(
          key: const Key('default-models-section'),
          controller: controller,
          router: router,
          openRouterModels: openRouterModels,
          advanced: advanced,
        ),
      ],
    ),
  );
}
