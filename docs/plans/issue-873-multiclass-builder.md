# Issue 873: add a class and choose the class at level-up in the sheet builder

Part of epic #866. Builds on #871 (the multiclass sheet model) and #872 (rests).

## Scope

The sheet builder works on one class today. This adds taking, levelling and
dropping classes, and a class choice at level-up, on top of the multiclass
`CharacterSheet` from #871. The engine rules for prerequisites, slots and
proficiencies already exist; this is builder service and page work.

Out of scope: spell text, subclass choices beyond the one SRD subclass per class,
equipment from a later class (only the starting class gives equipment), and any
change to a one-class sheet's JSON.

## Design

- `CharacterSheet` gets an optional `last_levelled_class`, only on a sheet with a
  list of classes. It is how a level-up knows the class "last levelled". A
  one-class sheet never has it, so one-class JSON is unchanged.
- `CharacterSheetBuilder` (the service) works on the class list:
  `classEntries`, `addClass`, `removeClass`, `setClassLevel`, `classAvailability`
  (the prerequisite reason, and whether the campaign's `EngineRules` let a class
  be taken anyway). Skills, spells and Ability Score Improvements sum over the
  classes. The starting class cannot be removed.
- Level-up: `startLevelUp` gives the level to the class last levelled;
  `raiseLevelIn` moves it to another class, or to a new one, taking the level
  back from the first choice. Nothing passes total level 20.
- Page: the first class keeps its old rows and keys. `character_sheet_classes.dart`
  holds the later-class rows, the Add a class dialog, the level-up chooser and the
  multiclass review panel, so the builder page does not grow much.
- The campaign's engine rules reach the builder through `editCampaignCharacter`
  from the conversation page. Cast pages use the standard rules.

## Error handling

- A class that fails its prerequisite is listed with the reason and disabled;
  `addClass` returns false and changes nothing.
- A sheet is never left over 20 levels: dropdowns stop at what remains, setters
  ignore the rest.
- Removing a class trims skills, spells and improvements that the rest cannot
  hold.

## Tests

| Criterion | Test |
| --- | --- |
| Add, level and remove a class, prerequisite shown | `test/character_sheet_multiclass_page_test.dart`, `test/character_sheet_builder_multiclass_test.dart` |
| Level-up picks the class | the `level-up` groups in both files |
| Derived multiclass numbers | "shows pooled slots, Pact slots and each class's spell DC" |
| Widget tests: add, remove, failed prerequisite, level-up choice | `character_sheet_multiclass_page_test.dart` |
| One-class flow unchanged | existing `character_sheet_builder_page_test.dart` and `character_sheet_builder_test.dart` |
