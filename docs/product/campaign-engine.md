# Campaign Engine

The campaign hierarchy is:

```
Campaign
  └── Acts
      └── Scenes
          └── Beats
```

An Act is a major dramatic phase. A Scene is a playable situation in a location and time. A Beat is the smallest tracked dramatic objective or tension state and may span multiple turns. In a relationship campaign (planned, #288) a beat is an emotional milestone, such as a first confidence or a reconciliation, rather than a place to reach.

The outline is adaptive. Player actions can advance, complete, skip, invalidate, split, reorder, or replace beats. Every outline change records its source and reason.

Private director information includes hidden NPC plans, unrevealed clues, faction motives, and future event candidates. It is hidden by default and exposed only in director mode, a per-campaign setting of the device (see [Director mode](../features/play-and-story.md#director-mode)).

The engine offers pacing prompts when a scene stalls; it does not advance the story without user action unless a configured scene rule explicitly permits it.
