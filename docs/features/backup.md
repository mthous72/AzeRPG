# Backup and restore

Full backups and Android automatic backup. Build targets, provider modes and data locations are in [platform support](../platform-support.md).

**Tools › Back up everything** (#560), on the home in both modes, saves one file with every
campaign, every library character and the settings worth keeping: the default campaign settings
and default models, custom providers, theme, story text size, default house rules, engine rules
and new places choice, starred characters, and read-aloud speed and toggle.
Provider keys are never in
it. **Tools › Restore from backup** imports such a file: on a new install everything goes in as it
was; a campaign already on the device asks Merge, Keep both or Replace, as Import does. It then
says "Add your provider keys on the Providers page." The format is in
[portable-bundle.md](../architecture/portable-bundle.md#full-backup-format-10).

- Make a backup before replacing or resetting a device, and keep the file somewhere other than
  the device (a USB drive, cloud storage).
- **Android also has its own automatic backup** (#251) of the campaign database to the player's
  Google account, restored when the app is installed again. It runs only when Google backup is
  turned on in the phone's settings, and Android stops backing up an app's data above **25 MB**
  without saying so, which a few long campaigns reach. Windows and Linux have no automatic
  backup. Back up everything works on every platform and has no 25 MB limit; its limit is the
  64 MB a file can have to be imported, and it keeps each campaign's latest 25 restore points,
  as an export does.
- **Portraits** (#1365) are in a full backup, unless they would take it over 64 MB; the message then
  says so. Android's automatic backup leaves them out, and characters show their initials after it.
