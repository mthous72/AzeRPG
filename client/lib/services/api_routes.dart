/// The AzeRPG backend's API paths under [baseUrl].
class ApiRoutes {
  const ApiRoutes(this.baseUrl);

  final String baseUrl;

  /// Any path under `/api/v1`, such as `characters/preview`.
  Uri api(String path) => Uri.parse('$baseUrl/api/v1/$path');

  Uri campaigns() => api('campaigns');

  Uri snapshots(String campaignId) => api('campaigns/$campaignId/snapshots');

  Uri restoreSnapshot(String campaignId, String snapshotId) =>
      api('campaigns/$campaignId/snapshots/$snapshotId/restore');

  Uri turns(String campaignId) => api('campaigns/$campaignId/turns');

  Uri turnStream(String campaignId) =>
      api('campaigns/$campaignId/turns/stream');

  Uri recap(String campaignId) => api('campaigns/$campaignId/recap');
}
