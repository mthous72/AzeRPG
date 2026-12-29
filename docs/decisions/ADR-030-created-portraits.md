# ADR-030: Creating Portraits With an Image Model

## Status

Accepted (2026-12-29). Issue [#1395](https://github.com/mthous72/AzeRPG/issues/1395). Amends
[ADR-028](ADR-028-character-portraits.md): a portrait is sent to a model when the player chooses to.

## Context

Portraits (#1365) had to come from a file. Image models on OpenRouter make one for about a cent, and
keep a character looking the same when they are given a picture of it (#982). That costs the player
money, sends their text and perhaps a picture to other companies, and can show what a story may only
say.

## Decision

- **OpenRouter only, with the player's own key.** The key goes to OpenRouter alone (ADR-014). Two
  models are offered, the best two of three compared in #982: Muse Image 2 (the default) and FLUX 3.1.
- **The prompt comes from the card, in code.** It takes the appearance, age, species, class and pronouns
  and adds one fixed style. The player sees and can change every word, also the line added with a reference.
- **In a campaign the story picks the scene.** When the page opens from a character of a campaign, the model
  that campaign uses for character cards (its story model unless the player chose another) reads the last
  two turns and describes the pose, framing and place in a few sentences, which replace "head and shoulders,
  simple background". It is told to leave out gore and anything sexual. The image service gets that
  description, not the turns. Code, not the model, decides whether the turns name the character: a small model
  put an absent character in another's place. Without a scene, or with the switch off, it is a plain portrait.
- **One tap, one paid request.** The price is read from OpenRouter's price list and shown first; with no
  price, nothing can be created. A failed request is never repeated by the app, as it may have been charged.
- **The current portrait is sent only when the player turns that on**, for one picture at a time. The page
  names who gets it and asks for no photos of real people, which the app cannot recognise.
- **Sexual prompts.** No build sends one for a character under 18 or of unknown age, or one that names a
  child. The Google Play build sends none. Elsewhere the image service decides.
- **In the Google Play build** the picture made, the part kept and a portrait used as a reference go through
  the on-device check (ADR-029) before they are shown, kept or sent.
- **A picture can be reported** from the page, as a reply can (ADR-027). The report holds the prompt only
  when the player includes it, and never the picture.
- **Kept as any other portrait**: the player picks the part to keep, and only that is stored.

## Alternatives considered

- **A model writes the whole prompt:** the card already says how the character looks. Only the scene needs one.
- **Preset poses and scenes:** the player would choose what the story already says.
- **The turns sent to the image service as they are:** long, and more of the story than the picture needs.
- **A player's own image server:** no fee per picture, but Google Play's rules need control of the model.
  It can follow for the other builds.
- **Creating pictures by themselves during play:** the player could not see each charge coming.

## Consequences

- The two models are named in the code. If OpenRouter drops one, its price cannot be read and the other is
  still there.
- The checks on words match English and miss euphemism, and builds other than Google Play do not check
  the picture itself.
- The makers' own terms apply to the player's account. Meta's and Black Forest Labs' pages could not be read
  when this was written; the owner should read them before a release.
