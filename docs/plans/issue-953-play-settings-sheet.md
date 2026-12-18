# Issue 953: per-campaign settings sheet on the play screen

Merge 4 of 7 under #938 (step 4 of #934). Builds on #937 (what's new, New
dots), #950 and #951.

## Approach

- `screens/widgets/play/campaign_settings_sheet.dart`: a modal bottom sheet,
  "Play settings", opened from one toolbar entry (key `play-settings`,
  tooltip "Play settings"). It lists a section per setting, each an
  `ExpansionTile` keyed with the old toolbar key (`play-style`,
  `open-house-rules`, `content-limits`, `campaign-model`, `npc-actions`) plus
  `campaign-new-places`. A section loads its setting when opened and builds
  the editor the dialog held; Save goes through the same service as before.
- The five dialogs become panels (`PlayStylePanel`, `HouseRulesPanel`,
  `ContentLimitsPanel`, `CampaignModelPanel`, `NpcIntentPanel`) with an
  `onSave` callback. The inner keys (`play-style-save`, `house-rules`,
  `content-limits-save`, `campaign-model-save`, `npc-actions-switch`, ...)
  are unchanged. New places moves from the Places page into the sheet
  (dropdown key `new-places-setting` kept); the Places page keeps the
  suggested places.
- Simple mode keeps its rule: only the Model section (story provider and
  model), reached from the missing-key banner. The "Change this campaign's
  provider" button and a new "Change model" button on the default-models
  notice open the sheet on the Model section.
- Director mode: one switch with its explanation on the sheet.
- One term: "Main NPC" in every user-facing string (engine prompt text keeps
  "primary NPC").
- New dots: `play-settings` on the toolbar entry, `sheet-*` ids on the six
  sections, all listed under `newDots` in the 0.3.0 entry; each clears when
  opened. The 0.3.0 card stays at five lines (the first two merged, one new
  line for the sheet).
- `NewDot` lets its label wrap, so a dotted menu item does not overflow at
  large text on a phone.

## Tests updated (controls moved)

`campaign_model_settings_test`, `content_limits_test`, `engine_rules_test`,
`explicit_mode_test`, `house_rules_test`, `narrative_play_test`,
`play_screen_layout_test`, `cards_context_note_test`, `refusal_flag_test`,
`new_places_setting_test`, `whats_new_test`; "Main NPC" wording in
`campaign_cast_test`, `campaign_portability_test`,
`character_card_editor_test`, `character_card_import_test`,
`character_onboarding_test`. A helper, `test/support/play_settings.dart`,
opens the sheet and a section. New: `play_settings_sheet_test`.
