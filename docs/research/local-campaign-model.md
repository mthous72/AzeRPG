# Our own small campaign model (2 GB or less)

**The owner's goal is better story replies, not outlines: see
[narration variety](narration-variety.md).** This note stays for the dataset findings and for a
possible local model for campaign drafts.

Research, 2026-12-24. Nothing was trained. Scope, from the owner: a model file of at most 2 GB, for
**campaigns** only (premise, tone, world rules, outline), not rules, mechanics or tool calling.
Follows [#1036](issue-1036-local-inference.md), which tested stock models.

## Recommendation

1. **Fine-tune an existing 2B model; do not train one from scratch.** SmolLM3 3B was pretrained on
   11.2 trillion tokens. CRD3 holds about 5 million words of speech.
2. **Do not train on the D&D datasets directly.** None pairs a brief with a campaign plan, which is
   the task. Make those pairs with an open-licence teacher model.
3. **Start with Qwen3.5 2B** (Apache 2.0), LoRA, shipped as a Q5_K_M GGUF of about 1.44 GB.
4. **Run a 300-pair pilot first**, and stop if it does not beat the stock model with the short
   per-field prompts from #1036.

## Why stock small models write weak campaigns

| Possible cause | Why, and why that | Evidence | Verdict |
| --- | --- | --- | --- |
| Too few parameters | Little world knowledge, so it fills gaps by inventing | 2B beat 1B in #1036 | Contributes; bounded by the 2 GB limit |
| Quantized too hard | Low-bit files lose detail, chosen only to fit 1 GB | 2B at Q2 and Q3 was poor. In a [1B game-text study][slm], 4-bit passed 78%, 8-bit 94% | Contributes; avoidable at 2 GB |
| Asked for too much at once | One request for all fields, because large models cope | One field per request was much better | Contributes; already understood |
| Temperature too high | It wanders from the card, as nothing holds it there | 0.3 kept 11 of 12 fields; 0.8 invented | Contributes; already understood |
| Broken JSON | Deep nesting is hard for small models | A schema constraint fixed it | Solved |
| **Never trained on this task** | It has not seen a brief turned into a grounded plan, **because no public dataset holds such pairs** | See the next section | **Root cause** |

The last is chosen because the others are already mitigated or fixed by the size limit, and what
remains (ignoring the card, inventing, bland outlines) is behaviour that examples can teach. It is
an inference, not a proven result. The pilot tests it.

## What the datasets hold

Read or sampled on 2026-12-24.

| Dataset | What is in it | Use for campaigns |
| --- | --- | --- |
| [CRD3][crd3] (CC BY-SA 4.0) | 140 episodes counted in the download (the card says 159). 5.25 million words of speech, 2.9 million by the DM. Summaries are fan-wiki recaps | **No plans.** Transcribed talk with jokes, announcements and dice. Could teach recaps. Critical Role's characters and world would leak in |
| [FIREBALL][fireball] (CC BY 4.0) | 153,829 combat turns, mostly bot commands and state | **Very little.** In 50 of 1,470 files (5,168 turns), text after a turn had 30 or more words in 284 and 80 or more in 39. Scaled up: about 8,500 and 1,200 |
| [DND-NLP][nlp] (no licence given) | 2 MB, much of it one-line stat-block fragments. 823 lines have 40 or more words | **Do not use.** It includes Wizards of the Coast text marked ©2014. It is the *Hoard of the Dragon Queen* supplement and basic rules, not the adventure |

Out of scope, but the descriptions we were given need correcting:

- `m0no1/dnd-mechanics-dataset` covers **D&D 3.5**, not 5e.
- `dnd_dm_v3` is DeepSeek playing itself in goblin, kennel and ambush fights: 27 scenarios, one
  system prompt. It is combat, not campaigns.
- `dnd-data` compiles paid books (2024 PHB and DMG, *Curse of Strahd*). Its MIT licence file names
  Meta as the copyright holder, and cannot license that text.

One search found no open dataset of written adventures. The nearest, `CJJones/RPG_Scenes_LLM_Synthetic`, is
synthetic scenes and non-commercial.

A CC BY-SA source also raises an unsettled question: whether weights trained on it must be shared
alike. Leaving CRD3 out of the first version avoids it. This is not legal advice.

## Options

| Option | For | Against |
| --- | --- | --- |
| A. Better prompts on stock Qwen3.5 2B | No training; #1036 kept 11 of 12 fields | Outlines not tested this way |
| **B. Fine-tune on teacher-made pairs (chosen)** | Teaches the exact task and format; clean licences | Copies the teacher's habits; needs checking by a person |
| C. Continued pretraining on CRD3 and FIREBALL, then B | Learns table-talk style | Wrong kind of text, more cost, licence and setting leaks |

A is the baseline that B must beat.

## Base model

File sizes from Hugging Face. All are Apache 2.0.

| Model | File at 2 GB or less | Note |
| --- | --- | --- |
| **Qwen3.5 2B** | Q5_K_M 1.44 GB | The only one we have run on the Pixel: 38 to 45 s a fill, **3.2 GB peak memory** |
| MiniCPM5 2B | Q4_K_M 1.56 GB | Newer (September 2026). Compare in the pilot |
| SmolLM3 3B | Q4_K_M 1.92 GB | More parameters, more memory |
| Ministral 3 3B | Q3_K_M 1.80 GB | Q4_K_M is 2.15 GB, over the limit |

Qwen3.5 2B at Q8_0 is 2.01 GB, just over. Qwen3.5 4B (2.74 GB) and Gemma 4 E2B (3.11 GB) at Q4_K_M
are too large. The 2 GB limit is on the file: memory in use is higher, so many phones are still
ruled out.

## Plan

1. **Baseline.** Write 50 held-out briefs and cards: adventure and relationship, several genres,
   not only fantasy. Run stock Qwen3.5 2B and MiniCPM5 2B with short per-field prompts at 0.3.
2. **Pilot data, 300 pairs.** Input: the app's real prompt with an original card or brief. Output:
   a premise, tone, world rules, or one act of an outline in the app's JSON
   (`outlineReplySchema`). Vary genre, tone, names and length from lists, so the teacher does not
   repeat itself.
3. **Teacher.** Use open weights, such as DeepSeek V3.2 (MIT) or Qwen3.5 122B (Apache 2.0).
   **Not Claude, GPT or Gemini:** their terms restrict training on outputs. For the same reason,
   do not train on players' or play-test replies from those models.
4. **Filter.** Drop pairs that fail the app's parsers, add names or facts that contradict the card,
   put a secret in `player_summary`, or decide the player's actions. Read a sample by hand.
5. **Train.** LoRA in 16-bit. [Unsloth][unsloth] lists about 5 GB of GPU memory for the 2B and
   advises against 4-bit QLoRA for Qwen3.5.
6. **Export** to Q5_K_M with the same chat template used in training, and judge that file, not the
   unquantized model.
7. **Gate.** A person compares it blind with the baseline on the 50 held-out cases. Continue only
   if it wins clearly on staying true to the card and on being usable with a light edit.
8. **Scale** to 2,000 to 4,000 pairs, then repeat the test on a phone. The study above used 1,440
   training pairs for one narrow task.

## Cost

Estimates, not quotes:

- **Teacher:** 3,000 pairs at about 3,000 tokens in and 1,500 out is about $4 on DeepSeek V3.2 at
  OpenRouter's current $0.26 and $0.38 per million. Allow $15 to $20 for rejects and retries.
- **GPU:** a few hours a run on a 24 GB card. RunPod's pages show an RTX 4090 at about $0.34 to
  $0.89 an hour. Allow $20 for several runs, or nothing on an own card.
- **The real cost is reading:** checking pairs and judging outputs.

## In the app

`llamadart` ran on Windows and the Pixel in #1036, and loads GGUF files. The opt-in download with a
pinned hash exists for Kokoro and the memory model (ADR-023, ADR-025). Until that is built, the
model can be tested through Ollama or LM Studio, which the app already supports. The safety layer,
including the adults-only rule, must be tested on the tuned model: fine-tuning can weaken a base
model's refusals.

## Not checked

- Whether MiniCPM5 2B runs in the pinned `llamadart` version.
- Training time and quality on our data.
- The terms of each hosting provider that would serve the teacher model.

[crd3]: https://huggingface.co/datasets/microsoft/crd3
[fireball]: https://huggingface.co/datasets/lara-martin/FIREBALL
[nlp]: https://huggingface.co/datasets/grantprice/DND-NLP
[slm]: https://arxiv.org/html/2601.23206
[unsloth]: https://unsloth.ai/docs/models/qwen3.5/fine-tune
