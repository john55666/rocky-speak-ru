# rocky-speak-ru

> Russian adaptation of [pedramamini/rocky_say](https://gist.github.com/pedramamini/fa5f6ef99dae79add220188419230642) — a rule‑based text transformer and TTS pipeline that mimics Rocky's speech patterns from *Project Hail Mary*.

The original works for English. This repo ports the same stylistics to Russian.
Key insight: in Russian there are no articles to drop, so the "broken grammar"
effect is produced by **lemmatizing every non‑function word via
[pymorphy3](https://github.com/no-plagiarism/pymorphy3)** — verbs become
infinitives, nouns collapse to nominative singular, adjectives to masculine
nominative. The result is exactly the kind of "alien learner" Russian that
suits Rocky.

TTS uses [Coqui XTTS v2](https://github.com/idiap/coqui-ai-TTS) (`language="ru"`)
with Rocky's reference audio as the speaker clone, so the generated voice is
recognizably his — with a heavy, in‑character accent.

## Example

```
Input:    Я тебя абсолютно не понимаю. Это просто невероятно!
Rocky-ru: Я ты да да да нет понимать. Это просто удивительный
          удивительный удивительный!

Input:    Вчера я видел удивительного кота. Он был большой и очень
          страшный! Но я не испугался.
Rocky-ru: Вчера я видеть удивительный удивительный удивительный кот.
          Он большой и очень опасный опасный опасный! Но я нет
          испугаться.
```

More examples in [`examples/README.md`](examples/README.md).

## What the transformer does

| Rule | Applied to Russian |
|---|---|
| Drop English articles `the/a/an` | No-op (Russian has no articles) |
| Strip verb endings to base form | Lemmatize every non-function word via pymorphy3 |
| `"amazing" → "amaze amaze amaze"` | 80+ entry `EMPHASIS_MAP`: "отлично" → "хороший хороший хороший", "ужасно" → "плохой плохой плохой", etc. |
| `"I don't understand" → "no understand"` | Regex `\bне\s+(\w+)\b` + POS check → `нет <infinitive>` |
| `"?" → ", question?"` | `"?" → ", вопрос?"` |
| Phrase-level rewrites | Russian `PHRASE_MAP`: "до свидания" → "пока. Но нет пока. Нет нет нет", "кажется" → "может быть", etc. |
| Drop `is/are/was/were` mid‑sentence | Drop `быть/являться/становиться` as auxiliaries |
| Proper-noun preservation | pymorphy3 Name/Surn/Patr/Geox tags + capital-in-midsentence heuristic |

## Requirements

- macOS or Linux
- Python 3.11 (3.12 also works with the `coqui-tts` fork)
- ffmpeg (for TTS)
- ~4 GB free disk (venv 1.7 GB + XTTS v2 model 1.9 GB + reference audio 22 MB)
- Network for first run (downloads XTTS v2 model from Hugging Face)

## Install

```bash
./install.sh
```

The installer:
1. Creates `~/.rocky_say/venv` on Python 3.11
2. Installs `torch`, `torchaudio`, `transformers==4.44.0`, `coqui-tts`, `pymorphy3`, `pymorphy3-dicts-ru`
3. Downloads Rocky's reference audio (22 MB) to `~/.rocky_say/`
4. Copies `rocky_ru` into `~/.rocky_say/` and creates a shell wrapper at `~/.local/bin/rocky_ru`

Ensure `~/.local/bin` is in your `PATH`.

If you only need the text transformer (no voice), you can skip the heavy
dependencies — see "Transformer only" below.

## Usage

```bash
rocky_ru "Привет, как у тебя дела?"            # transform + synth + play
rocky_ru -o out.wav "Сохранить в файл"         # save to file, no playback
rocky_ru --transform-only "Я тебя не понимаю"  # text only, no TTS
rocky_ru --raw "Озвучить без трансформа"       # skip the rule-based rewrite
rocky_ru -s 1.2 "Быстрее"                      # speed 1.2x
rocky_ru --show-original "текст"               # print original alongside
echo "текст" | rocky_ru                        # stdin
rocky_ru -f file.txt                           # read from file
rocky_ru -q "текст"                            # quiet mode (suppress TTS progress bars)
```

## Transformer only (no TTS)

If you don't need voice synthesis you can use the transformer as a
library with only `pymorphy3` installed:

```python
import sys
sys.path.insert(0, '/path/to/rocky-speak-ru')

from rocky_ru import rocky_ru_transform

print(rocky_ru_transform("Это просто невероятно!"))
# → Это просто удивительный удивительный удивительный!
```

Minimum deps for transformer-only mode:

```bash
pip install pymorphy3 pymorphy3-dicts-ru
```

## Performance

| Operation | Time |
|---|---|
| First TTS run (downloads 1.9 GB XTTS v2 model) | ~5 minutes |
| Subsequent TTS runs (cold start every time) | ~35–45 seconds |
| Transformer only | < 1 second |

To eliminate the per-call cold start, the original `rocky_say` supports a
`--server` persistent mode. Porting that to `rocky_ru` is a future
improvement — PRs welcome.

## Credits

- Original English version: [pedramamini/rocky_say](https://gist.github.com/pedramamini/fa5f6ef99dae79add220188419230642) by Pedram Amini. The transformer structure, reference audio, and overall architecture come directly from that work.
- Rocky character: Andy Weir's *Project Hail Mary*, voiced by James Ortiz in the 2026 film.
- [Coqui XTTS v2](https://github.com/idiap/coqui-ai-TTS) for voice cloning.
- [pymorphy3](https://github.com/no-plagiarism/pymorphy3) for Russian morphological analysis.

## License

This repository's original code (the `rocky_ru` transformer) is released under the MIT license — see [LICENSE](LICENSE).

**However, running the TTS pipeline triggers these additional restrictions:**

- **XTTS v2** is under Coqui's [Coqui Public Model License 1.0.0 (CPML)](https://coqui.ai/cpml) — **non‑commercial use only**.
- **Rocky's voice design** is the intellectual property of the film's production company. Use the cloned voice for personal experimentation only, not for redistribution, commercial products, or anything that could be confused with the official performance.

By using the audio pipeline in this repository you agree to these terms. If
you want commercial use, swap XTTS v2 for a commercially‑licensed TTS and use
your own reference speaker.
