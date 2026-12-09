import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../services/campaign_api_client.dart';
import '../services/local_cache.dart';
import '../services/turn_stream_client.dart';
import '../services/local_database.dart';
import 'conversation_page.dart';
import 'snapshot_restore_page.dart';

class ResumeCampaignPage extends StatefulWidget {
  const ResumeCampaignPage(
      {required this.apiClient,
      required this.streamClient,
      this.cache,
      this.localDatabase,
      this.storage,
      super.key});
  final CampaignApiClient apiClient;
  final TurnStreamClient streamClient;

  /// Where the campaign list and conversations are cached. Without it, the
  /// cache is [localDatabase], or [storage] when there is no database.
  final LocalCacheStore? cache;
  final LocalDatabase? localDatabase;
  final FlutterSecureStorage? storage;

  @override
  State<ResumeCampaignPage> createState() => _ResumeCampaignPageState();
}

class _ResumeCampaignPageState extends State<ResumeCampaignPage> {
  late final LocalCacheStore _cache = widget.cache ??
      LocalCacheStore.forDevice(
          database: widget.localDatabase, storage: widget.storage);
  late final _campaignList = CampaignListCache(_cache);
  List<CampaignSummary> _campaigns = [];
  bool _loading = true;
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final campaigns = await widget.apiClient.listCampaigns();
      try {
        await _campaignList.save(campaigns);
      } catch (_) {/* Server data remains available. */}
      if (mounted) {
        setState(() {
          _campaigns = campaigns;
          _offline = false;
        });
      }
    } catch (_) {
      _campaigns = await _campaignList.load();
      if (mounted) setState(() => _offline = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Resume campaign'), actions: [
          IconButton(
              onPressed: _loading ? null : _load,
              tooltip: 'Refresh campaigns',
              icon: const Icon(Icons.refresh))
        ]),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(children: [
                if (_offline) const Text('Offline — showing saved campaigns'),
                Expanded(
                    child: _campaigns.isEmpty
                        ? const Center(child: Text('No saved campaigns found.'))
                        : ListView.builder(
                            itemCount: _campaigns.length,
                            itemBuilder: (context, index) {
                              final campaign = _campaigns[index];
                              return ListTile(
                                  title: Text(campaign.title),
                                  trailing: IconButton(
                                      tooltip: 'Restore snapshot',
                                      icon: const Icon(Icons.history),
                                      onPressed: () => Navigator.of(context)
                                          .push(MaterialPageRoute<void>(
                                              builder: (_) =>
                                                  SnapshotRestorePage(
                                                      campaignId: campaign.id,
                                                      apiClient:
                                                          widget.apiClient)))),
                                  onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                          builder: (_) => ConversationPage(
                                              campaignId: campaign.id,
                                              streamClient: widget.streamClient,
                                              cache: _cache))));
                            },
                          )),
              ]),
      );
}
