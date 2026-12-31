import '../../engine/engine.dart'
    show
        TurnPrompt,
        TurnReply,
        ItemUse,
        ShopView,
        UseMenu,
        knownTurnProposalTypes,
        locationProposal,
        moveProposal;
import 'current_scene.dart';
import 'turn_record.dart';

export 'current_scene.dart';
export 'turn_record.dart';

/// What a turn stream sends: narration text, a summary of the state
/// changes the turn made, what a request to the model used, the prompt a
/// turn sent, or a sign the model is still working.
sealed class TurnEvent {
  const TurnEvent();

  const factory TurnEvent.narration(String text) = TurnNarration;
  const factory TurnEvent.stateOutcome(String summary) = TurnStateOutcome;
  const factory TurnEvent.restart() = TurnRestart;
}

/// A piece of the turn's narration.
final class TurnNarration extends TurnEvent {
  const TurnNarration(this.text);

  final String text;

  @override
  bool operator ==(Object other) =>
      other is TurnNarration && other.text == text;

  @override
  int get hashCode => Object.hash(TurnNarration, text);

  @override
  String toString() => 'TurnNarration($text)';
}

/// The narration shown so far for this turn is discarded: the model
/// refused it and the turn is played again on the campaign's fallback
/// (#699), or it was cut short and is asked for again (#1162). The play screen clears what it showed; nothing is saved.
final class TurnRestart extends TurnEvent {
  const TurnRestart();

  @override
  bool operator ==(Object other) => other is TurnRestart;

  @override
  int get hashCode => (TurnRestart).hashCode;

  @override
  String toString() => 'TurnRestart()';
}

/// The state changes a turn made, summarized for the player.
final class TurnStateOutcome extends TurnEvent {
  const TurnStateOutcome(this.summary);

  final String summary;

  @override
  bool operator ==(Object other) =>
      other is TurnStateOutcome && other.summary == summary;

  @override
  int get hashCode => Object.hash(TurnStateOutcome, summary);

  @override
  String toString() => 'TurnStateOutcome($summary)';
}

/// What one request to the model used, as its provider reported it: one
/// for each request a turn made. Not shown in the story.
final class TurnUsage extends TurnEvent {
  const TurnUsage({
    required this.model,
    required this.promptTokens,
    required this.completionTokens,
    this.cost,
    this.cachedTokens = 0,
    this.cacheWriteTokens = 0,
  });

  /// The model the request asked for.
  final String model;

  /// Every prompt token, including those read from or written to the cache.
  final int promptTokens;
  final int completionTokens;

  /// What the request cost in US dollars, or null when it was not reported.
  final double? cost;

  /// How many of [promptTokens] were read from the provider's cache (#532).
  final int cachedTokens;

  /// How many of [promptTokens] were written to the provider's cache (#532).
  final int cacheWriteTokens;

  @override
  bool operator ==(Object other) =>
      other is TurnUsage &&
      other.model == model &&
      other.promptTokens == promptTokens &&
      other.completionTokens == completionTokens &&
      other.cost == cost &&
      other.cachedTokens == cachedTokens &&
      other.cacheWriteTokens == cacheWriteTokens;

  @override
  int get hashCode => Object.hash(
    TurnUsage,
    model,
    promptTokens,
    completionTokens,
    cost,
    cachedTokens,
    cacheWriteTokens,
  );

  @override
  String toString() =>
      'TurnUsage($model, $promptTokens + $completionTokens '
      'tokens, $cachedTokens cached, $cacheWriteTokens written, \$$cost)';
}

/// What a story summary request (#475) of campaign [campaignId] used. It
/// runs after a turn, apart from the turn's stream, so it is reported on
/// its own stream (`DirectTurnProvider.storySummaryUsage`).
final class StorySummaryUsage {
  const StorySummaryUsage(this.campaignId, this.usage);

  final String campaignId;
  final TurnUsage usage;

  @override
  String toString() => 'StorySummaryUsage($campaignId, $usage)';
}

/// The prompt a story turn is about to send to the model (#471): once a
/// turn, before its first request. Not shown in the story. It can name
/// hidden places, so it is held in memory only (see `LastPrompt`).
final class TurnPromptSent extends TurnEvent {
  const TurnPromptSent(this.prompt);

  final TurnPrompt prompt;

  // Identity equality: prompts are not compared.

  @override
  String toString() => 'TurnPromptSent(${prompt.messages.length} messages)'; // never the text
}

/// The model is still working on the turn but has sent no story text yet
/// (#520): it is reasoning, or its provider sent a keep-alive. A turn sends
/// it only after [TurnActivity.interval] with no other event, so at most
/// once every [TurnActivity.interval]. It resets the play
/// screen's silence limit and shows "Thinking…" there; it is never saved
/// and never shown as story text.
final class TurnActivity extends TurnEvent {
  const TurnActivity();

  /// How long a working turn goes without any event before it sends one,
  /// and so the shortest gap between two of them.
  static const interval = Duration(seconds: 5);

  @override
  bool operator ==(Object other) => other is TurnActivity;

  @override
  int get hashCode => (TurnActivity).hashCode;

  @override
  String toString() => 'TurnActivity()';
}

/// The [TurnStreamException.code] of a turn whose model request was closed
/// because the player pressed Stop or left (#526). The turn was cancelled,
/// not failed: it is logged as `cancelled` and never shown as an error.
const turnAbortedCode = 'turn_aborted';

class TurnStreamException implements Exception {
  const TurnStreamException(
    this.message, {
    this.requestId,
    this.code = 'turn_failed',
    this.httpStatus,
  });

  /// Safe to show the player.
  final String message;
  final String? requestId;

  /// A stable category for diagnostics; see
  /// docs/operations/observability.md.
  final String code;
  final int? httpStatus;
  @override
  String toString() => 'TurnStreamException: $message';
}

/// What one turn's diagnostic event needs from the provider that ran it.
class TurnTrace {
  TurnTrace(this.requestId);

  /// The ID logged for the turn.
  String requestId;

  /// The ID of the turn a local provider saved or replayed. The player is
  /// shown it as the turn's reference.
  String? savedTurnId;

  int? httpStatus;

  /// The events the turn sent, not counting [activity].
  int events = 0;

  /// The [TurnActivity] events the turn sent (#520).
  int activity = 0;
  bool replayed = false;

  /// The check of the story against the dice (#1111): whether it was asked
  /// and answered, and whether it found a contradiction.
  bool narrationChecked = false;
  bool narrationCheckFailed = false;
  bool narrationContradicts = false;

  /// The outline judge (#1185): whether it was asked and answered, what it
  /// filled in, and whether it kept a beat from being finished.
  bool judged = false;
  bool judgeFailed = false;
  bool judgeFilledBeat = false;
  bool judgeFilledScore = false;
  bool judgeFilledStatus = false;
  bool judgeRefused = false;

  /// Whether the story was not told of the active beat, a strain nobody had
  /// opened (#1453), and whether this turn opened it. [strainBy] is who the
  /// judge said did, null when it did not say.
  bool strainHeld = false;
  bool strainOpened = false;
  String? strainBy;

  /// Whether the engine passed over a beat that had had its turns (#1306).
  bool beatPassedOver = false;

  /// Whether the turn finished the campaign's active beat.
  bool beatAdvanced = false;

  /// How many of the model's beat proposals the engine refused.
  int beatProposalsRejected = 0;

  /// How many of the model's proposals, of any type, were left out because
  /// their envelope was malformed or held a value that cannot be stored,
  /// such as `1e999` (#519). The turn is saved all the same.
  int proposalEnvelopesRejected = 0;

  /// How many of the model's NPC state proposals the engine refused (#519).
  /// The turn is saved all the same.
  int npcProposalsRejected = 0;

  /// How many memories, relationships and world facts the turn recorded.
  int factsRecorded = 0;

  /// How many of the model's fact proposals the engine refused.
  int factProposalsRejected = 0;

  /// How many places the turn created.
  int placesCreated = 0;

  /// How many known places the turn changed, revealed ones included.
  int placesUpdated = 0;

  /// How many of the model's location proposals the engine refused.
  int locationProposalsRejected = 0;

  /// How many parts of applied location proposals the engine left out: an
  /// alias another place has, or a parent or link it could not use.
  int locationPartsDropped = 0;

  /// How many proposed links contradicted the map.
  int locationContradictions = 0;

  /// Whether the turn changed the current place.
  bool moved = false;

  /// How many of the model's move proposals the engine refused.
  int moveProposalsRejected = 0;

  /// How many continuity warnings the turn was saved with.
  int continuityWarnings = 0;

  /// How many of the model's continuity warnings the engine refused.
  int continuityWarningsRejected = 0;

  /// Whether a narrative check was rolled for the turn.
  bool checkRolled = false;

  /// Whether the provider cut the reply off at the output token limit
  /// after narration had arrived, so the turn kept its narration and
  /// skipped its state updates (#481).
  bool cutOff = false;

  /// Whether the story reply came with no JSON object, so it carried no
  /// state updates (#694).
  bool objectMissing = false;

  /// Whether a follow-up request recovered the updates of a reply with no
  /// object (#694). When [objectMissing] is set and this is not, the
  /// player was told the updates were skipped.
  bool updatesRecovered = false;

  /// How many of the model's hit point and condition proposals the engine
  /// applied, and how many it refused.
  int mechanicalApplied = 0;
  int mechanicalRejected = 0;

  /// Narration variety: whether an opening was drawn, how long its call took,
  /// whether it failed, and how many overused wordings the turn was told to
  /// leave out. Counts and times only: no text.
  bool openingDrawn = false;
  int openingIdeaMilliseconds = 0;
  bool openingIdeaFailed = false;
  int overusedWordings = 0;

  /// How many stock names (#1442) the narration gave someone or something
  /// new. A count: never the names.
  int stockNamesSaid = 0;

  /// The kind of random encounter rolled this turn, a fixed word, or ''.
  String encounter = '';

  /// The fight under way (#1081): how many foes are still up after the turn,
  /// why it ended this turn (a fixed phrase, or ''), and why proposals about
  /// it were refused (fixed phrases, or null).
  int foes = 0;
  String fightEnded = '';

  /// How many attacks the engine rolled this turn (#1081).
  int attacksRolled = 0;

  /// How many Bardic Inspiration dice were given this turn, and how many held
  /// dice were rolled (#1086).
  int inspirationGiven = 0;

  /// What happened to held spells this turn (#1134), in fixed words, or ''.
  String concentration = '';
  int heldBonusesRolled = 0;
  String? fightRejectionReasons;

  /// How many traps and hazards the turn set (#1128), and why others were
  /// refused.
  int hazardsSet = 0;

  /// How the action met a hazard and what came of it, as fixed words such as
  /// `triggers: sprung`; `ignored` for an answer that could not be used, and
  /// '' when it met none.
  String hazardMet = '';
  String? hazardRejectionReasons;

  /// How many locks and secrets the turn set (#1128), how many locks the story
  /// opened itself, what the action did to one, as for [hazardMet], and why
  /// proposals were refused.
  int featuresSet = 0;
  int featuresOpened = 0;
  String featureTried = '';
  String? featureRejectionReasons;

  /// How the turn's check got its difficulty: `kept` from the same obstacle
  /// before in place of the one asked for, `changed` with it, or `as asked`.
  /// '' with no named obstacle.
  String obstacle = '';

  /// Whether the model's answer on a check could not be read. The turn is
  /// then played without a check.
  bool checkDecisionUnreadable = false;

  /// Whether a game master story's check decision named no character of the
  /// cast, or one that is not in it (#848). No check is rolled.
  bool checkActorUnknown = false;

  /// Whether a game master story's check decision named a character who is
  /// down, at 0 hit points (#858). No check is rolled.
  bool checkActorDown = false;

  /// Whether a request on whether a check is needed was cut off at its
  /// output limit (#517).
  bool checkCutOff = false;

  /// The provider and model that request was last sent to, or null when none
  /// was. A campaign may name its own for it.
  String? checkProvider;
  String? checkModel;

  /// Whether that request was asked again with a larger output limit,
  /// because the cut-off reply could not be read (#517).
  bool checkRetried = false;

  /// The source of an opening turn (see `OpeningSource`), or null for a
  /// player's turn.
  String? opening;

  /// The model the turn's requests asked for, in direct mode. Null offline
  /// and for a turn replayed without a request.
  String? model;

  /// The provider ID the turn played on, in direct mode: the campaign's,
  /// or its backup's after a switch (#448). Never a key.
  String? provider;

  /// The free limit a provider reported during the turn (#448), as a
  /// `LimitKind` name (`rate` or `quota`), or null when none did.
  String? limit;

  /// The ID of the provider that reported [limit].
  String? limitProvider;

  /// The wait the provider asked for with `Retry-After`, in seconds.
  int? retryAfterSeconds;

  /// What became of the campaign's backup after [limit], or after a
  /// failure that may clear failed again (#530): `none`, `same_as_turns`,
  /// `not_ready`, `narration_started` (not used, as text had arrived),
  /// `used`, or `limited` (used, and it reported a limit too). Null when
  /// the backup was not asked for.
  String? backup;

  /// The backup's provider ID, when the campaign names one.
  String? backupProvider;

  /// Why the backup was asked for (#530): `limit` (a free limit, #448) or
  /// `transient` (a failure that may clear, which failed again when sent
  /// again). Null when it was not.
  String? backupReason;

  /// The provider ID and model that refused the turn (#699), when one did.
  /// Never a key.
  String? refusedProvider;
  String? refusedModel;

  /// Every request the turn made that reported what it used (#1162), in
  /// order, each as its purpose and the host that served it, such as
  /// `story@DeepInfra`; `-` when the provider names no host.
  final requests = <String>[];

  /// Every request of the turn that failed, as its purpose and the
  /// failure's code, such as `story:provider_timeout` (#1162).
  final requestFailures = <String>[];

  /// Adds a request to [requests]. [host] comes from the provider, so only
  /// a short plain name is kept.
  void recordRequest(String purpose, String? host) => requests.add(
    '$purpose@${host == null
        ? '-'
        : _hostName.hasMatch(host)
        ? host
        : 'other'}',
  );

  static final _hostName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_. -]{0,39}$');

  /// How many times a request of the turn was sent again after a failure
  /// that may clear, before any narration was shown (#530): 0 or 1.
  int transientRetries = 0;

  /// The context of the story request's model in tokens, when the device
  /// knows it (#531). Null: the prompt was sent as built.
  int? contextLength;

  /// The story prompt's estimated tokens, with the estimate's margin, when
  /// [contextLength] is known (#531).
  int? promptTokensEstimate;

  /// The output limit the story request was lowered to so the prompt fits
  /// [contextLength], or null when it was not lowered (#531).
  int? outputTokensLowered;

  /// The history budget the story prompt was shrunk to so it fits
  /// [contextLength] (0: no history), or null when it was not (#531).
  int? historyBudgetShrunk;

  /// Whether the card's example lines were left out so the story prompt
  /// fits the context (#1031).
  bool examplesDropped = false;

  /// Where the reply's JSON was found (a `TurnReplyFormat` word), or null
  /// when no reply was read, as for a replayed turn (#407).
  String? replyFormat;

  /// The `TurnReplyRepair` words for what the reply needed, sorted and
  /// comma-joined, or null when it needed none.
  String? replyRepairs;

  /// Why the reply could not be read (a `TurnReplyProblem` word), or null.
  String? replyProblem;

  /// How many proposals the reply held, of any type.
  int proposalsRead = 0;

  /// How many of them were location proposals.
  int locationProposalsRead = 0;

  /// How many of them were move proposals.
  int moveProposalsRead = 0;

  /// The proposal types the engine does not know, as short sanitised words
  /// (see [sanitizedProposalTypes]), or null when there were none.
  String? unknownProposalTypes;

  /// Why location proposals were refused: the distinct fixed problems,
  /// sorted and joined with `'; '`, or null. Never model text.
  String? locationRejectionReasons;

  /// Why mechanical proposals were refused, each as the change type and the
  /// fixed problem (`hp_change: it names no character of the campaign`),
  /// the same way (#916).
  String? mechanicalRejectionReasons;

  /// Why cast activity proposals were refused, the same way (#923).
  String? castActivityRejectionReasons;

  /// Why NPC state proposals were refused, the same way (#916).
  String? npcRejectionReasons;

  /// Why fact proposals were refused, the same way (#916).
  String? factRejectionReasons;

  /// Why parts of applied location proposals were left out, the same way.
  String? locationDropReasons;

  /// Why move proposals were refused, the same way.
  String? moveRejectionReasons;

  /// Why a change of what the two of a relationship campaign are to each other
  /// was refused (#1146), or null.
  String? relationshipStatusRejectionReason;

  /// The repairs the location proposals needed, sorted and comma-joined,
  /// or null.
  String? locationRepairs;

  /// The repairs the move proposals needed, the same way.
  String? moveRepairs;

  /// Records what [reply] was and what it held.
  void recordReply(TurnReply reply) {
    replyFormat = reply.format;
    replyRepairs = joinedWords(reply.repairs);
    replyProblem = reply.problem;
    final types = [for (final proposal in reply.proposals) proposal['type']];
    proposalsRead = types.length;
    locationProposalsRead = types
        .where((type) => type == locationProposal)
        .length;
    moveProposalsRead = types.where((type) => type == moveProposal).length;
    unknownProposalTypes = sanitizedProposalTypes(types);
  }

  /// The distinct [words], sorted and joined with [separator], or null when
  /// there are none.
  static String? joinedWords(Iterable<String> words, {String separator = ','}) {
    final sorted = words.toSet().toList()..sort();
    return sorted.isEmpty ? null : sorted.join(separator);
  }

  /// [words] in order, comma-joined, or null when there are none.
  static String? joinedInOrder(List<String> words) =>
      words.isEmpty ? null : words.join(',');

  static final _typeWord = RegExp(r'^[a-z0-9_. -]{1,40}$');

  /// The proposal [types] the engine does not know, each lower-cased and
  /// kept only when it is a short plain word, else `other`: at most five
  /// distinct words, sorted and comma-joined, or null when there are none.
  static String? sanitizedProposalTypes(Iterable<Object?> types) {
    final words = {
      for (final type in types)
        if (type is String && !knownTurnProposalTypes.contains(type))
          _typeWord.hasMatch(type.toLowerCase()) ? type.toLowerCase() : 'other',
    }.toList()..sort();
    return words.isEmpty ? null : words.take(5).join(',');
  }
}

/// A provider whose turns can use what the player picks first (#1317).
abstract interface class UsesProvider {
  /// What the campaign's player can use now, or null when nothing.
  Future<UseMenu?> loadUses(String campaignId);

  /// What the turn [turnId] uses, or nothing with null.
  void chooseUse(String turnId, ItemUse? use);

  /// The saved player characters who could take over (#1330).
  Future<List<({String id, String name})>> newcomers(String campaignId);

  /// Carries on as [characterId] after the player's character died (#1330).
  Future<void> playAs(String campaignId, String characterId);
}

/// A provider whose campaigns have a shop (#1344).
abstract interface class ShopProvider {
  /// The campaign's shop, or null when there is none now.
  Future<ShopView?> loadShop(String campaignId);

  /// Buys [buy], an item's key, or sells one [sell], a carried item's name,
  /// and gives the shop as it then is. Throws when it cannot be done.
  Future<ShopView?> shopTrade(String campaignId, {String? buy, String? sell});
}

/// Where one provider mode's turns are generated and kept.
abstract interface class TurnProvider {
  /// Plays one turn. [turnId] identifies a retry of an earlier attempt, so a
  /// turn that was already saved is replayed rather than played again.
  ///
  /// With [opening], plays the campaign's opening turn instead of
  /// [playerInput], which is then ignored. A campaign that already has turns
  /// gets none: nothing is played or saved.
  ///
  /// When [abortTrigger] completes, the turn's model request is closed at
  /// once and the turn ends with a [TurnStreamException] coded
  /// [turnAbortedCode] (#526). A provider with no request ignores it.
  Stream<TurnEvent> stream(
    TurnTrace trace, {
    required String campaignId,
    required String playerInput,
    String? turnId,
    bool opening = false,
    Future<void>? abortTrigger,
  });

  Future<List<TurnRecord>> loadTurns(String campaignId);

  Future<String> loadRecap(String campaignId);

  /// Where the campaign is in its approved outline, or null when it has
  /// none or the provider does not track it.
  Future<CurrentScene?> loadScene(String campaignId);

  /// The name of the place the campaign is at, when the player may know it,
  /// or null when there is none or the provider does not track it.
  Future<String?> loadPlace(String campaignId);

  /// The hit points and conditions of the campaign's characters worth
  /// showing the player, one line each, or none when the provider does not
  /// keep them.
  Future<List<String>> loadStatus(String campaignId);

  /// Whether the campaign's latest turn can be undone or regenerated
  /// (#546): it has a snapshot of the state before it. False when the
  /// provider keeps no restore points.
  Future<bool> canUndoLastTurn(String campaignId);

  /// Undoes the campaign's latest turn (#546): the turn is removed and the
  /// state from before it put back, and the recap rebuilt. Returns the
  /// undone turn, whose [TurnRecord.playerInput] is empty for the opening,
  /// or null when there was nothing to undo.
  Future<TurnRecord?> undoLastTurn(String campaignId);
}
