# Issue 952: resume rows play on tap, other actions in an overflow menu

Merge 3 of 7 under #938 (step 4 of #934). Builds on #937 (what's new, New
dots), #950 and #951.

## Approach

- `screens/resume_campaign_page.dart`: the row's subtitle keeps the details
  line only; the icon `Wrap` is gone. The row has one trailing control, a
  `PopupMenuButton` (key `row-menu-<id>`, tooltip "Actions for <title>",
  48 dp minimum, disabled while the page is busy). The whole row still plays on
  tap (`ListTile.onTap`).
- Menu items are labelled and keep the gating of the old icons: Rename,
  Export story (story exporter), Export campaign (porter and Advanced),
  Outline and Journal (service and Advanced), Restore snapshot (Advanced),
  Edit characters (services), Duplicate (duplicator), Delete (deleter). Item
  keys keep the old ones where they existed: `rename-<id>`,
  `export-story-<id>`, `edit-characters-<id>`, `duplicate-<id>`; new ones are
  `export-<id>`, `outline-<id>`, `journal-<id>`, `snapshots-<id>`,
  `delete-<id>`.
- Duplicate icon: per-campaign Export uses `upload_file_outlined`, so it no
  longer matches the app bar's Export all (`save_alt`).
- New dots: one id per item (`NewDotIds.inResumeMenu`), listed under `newDots`
  in the 0.3.0 entry, cleared when the item is used once; the overflow button
  carries a dot while any is new. The 0.3.0 card stays at five lines: the
  Settings line now also says what moved on the campaign list.

## Tests updated (controls moved)

`resume_campaign_page_test`, `campaign_branch_test`,
`campaign_portability_page_test`, `campaign_rename_sort_test`,
`campaign_multi_delete_test`, `journal_test`, `outline_review_page_test`,
`safety_copies_page_test`, `story_export_test`, `whats_new_test`. A helper,
`test/support/campaign_row_menu.dart`, opens a row's menu and taps an item by
label. New cases: one trailing control at 48 dp, New dots in the menu.
