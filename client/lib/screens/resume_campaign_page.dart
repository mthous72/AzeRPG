import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../services/campaign_api_client.dart';
import '../services/turn_stream_client.dart';
import '../services/local_database.dart';
import 'conversation_page.dart';
import 'snapshot_restore_page.dart';

Future<void> rememberCampaign(CampaignSummary campaign) async {
  const storage = FlutterSecureStorage();
  try {
    final raw = await storage.read(key: 'campaign_list');
    final items = raw == null ? <dynamic>[] : jsonDecode(raw) as List<dynamic>;
    items.removeWhere((item) => item['id'] == campaign.id);
    items.insert(0, {'id': campaign.id, 'title': campaign.title});
    await storage.write(key: 'campaign_list', value: jsonEncode(items));
  } catch (_) {/* Campaign creation does not depend on local storage. */}
}

class ResumeCampaignPage extends StatefulWidget {
  const ResumeCampaignPage(
      {required this.apiClient,
      required this.streamClient,
      this.localDatabase,
      this.storage,
      super.key});
  final CampaignApiClient apiClient;
  final TurnStreamClient streamClient;
  final LocalDatabase? localDatabase;
  final FlutterSecureStorage? storage;

  @override
  State<ResumeCampaignPage> createState() => _ResumeCampaignPageState();
}

class _ResumeCampaignPageState extends State<ResumeCampaignPage> {
  late final FlutterSecureStorage _storage;
  List<CampaignSummary> _campaigns = [];
  bool _loading = true;
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    _storage = widget.storage ?? const FlutterSecureStorage();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final campaigns = await widget.apiClient.listCampaigns();
      try {
        await _storage.write(
            key: 'campaign_list',
            value: jsonEncode(
                campaigns.map((c) => {'id': c.id, 'title': c.title}).toList()));
      } catch (_) {/* Server data remains available. */}
      if (mounted) {
        setState(() {
          _campaigns = campaigns;
          _offline = false;
        });
      }
    } catch (_) {
      try {
        final raw = await _storage.read(key: 'campaign_list');
        if (raw != null) {
          final items = jsonDecode(raw) as List<dynamic>;
          _campaigns = items
              .map((item) =>
                  CampaignSummary.fromJson(item as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {/* No offline list is available. */}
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
                                              localDatabase:
                                                  widget.localDatabase,
                                              storage: widget.storage))));
                            },
                          )),
              ]),
      );
}
