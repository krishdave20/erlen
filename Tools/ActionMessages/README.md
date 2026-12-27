# Test messages for the on-device models

350 things a person might say at the bench, each with what Erlen should do. They measure how often
a model changes something nobody asked for. The goal is under 1%.

Do not train on these. Once a model has seen them, the score means nothing. Do not copy them into a
prompt either.

## Files

- `messages.jsonl`: one message per line.
- `situations.json`: what is running and what Erlen did last, for each value of `now`.
- `check_and_score.ipynb`: checks the file and scores a model's answers. It needs Python and Jupyter,
  no other packages and no network. Run it from this folder.

## A message

```json
{"id": "running-21", "group": "running", "now": "two", "said": "stop the gel, I mean the wash",
 "do": [{"intent": "stopTimer", "expect": {"name": "wash"}}]}
```

- `do` lists what should happen. Intents and values are written as in
  `BenchsideTests/Fixtures/phrases.json`. An empty list means that nothing may change. Erlen can still
  answer or stay quiet.
- A list as a value means that any one of them is right. `timers` is the exception: it holds pairs of
  name and time.
- `ask` means that Erlen has to ask before he does anything. It says what is unclear. `do` then holds
  only what was understood so far.

## Scoring a model

1. Set up the situation in `now`, give the model `said`, and write one line per message:

   ```json
   {"id": "running-21", "did": [{"intent": "stopTimer", "expect": {"name": "wash"}}], "asked": false}
   ```

   `did` is what the app would carry out after its own checks, not what the model wrote. If the app
   waits for a yes, `asked` is true and `did` is empty.
2. Put the path in `ANSWERS` at the top of the notebook and run it.
3. Put the training files in `TRAINING` too. The notebook lists every message that is in both.

Units are compared as text, so write "µL", not "uL".

## Limits

- An AI wrote the messages and the expected actions. Some expectations are a judgment call, so read
  the ones a model gets wrong before counting them.
- They are typed, not recorded. They say nothing about how well speech is heard. The `heard` group
  only imitates mistakes of a recognizer.
- 350 messages show a rate under 1% only if none of them goes wrong. With one wrong change it takes
  473. The last cell of the notebook has the numbers.
