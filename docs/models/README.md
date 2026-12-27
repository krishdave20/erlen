# The on-device models

Decided by the user on 27 December 2026. The app code for this is on branches that are not merged yet,
so this page is a draft to work from. The download itself is written, but not compiled, tested or
connected to anything. See "What is written".

## What was decided

- No model is built into the app.
- Onboarding offers the smaller Liquid AI model as a download.
- Someone who says no is offered Apple's AI, if the phone has it.
- Someone who says no to that too gets no AI. The fixed rules still work.
- The larger model can be downloaded in Settings.
- Erlen stays away from Apple's AI unless it is needed.

| Model | Size | Where it is offered |
| --- | --- | --- |
| LFM2.5, the smaller one | about 0.7 GB | Onboarding and Settings |
| LFM3, the larger one | about 1.05 GB | Settings |

This is about Apple's language model. Turning speech into text is still Apple's speech recognition, on
the phone.

## The network rule

`CLAUDE.md`, `README.md`, `PLAN.md` and `FEATURES.md` now allow this download and nothing else. The user
said yes on 27 December 2026, as long as it stays private. For the download that means:

- No account, no identifier and no token. The request asks for a file and carries nothing else of ours.
- Hugging Face sees the person's IP address, as with any download. The app says where the file comes
  from before it starts.
- When the download is built, change "makes no network calls today" in `README.md`, and check the sign
  "On this phone, works offline" and the App Store privacy answers. The sign stays true for listening
  and answering.

## How it should behave (proposed)

- Nothing downloads without a tap. The size shows before it starts.
- It waits for Wi-Fi. There is no choice for mobile data.
- Onboarding goes on while it downloads. Until the model is ready, Erlen uses the fixed rules.
- A download can be stopped and picks up where it left off. If there is not enough space, the app says
  so before it starts.
- The file is checked against a known checksum before it is used.
- Settings shows what is on the phone and how big it is, and can delete it. Models are left out of
  phone backups.
- If the picked model is missing or fails, the other Liquid model steps in if it is on the phone.
  Otherwise the fixed rules do. Apple's model never steps in by itself.

## Where the files come from (open)

- **Liquid AI's page on Hugging Face.** Works on iOS 17 and costs nothing. Pin one exact version. It
  only works if we use their files unchanged. Our add-ons would have to come with the app or from
  somewhere else. Hugging Face sees the person's IP address, as with any download.
- **Apple's hosted asset packs.** Apple hosts them, but they seem to need iOS 26, and Erlen supports
  iOS 17.

Suggested: Hugging Face for the models, and the add-ons inside the app if they are small. Their size
still has to be checked.

## What is written

New files only, so they don't touch the unmerged code. They were written without a Swift compiler, so
expect to fix a line or two. Nothing opens them yet, so nobody can reach the download in the app.

- `Core/Storage/ModelFiles`: which files there are, and the store that checks, keeps and deletes them.
- `Features/ModelDownload`: the download, the row for Settings and the questions for onboarding.
  `BackgroundFetcher.swift` is the only file with network code.
- `Resources/Models.xcstrings`: the words. New copy, to be read by the user.
- `BenchsideTests/ModelDownload`: tests that never use the network.
- `Resources/PrivacyInfo.xcprivacy`: says that the app checks for free space.

To connect it, on the branch with the models:

1. Build, and run the tests in `BenchsideTests/ModelDownload`.
2. Run `sh Tools/model-facts.sh Benchside/Resources/Models`. It compares our model files with Liquid
   AI's and prints a `proof` for each. Put those into `ModelFile.swift`. Until then the app says
   "Can't be downloaded yet."
3. Add "Models" to `Copy.tables`.
4. In `BenchsideApp`, make one `ModelDownloads(fetcher: BackgroundFetcher())`, and call `catchUp()` at
   launch. There must be only one.
5. Give the engine the downloaded files: `LocalMind(find: ModelStore.standard.find)`. It looks in the
   app first, so the add-ons can stay there. Use `onArrival` to load a model when it arrives.
6. In `ErlenAIPicker`, put a `ModelDownloadRow` under each Liquid model. Its list now hides models
   without a file, and has to show them.
7. In onboarding, use `ModelOffer` in place of the picker, and save the pick with
   `ErlenAI(rawValue: pick.rawValue)`.
8. Take the model files out of `Resources/Models`, but leave the add-ons.
9. Try it on a phone: lock it halfway, close the app halfway, turn Wi-Fi off, and ask Erlen something in
   airplane mode afterwards.

## What has to change in the unmerged code

- Today the smaller model is preselected and all four choices show at once. Onboarding should ask one
  thing at a time, in the order above.
- Today Apple's model steps in when the picked one is missing, still loading or fails. It should not.
- The line "If the one you picked isn't ready, Apple's steps in where the phone has it. Otherwise
  Erlen goes by fixed rules." becomes: "Until it's ready, Erlen goes by fixed rules."
- The suggestions in My week use Apple's model (`OnDeviceWriter`). They need a Liquid model, or they
  stay off unless the person picked Apple's.
- "How Erlen works" says that Apple's language model rewords requests and writes answers. That text
  has to go by what the person picked.

## The license

Both models are meant to be under the LFM Open License v1.0, in `LFM-LICENSE.txt` next to this page.
It is not an open source license. Erlen's own code stays MIT.

- We may ship the models and our add-ons, in a free or a paid app, while we make less than
  $10 million a year (section 5).
- The same limit applies to a company that uses the models itself, by its own revenue (section 5b).
  That is between the company and Liquid AI. Research that is not commercial is not limited.
- If we pass on the models or our add-ons, we have to include the license, keep Liquid AI's notices
  and say which files we changed (section 4).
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

### What people are told

Decided by the user on 27 December 2026: the app doesn't ask where someone works, shows no warning about
company size, and offers the Liquid models to everyone. The license doesn't tell us to ask. It can be
read from the download and from Credits, so anyone it affects can find it.

## To check on the Mac

- [ ] Compare `LFM-LICENSE.txt` with the LICENSE file that came with each model. This copy is from the
      ScanCode license database, version 33.0.0. LFM3 is under the same license only according to
      other websites so far.
- [ ] Look for a NOTICE file next to each model. If there is one, show it in the app too.
- [ ] Confirm that the model files are the ones from Liquid AI. If we made them smaller ourselves, they
      can't come from Liquid AI's page, and the notice has to say so.
- [ ] Put the license into the app, where Credits and the download can open it.
- [ ] Measure memory and speed on the oldest iPhone that runs iOS 17. Hide a model that doesn't fit.
- [ ] Keep the model files out of git. GitHub refuses files over 100 MB.
