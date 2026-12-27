# The Sunfire's Light — Voice Script: Adrian Sunwright

**Character:** Adrian Sunwright, a Magister of the Holy Order in Ark's Sun Temple. He is a scholar of
Light Magic and works alone in a forgotten workshop. He is curt and impatient with people, proud of
his expertise and obsessed with his research. Once the player has helped him he warms up and becomes
grateful, even friendly.

**Voice reference:** the male Magister voice from *Enderal: Forgotten Stories* (Sun Temple scholars). He should
sound middle-aged and educated, with an air of authority.

**Delivery:** All lines are neutral unless a direction says otherwise. Record each line as a separate
file named by its **Line ID** (e.g. `A4C_1.wav`), 44.1 kHz mono WAV, with ~0.2 s of silence at each end.

**Pronunciation:** *Pyrean* is said "Pie Re An"; the agreed names are listed in the
`enderal-voice-lines` skill. To agree first: *Dal'Marak*, *Nehrimese*, *Thalgard*, *Sunborn*,
*Sunwheel*. *6136* is a year: read it as "sixty-one thirty-six".

**38 recordings** in total. The two lines marked *(reused)* are read once.

**Recorded 2026-12-24** with Artlist's Eleven v4, voice *Bradford* (British). The takes are in
`Voice/source/VT_Male_Magister/`, named by Line ID; `tools/voice-files/11-voice-files.ps1 -Mod SunfiresLight` turns them into the
game's `.fuz` files. To redo a line, replace its take and re-run it. The voice has no emotion setting:
direction goes in square brackets before the words (`[irritated] I'm not an idiot.`), which the model
performs and does not read out. *6136* was sent as "sixty-one thirty-six".

---

## 1. Greetings before the player has proven themselves

Played when the player speaks to him before a certain point in the main story. He dismisses them, and the conversation ends.

| Line ID | Line | Direction |
|---|---|---|
| `A68_1` | I have no time for pathless, go bother the Nehrimese mages. | Dismissive, already turning back to his work. "Pathless" is an insult. |

## 2. First conversation

| Line ID | Player says | Adrian |
|---|---|---|
| `A46_1` | *Who are you?* | Adrian Sunwright, Magister of the Holy Order. Most keepers have forgotten this room exists, and I would thank you not to remind them. |
| `A6A_1` | *Why's that?* | Light Magic. Healing, warding, the mending of flesh. That is my craft, and people mostly keep me from it. I am the Order's foremost authority on the discipline, and its stronger tomes pass through my hands. Come to me if you seek them. Don't waste my time otherwise. |
| `A43_1` | *What do you have for sale?* | Powerful tomes of Light Magic for the path-abiding Keepers. |

Direction: `A46` is dry and guarded. `A6A` is proud, with a hint of grievance, and the last sentence is a brush-off. `A43` is the
one **pleased** line: he likes selling.

## 3. Greetings after the introduction (random, short)

Before the quest:

| Line ID | Line | Direction |
|---|---|---|
| `A76_1` | Yes? Be quick. | Impatient |
| `A77_1` | Mind the bench. Some of what is on it bites. | Distracted, a dry warning |
| `A78_1` | Ah. You again. | Mildly put out |

After the quest is complete:

| Line ID | Line | Direction |
|---|---|---|
| `A79_1` | My friend. The shelf is stocked, if it is the tomes you are after. | Warm, a changed man |
| `A7A_1` | Still burning. I check on it every morning. | Quiet pride, about his model |

## 4. The quest offer

The player asks about the small device on his table. The player then picks one of two answers to his
question (`A6C` or `A6E`), and the conversation continues from either one.

| Line ID | Player says | Adrian |
|---|---|---|
| `A4A_1` | *What are you working on? That device on the table looks ancient.* | Huh, oh that? It is a project of mine, a replica of the Sunwheel but much, much smaller. Do you know the story of it? |
| `A6C_1` | *I heard the story.* | Everyone agrees it was a catastrophe. Nobody asks what kind of light burns for two thousand years. I do. |
| `A6E_1` | *No, I can't say I have.* | Hmm. Well, the short version is it's a Pyrean device, originally designed to restore fertility to barren lands. |
| `A6E_2` | | In 6136 a Keeper named Dal'Marak woke it, hoping to make it suitable for a new settlement. |
| `A6E_3` | | Instead it malfunctioned, and the land has been permanently contaminated and ruined ever since. |
| `A6E_4` *(reused)* | | Everyone agrees it was a catastrophe. Nobody asks what kind of light burns for two thousand years. I do. — **same audio as `A6C_1`** |
| `A70_1` | *You're studying the Sunwheel?* | Yes! Well, actually the region is inaccessible, with Sunborn all over it. That little project there is a rough recreation of it. |
| `A72_1` | *Why would you want to recreate that? It caused a catastrophe in Thalgard.* | I'm not an idiot. My version is significantly smaller in scale. |
| `A72_2` | | But if I could get it working, even a smaller version like this one would be a gateway to true power in the light. |
| `A74_1` | *How so?* | The tomes on that shelf are everything the Order lets me sell. |
| `A74_2` | | They serve the Order well, but my studies suggest that more powerful tomes of Light Magic could be possible with the right source. |
| `A74_3` | | Dal'Marak's Sunwheel still burns there, and the crystals around it have drunk its light for two thousand years. |
| `A74_4` | | If I could get a sample of that light, I could finish work no Magister has attempted. |
| `A4C_1` | *I'll bring you a sample.* | You would? Well, that would be most helpful. |
| `A4C_2` | | Take this lantern. Hold it to one of the crystals and it will drink its fill. |
| `A4C_3` | | But understand what I am asking. The air there breeds Arcane Fever with every breath, and something lives among the crystals. |
| `A4C_4` | | Stronger people than you have not come back. Take ambrosia with you. If the fever doesn't get you, the Sunborn will. |

Direction: `A4A` is caught off guard, then he warms to his favourite subject. In `A6E` he lectures, a little
condescending. `A70` starts with an eager "Yes!" and then corrects himself. `A72_1` is irritated and `A72_2` is
eager. In `A74` he is a little sore about the Order's limits in `_1`, ambitious by `_4`. `A4C` starts out surprised and pleased, and
from `_3` on he is grave and earnest.

## 5. While the quest is under way

| Line ID | Line | Direction |
|---|---|---|
| `A80_1` | Back so soon? The lantern stays empty until it has seen the Sunfire. | Wry, a little impatient |

## 6. The hand-in and the experiment

| Line ID | Player says | Adrian |
|---|---|---|
| `A53_1` | *I have your sample of the Sunfire's light.* | You have... Give it here. Carefully. |
| `A53_2` | | Look at it. Two thousand years, and it has not dimmed by a breath. Every text I own says this cannot be carried. |
| `A53_3` | | Now stand back. I have waited years to try this. |

He then walks to the model and casts a spell at it. When it lights up, he turns to the player and speaks first:

| Line ID | Line | Direction |
|---|---|---|
| `A65_1` | Remarkable! | An awed exclamation, the emotional peak of the quest |

Direction: in `A53_1` he can hardly believe it (a breathless pause on the "..."). `A53_2` is reverent, almost a whisper. `A53_3` is focused and nervous.

## 7. The reward

| Line ID | Player says | Adrian |
|---|---|---|
| `A59_1` | *Did it work?* | It worked. Look at it. The model burns with the same light as the Sunfire itself, and it burns steadily. |
| `A59_2` | | That is what I could never prove. The light can be bound, and what can be bound can be written down. The Master tomes of Light Magic are no longer beyond me. |
| `A59_3` | | I will have them on my shelf from now on. But the first one is yours, my new friend, and it costs you nothing. |
| `A59_4` | | So. Which will it be? |
| `A5B_1` *(reused)* | *(the player picks one of five tomes)* | Then it is yours. Use it well. Come back when you want the others. And thank you. |

Direction: in `A59` he is triumphant but under control, and he turns sincere and generous at `_3`. In `A5B` he is warm, and the
"And thank you" is heartfelt. **Record `A5B_1` once**; the same audio is used for all five tome choices
(`A5D_1`, `A5F_1`, `A61_1`, `A63_1`).

## 8. Idle mutters

He mutters these to himself at his bench, not to the player. Play them half under the breath, lost in thought.

| Line ID | Line | Direction |
|---|---|---|
| `A7C_1` | Binding light... no. The ratio is wrong. Again. | Frustrated, working something out |
| `A7D_1` | Two thousand years, and not a flicker. How? | Puzzled wonder |
| `A7E_1` | Where did I put the Dal'Marak notes... | Rummaging, absent-minded |

