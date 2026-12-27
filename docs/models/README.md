# The models in the app

Decided by the user on 27 December 2026. The app code for this is on branches that are not merged yet,
so this page is a draft to work from. Nothing here is built.

## What was decided

- Both Liquid AI models are built into the app. Nothing is downloaded, so the app still makes no
  network calls and works on iOS 17.
- Erlen stays away from Apple's AI unless it is needed.

| Model | Size | Add-on |
| --- | --- | --- |
| LFM2.5 | about 0.7 GB | `lfm25-actions.gguf` |
| LFM3 | about 1.05 GB | `lfm3-actions.gguf` |

Together that is about 1.75 GB. Apple allows 4 GB for an app.

## When Apple's AI is used

This is about Apple's language model. Turning speech into text is still Apple's speech recognition,
on the phone.

Proposed order for each sentence, to be confirmed by the user:

1. The fixed rules, as now.
2. The Liquid model the person picked.
3. The other Liquid model, if the first one is missing or fails.
4. The fixed rules alone. Erlen says so if they don't get it either.

Apple's model is used in one case: the person picked it in Settings. It is never picked for them and
never steps in by itself.

What has to change in the unmerged code:

- Today Apple's model steps in when the picked model is missing, still loading or fails. Steps 3 and 4
  replace that. While a model loads, Erlen waits for it or uses the fixed rules.
- The line "If the one you picked isn't ready, Apple's steps in where the phone has it. Otherwise
  Erlen goes by fixed rules." becomes: "If the one you picked isn't ready, the other one steps in.
  Otherwise Erlen goes by fixed rules."
- Apple's row goes last in the list of choices, after "No AI".
- The suggestions in My week use Apple's model (`OnDeviceWriter`). They need a Liquid model, or they
  stay off unless the person picked Apple's.
- "How Erlen works" says that Apple's language model rewords requests and writes answers. That text
  has to name the Liquid models.

## The license

Both models are meant to be under the LFM Open License v1.0, in `LFM-LICENSE.txt` next to this page.
It is not an open source license. Erlen's own code stays MIT.

- We may ship the models and our add-ons, in a free or a paid app, while we make less than
  $10 million a year (section 5).
- A company with $10 million a year or more has no license for commercial use, and that includes its
  staff using Erlen for work. Research that is not commercial is not limited.
- We have to include the license, keep Liquid AI's notices and say which files we changed (section 4).
- We may name Liquid AI to say where the models come from, and no more than that (section 7).

This is a reading of the text, not legal advice.

### Text for `THIRD_PARTY_NOTICES.md`

> ## LFM2.5 and LFM3
>
> - What: the two language models that work out what you mean.
> - Where from: Liquid AI, <https://huggingface.co/LiquidAI>. The models are not changed.
> - License: LFM Open License v1.0. The full text is in `docs/models/LFM-LICENSE.txt`. It is not an
>   open source license, and it does not cover commercial use by a company with $10 million or more
>   in yearly revenue.
> - Changed by us: `lfm25-actions.gguf` and `lfm3-actions.gguf` are our own add-ons, trained on top of
>   the models.

### Line for the page where people pick a model

> Working for a company that makes $10 million or more a year? Liquid AI's license doesn't cover using
> its models for that work. Pick No AI or Apple's.

## To check on the Mac

- [ ] Compare `LFM-LICENSE.txt` with the LICENSE file that came with each model. This copy is from the
      ScanCode license database, version 33.0.0. LFM3 is under the same license only according to
      other websites so far.
- [ ] Look for a NOTICE file next to each model. If there is one, it has to go into the app too.
- [ ] Confirm that the model files are the ones from Liquid AI. If we made them smaller ourselves, the
      notice has to say so.
- [ ] Put the license into the app, where Credits can open it.
- [ ] Measure memory and speed on the oldest iPhone that runs iOS 17. Hide a model that doesn't fit.
- [ ] Keep the model files out of git. GitHub refuses files over 100 MB.
