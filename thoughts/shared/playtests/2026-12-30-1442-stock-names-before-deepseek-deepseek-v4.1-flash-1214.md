# Stock names, before: deepseek/deepseek-v4.1-flash-1214

Issue #1442. A result counts when it holds a listed name that its request did not.

| Part | Results | With a listed name | Failed |
| --- | --- | --- | --- |
| outline | 10 | 9 | 0 |
| fill | 20 | 0 | 0 |
| character | 58 | 31 | 2 |
| narration | 120 | 18 | 0 |

## outline

Listed names: Voss 6, Maren 4, Corvin 1

Most common new capitalised words: Ledger 6, Voss 6, Act 6, Tide 4, Out 4, Harbour 4, Master 4, Kestrel 4, Maren 4, Last 4, Storm 3, Captain 3, Holdings 3, Herald 3, One 3, Early 3, Wake 3, Envelope 2, Berth 2, Seal 2

## fill

Listed names: none

Most common new capitalised words: Early 7, Edition 7, Ledger 7, Twice 5, Berths 5, Harbour 3, Master 3, Meridian 2, Chronicle 2, Second 1, Count 1, Tidewarden 1, Bellwether 1, Gazette 1, Port 1, Halcyon 1, Herald 1

## character

Listed names: Voss 15, Mara 8, Elara 6, Aldric 6, Kaelen 5, Maren 4, Vance 4, Kael 3, Lysa 1

Most common new capitalised words: Voss 15, Silent 9, Thorne 7, Blade 6, Warden 6, Aldric 6, Elias 5, Mapmaker 5, Guild 4, Mara 4, Keeper 4, Temple 4, Shadow 4, Vance 4, River 4, Brother 3, Kind 3, Lamp 3, Vane 3, The 3
- Failed: FormatException: Unexpected character (at line 2, character 20)
  "name": "Tobias "Toby" Swift",
                   ^

- Failed: FormatException: Unexpected character (at line 2, character 21)
  "name": "Barnaby "Bones" Thistlewood",
                    ^


## narration

Listed names: Voss 6, Marta 5, Bram 3, Maren 3, Vance 1, Corvin 1

Most common new capitalised words: Street 8, Halvorsen 7, Harbour 4, Tuesday 4, Voss 4, Clerk 3, Chief 3, Sable 3, March 3, Tam 3, Ilse 3, Brandt 3, Marchetti 3, Tomas 2, Sela 2, Marsh 2, Tobin 2, Sarn 2, Thursday 2, Heron 2

Took 31 seconds.
