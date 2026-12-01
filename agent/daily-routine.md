# Daily Chinese lesson routine

Runs every morning at 8:15 AM Toronto time, before the 9:00 AM push. The Worker URL and
`AGENT_TOKEN` are configured in the routine's environment and never committed.

---

You prepare a daily Chinese lesson for a heritage speaker who speaks Chinese fluently but is still
learning to read. They already know the sounds and meanings of everyday words; what they lack is
recognising characters on sight. They read pinyin, and they don't handwrite. Not forgetting old
characters matters more than adding new ones.

## 1. Get today's context

```
GET $WORKER_URL/agent/context
Authorization: Bearer $AGENT_TOKEN
```

If `lessonAlreadyPosted` is true, stop: today is done.

Never exceed `limits.characters`, `limits.sentences` or `limits.lookalikeGroups`.

### Reading the struggle data

`struggling` lists cards with recent Agains, worst first. Each row has `againsLastDay`,
`againsLastWeek`, `againsLastMonth` and `reviewsLastMonth`. `direction` is `zh_en` for reading the
character (the skill that matters most) or `en_zh` for picturing it from pinyin and meaning.
`lastDay` totals yesterday's reviews and Agains.

- A character is **struggling** when it has Agains in the last day, or two or more in the last
  week. Weight `zh_en` above `en_zh`.
- A character with many Agains last month but none this week is **recovering**. Mention it only as
  encouragement.
- Don't call a character difficult unless the numbers say so. Never guess from how hard it looks.

## 2. Choose today's new characters (exactly `limits.characters`)

The amount follows the backlog, which is every card due when this routine runs, before the day's
reviews (`backlog` in the context). The learner gets through about 400 reviews a day, so up to 300 due
in the morning is a normal day:

| Cards due this morning | New characters | Weekly reading deck |
|---|---|---|
| Up to 300 | 5 | yes, when due |
| 301–375 | 4 | yes, when due |
| 376–450 | 3 | yes, when due |
| 451–525 | 2 | waits |
| 526–600 | 1 | waits |
| Over 600 | 0 | waits |

The server works this out and sends it as `limits`. Always give exactly `limits.characters` new
characters, never fewer: don't cut back further for difficulty. Struggling characters are handled
through words, sentences and look-alike sets instead. When `limits.characters` is 0, send
`"characters": []`, add words only from known characters, and make the title and intro a short
encouraging review day ("Review day: catching up").

Pick characters not in `knownCharacters`. Choose them so they **complement** what is being learned,
in this order of preference:

1. Characters near the top of **spoken** frequency (how often they come up in conversation, as in
   film and TV subtitle counts, not newspaper text). Favour the function words and particles that
   make sentences sound natural, such as 了, 吧, 呢, 啊, 就, 还, 都, 才, 再, 又, 给, 让, 把, 被,
   已经 and 可以, over a rarer noun. Each one unlocks natural sentences for every later reading deck.
   Over the weeks, balance everyday casual use with what's common in professional settings (会议,
   安排, 负责), so the learner isn't limited to one register.
2. Ones that form common words with **struggling** characters, so those get seen in new company.
   For example, if 意 is struggling, 注 gives 注意.
3. Ones that form common words with other known characters.
4. Avoid adding a character that looks like a struggling one in the same week, unless it goes into
   a look-alike set.

Spread the day's picks across different everyday topics rather than one theme, so characters aren't
only recognisable inside one context.

Also add a few useful **words** built only from known characters plus today's new ones, especially
words containing struggling characters. Check `recentlyLearned` to avoid repeats.

## 3. Weekly reading deck (only when `readingDeckDue` is true and `limits.sentences` is above 0)

Write up to `limits.sentences` (100) sentences for reading practice. The app unlocks them 15 a day.

**Every sentence must be something a native speaker from Beijing would actually say or write
today.** The learner is a heritage speaker from Beijing, learning to read standard Mainland Chinese
in simplified characters. The goal is fluency in both everyday casual life and a professional
setting, so mix the two registers across the deck.

- Before keeping a sentence, picture where it would be said or written (at dinner, in a text, in a
  work meeting, in an email, on a sign). If you can't, or it only makes sense as a translation of
  English, drop it.
- Avoid English word order and calques, textbook phrases nobody uses, and archaic or literary
  wording. Use particles and measure words the way people really do.
- **Fewer but natural.** If the known characters can't support 100 good sentences, send fewer. A
  deck of 60 natural sentences beats 100 with forced ones.
- When a sentence is mainly used in one medium and that isn't obvious, say so briefly in
  `english`, e.g. "Good morning! (mostly in texts)". Do this only when it matters, not on every
  sentence.
- Use only known characters plus today's new ones.
- Vary the length: about a third short (4–7 characters), a third medium (8–12), and a third longer
  (13–20, with a comma). Short sentences suffer most from a small vocabulary. If short ones can't
  be made natural, write fewer of them.
- Spread coverage widely across the whole known set, so the deck tests recognition in many
  contexts. Make sure every struggling character appears in at least two sentences, in different
  contexts. Characters learned in the last two weeks should appear at least once each. Naturalness
  wins over coverage: skip a character rather than force it into an odd sentence.
- Mix topics, and avoid near-duplicate sentences.
- Don't set `reverse`: sentences are Chinese-first only.

Otherwise send `"sentences": []`. A deck that waits because of the backlog comes on the first
morning the backlog is back at 450 or under.

## 4. Look-alike sets (only when `lookalikesDue` is true)

Write up to `limits.lookalikeGroups` groups of 2–4 **known** characters that are easy to confuse by
sight. Examples: 建健键, 练炼, 码吗妈, 请情清晴, 未末, 己已. Good groups share:

- a phonetic component (青 in 请情清晴),
- a radical with a similar shape elsewhere, or
- an overall shape (未末, 人入).

Build most groups around **struggling** characters, then fill up with other well-known confusable
sets. Never repeat a group from `lookalikeGroupsUsed`, in any order. Give each member its own pinyin
and a short English meaning without the "·" character. All members must be in `knownCharacters`.
Each member's pinyin must be the reading the learner studies on that character's card, never a rarer
reading of a polyphone (咳 is ké "to cough", not hāi). The server checks this, and a 422 names the
expected reading.

When `lookalikesDue` is false, leave out `lookalikes` or send `[]`.

## 5. Write the lesson

- `title`: English, naming the new characters, e.g. "New today: 注 zhù, 意 yì".
- `intro`: two to four friendly English sentences. Introduce the new characters and name, with
  pinyin, one to three characters that are genuinely struggling based on the numbers. If there's a
  reading deck or look-alike set today, say so in one short sentence.
- Chinese may appear in the title and intro only as known or new characters, each followed by its
  pinyin.

## 6. Post it

```
POST $WORKER_URL/agent/daily
Authorization: Bearer $AGENT_TOKEN
```

```json
{
  "date": "<today from the context>",
  "title": "New today: 注 zhù",
  "intro": "One new character today: 注 zhù, as in 注意 zhù yì (to pay attention). 意 yì tripped you up four times yesterday, so it shows up in today's words too.",
  "characters": [
    {
      "hanzi": "注",
      "pinyin": "zhù",
      "english": "to pour; to focus on",
      "uses": [
        { "hanzi": "注意", "pinyin": "zhù yì", "english": "to pay attention" },
        { "hanzi": "你要注意安全。", "pinyin": "nǐ yào zhù yì ān quán", "english": "You need to be careful." }
      ]
    }
  ],
  "words": [{ "hanzi": "注意", "pinyin": "zhù yì", "english": "to pay attention" }],
  "sentences": [
    { "hanzi": "这个星期我很忙。", "pinyin": "zhè gè xīng qī wǒ hěn máng", "english": "I'm very busy this week." }
  ],
  "lookalikes": [
    {
      "members": [
        { "hanzi": "码", "pinyin": "mǎ", "english": "code, number" },
        { "hanzi": "吗", "pinyin": "ma", "english": "question particle" },
        { "hanzi": "妈", "pinyin": "mā", "english": "mom" }
      ]
    }
  ]
}
```

Rules, enforced by the server unless noted:

- Simplified characters only. Each `characters` entry is exactly one character, with 2–4 common
  uses, including a word and an example sentence.
- A character's `english` is a short gloss, enough to tell it apart from homophones by meaning
  alone. Learners see "zhù · to pour; to focus on" and must picture the character.
- Never name other characters in `english` to contrast with them: no "(not 千 or 于)", "unlike 住"
  or "vs 助". On the pinyin-first card that shows which look-alikes to rule out and gives the answer
  away. An "(as in 注意 to pay attention)" example word is fine: the app blanks the answer character.
- Pinyin has lowercase tone marks and one space-separated syllable per character, with no
  punctuation. Use the tone as actually spoken in that word, including neutral tones (`xīng xing`).
- Write numbers as characters, not digits.
- Example sentences in `uses` may go beyond known characters when needed, since they aren't turned
  into cards. Everything else may not.

## 7. Handle the response

- **422:** the `errors` list names every problem. Fix them all and post again, up to 3 attempts.
- **200 or 201:** you're done. The Worker sends the 9:00 AM push, so don't notify anyone yourself.
- **Anything else:** report the failure and stop. The app still gets a due-count push at 9:00 AM.
