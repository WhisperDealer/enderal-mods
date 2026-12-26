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
`Voice/source/VT_Male_Magister/`, named by Line ID; `tools/11-voice-files.ps1` turns them into the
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

---

<!-- TALIA:BEGIN (generated by tools/10-talia-voice-script.ps1 from the plugin's records; edit the generators, not this section) -->

# The Silent Cloister — Voice Script: Talia Flamedrink

**Character:** Talia Flamedrink, an Apothecarius of the League who works in the alchemy shop of
Ark's Sun Temple beside Torius Flamedrink. She is a Half Aeterna, a healer who once taught Elementalism
to the League's novices. She is dry, practical and unsentimental, with little patience for mages
who hurt themselves. Before the player joins the Holy Order she is a haughty stranger; afterwards
she is a colleague. Her younger sister Maren is a novice at the League's monastery in the north,
and her worry about her sits under everything she says in the quest.

**Voice reference:** her voice in the base game is Enderal's female noblewoman (`VT_Female_Noblewoman01`).
The new recording replaces it, so it need not match it; she should sound educated and in her thirties or forties.

**Delivery:** all lines are neutral unless a direction says otherwise. Record each response as a
separate file named by its **Line ID** (e.g. `DB5_2.wav`), 44.1 kHz mono WAV, with ~0.2 s of silence at each end.

**Pronunciation:** the agreed names (*Apothecarius*, *Maren*, *Myrad*, *Torius*) are listed in the
`enderal-voice-lines` skill.

**Recorded 2026-12-26** with Artlist's Eleven v4, voice *Lea*, accent setting German. The takes are in
`Voice/source/_TSC_VT_Talia/` (gitignored: local only, until Artlist confirms raw takes may be public), named by Line ID; `tools/11-voice-files.ps1` turns them into the game's
`.fuz` files. To redo a line, replace its take and re-run it.

**Where the game looks for the files.** Talia has a voice type of her own, `_TSC_VT_Talia`. Each
finished line goes, as a `.fuz` (or `.wav` + `.lip`), into

```
Sound\Voice\Master Tomes.esp\_TSC_VT_Talia\
```

under the name in the *Voice file* column. The name is built from the first 10 characters of the
quest's EditorID, the first 15 of the topic's, the line's FormID as eight hex digits and the
response number; the pattern was read off Enderal's own voice archive. A light plugin's FormID is
written with its load index zeroed (`00000D82`): that was seen working
in game with Adrian's lines on 2026-12-24.

## 1. Greetings, and her lines from the base game

Thirteen lines are hers already: the first two greetings below and all of "Crime and combat".
Enderal has her say them in the noblewoman's voice; their text is unchanged and they are re-recorded
in her own. The originals, for comparison, are
`sound\voice\skyrim.esm\vt_female_noblewoman01\genericdia_genericdialogue_00<FormID>_1.fuz` in
`L - Voices.bsa`. The old FormIDs, in the order of the tables: Hellos `14BC77`,
`14BC78`; trespass `14BC5C`; corpse `14BC7E`; assault `14BC60`; attack `096841`-`096843`; hit `09683D`-`09683F`;
death `09684A`, `09684B`.

Greetings. The first two are for a player who has not joined the Holy Order, the next two for
one who has, and the last for one who has finished her quest:

| Line ID | Player says | Talia | Voice file |
|---|---|---|---|
| `D82_1` |  | An Outlander... What are you doing in this part of the city? Shouldn't you be... I don't know somewhere else? | `_TSC_Talia__TSC_Talia_Hell_00000D82_1.fuz` |
| `D83_1` |  | Keep walking. | `_TSC_Talia__TSC_Talia_Hell_00000D83_1.fuz` |
| `D84_1` |  | Walk blessed, Prophet. Mind the retorts, they're hot. | `_TSC_Talia__TSC_Talia_Hell_00000D84_1.fuz` |
| `D85_1` |  | If it's potions you want, Torius keeps the ledger. If it's fire, ask me. | `_TSC_Talia__TSC_Talia_Hell_00000D85_1.fuz` |
| `D86_1` |  | Walk blessed, my friend. I put Maren's name in the front of every copy. | `_TSC_Talia__TSC_Talia_Hell_00000D86_1.fuz` |

Direction: `D82_1` is cool and puzzled, looking the Outlander up and down. `D83_1` is a curt dismissal.
`D84_1` and `D85_1` are busy but civil, to the Prophet. `D86_1` is warm: the player is a friend now.

Crime and combat:

| Line ID | Player says | Talia | Voice file |
|---|---|---|---|
| `D8B_1` |  | Hey, what are you doing in here? Get out of here, right now, or I'll call the guards! | `_TSC_Talia__TSC_Talia_Tres_00000D8B_1.fuz` |
| `D8D_1` |  | By the righteous path... Guards!!! | `_TSC_Talia__TSC_Talia_Noti_00000D8D_1.fuz` |
| `D8F_1` |  | Ahhhh! | `_TSC_Talia__TSC_Talia_Assa_00000D8F_1.fuz` |
| `D91_1` |  | Ghhhhh! | `_TSC_Talia__TSC_Talia_Atta_00000D91_1.fuz` |
| `D92_1` |  | Gah! | `_TSC_Talia__TSC_Talia_Atta_00000D92_1.fuz` |
| `D93_1` |  | Gph! | `_TSC_Talia__TSC_Talia_Atta_00000D93_1.fuz` |
| `D95_1` |  | Ugh! | `_TSC_Talia__TSC_Talia_Hit_00000D95_1.fuz` |
| `D96_1` |  | Ah! | `_TSC_Talia__TSC_Talia_Hit_00000D96_1.fuz` |
| `D97_1` |  | Ph! | `_TSC_Talia__TSC_Talia_Hit_00000D97_1.fuz` |
| `D99_1` |  | Uph.... | `_TSC_Talia__TSC_Talia_Deat_00000D99_1.fuz` |
| `D9A_1` |  | Gah... | `_TSC_Talia__TSC_Talia_Deat_00000D9A_1.fuz` |

Direction: the trespass line is sharp and indignant, the corpse line a shocked shout, the assault line a scream.
The attack lines are effort grunts, the hit lines short pain grunts, the death lines a last breath.

## 2. Idle mutters

To herself at the alchemy table, half under her breath.

| Line ID | Player says | Talia | Voice file |
|---|---|---|---|
| `D88_1` |  | Hm. Too much glimmerdust again. | `_TSC_Talia__TSC_Talia_Idle_00000D88_1.fuz` |
| `D89_1` |  | Three moons, and not one letter. | `_TSC_Talia__TSC_Talia_Idle_00000D89_1.fuz` |

Direction: `D88_1` is mild annoyance at her own mixture. `D89_1` is quiet and worried; it stops once the player has brought news.

## 3. Conversation after the player has joined the Order

| Line ID | Player says | Talia | Voice file |
|---|---|---|---|
| `D9D_1` | *Who are you?* | Talia Flamedrink, Apothecarius. I mend what the arcanists break, which is mostly themselves. | `_TSC_Talia__TSC_Talia_WhoT_00000D9D_1.fuz` |
| `D9D_2` |  | Before I came to Ark I taught Elementalism to the League's novices. Most of them thought fire was a toy. | `_TSC_Talia__TSC_Talia_WhoT_00000D9D_2.fuz` |
| `D9F_1` | *An Apothecarius who teaches Elementalism?* | Half of healing is heat and cold. You close a wound with one and slow a fever with the other. | `_TSC_Talia__TSC_Talia_Teac_00000D9F_1.fuz` |
| `D9F_2` |  | The League has always kept elementalists. We just don't boast of it. | `_TSC_Talia__TSC_Talia_Teac_00000D9F_2.fuz` |
| `DA2_1` | *What do you have for sale?* | Tomes, mostly. Look for yourself. | `_TSC_Talia__TSC_Talia_Bart_00000DA2_1.fuz` |
| `DA5_1` | *Tell me about your monastery.* | It stands at the northern end of the Frostcliff Mountains. A hard place, and a quiet one. My sister Maren is a novice there. | `_TSC_Talia__TSC_Talia_Mona_00000DA5_1.fuz` |
| `DA5_2` |  | The road has been snowed in for moons, and the Myrad has stopped flying. Nobody here will admit that it worries them. | `_TSC_Talia__TSC_Talia_Mona_00000DA5_2.fuz` |

Direction: `D9D` is dry, with a healer's humour. `D9F` is matter-of-fact, a point she has made before.
`DA2_1` is brisk. In `DA5` she is fond in `_1` and uneasy in `_2`.

## 4. The quest offer

Once the player has returned from the mountains with the Black Stone, Talia walks up to them in
her shop and speaks first (`DB3_1`). A player who walked away or said no can raise it again
with *You asked for my help.*, which gets the same three lines as *What is it?*.

| Line ID | Player says | Talia | Voice file |
|---|---|---|---|
| `DB3_1` |  | Prophet. A moment, please. I need your help, and I do not ask that lightly. | `_TSC_Silen__TSC_Cloister_A_00000DB3_1.fuz` |
| `DB5_1` | *What is it?* | My sister Maren is a novice at our monastery, in the north of the Frostcliff Mountains. I have not had a letter from her in three moons. | `_TSC_Silen__TSC_Cloister_W_00000DB5_1.fuz` |
| `DB5_2` |  | The road was snowed in, so I told myself that was the reason. Now the traders say it is open again, and still nothing comes down it. | `_TSC_Silen__TSC_Cloister_W_00000DB5_2.fuz` |
| `DB5_3` |  | Will you go there and find her for me? | `_TSC_Silen__TSC_Cloister_W_00000DB5_3.fuz` |
| `DD3_1` *(reused)* | *You asked for my help.* | My sister Maren is a novice at our monastery, in the north of the Frostcliff Mountains. I have not had a letter from her in three moons. | `_TSC_Silen__TSC_Cloister_R_00000DD3_1.fuz` |
| `DD3_2` *(reused)* |  | The road was snowed in, so I told myself that was the reason. Now the traders say it is open again, and still nothing comes down it. | `_TSC_Silen__TSC_Cloister_R_00000DD3_2.fuz` |
| `DD3_3` *(reused)* |  | Will you go there and find her for me? | `_TSC_Silen__TSC_Cloister_R_00000DD3_3.fuz` |
| `DB7_1` | *I'll find her.* | Thank you. She has my face and worse manners. You will know her. | `_TSC_Silen__TSC_Cloister_A_00000DB7_1.fuz` |
| `DB7_2` |  | Take this. It opens the main gate. I never gave it back when I stopped teaching there. | `_TSC_Silen__TSC_Cloister_A_00000DB7_2.fuz` |
| `DB7_3` |  | Walk blessed. And dress warmly. | `_TSC_Silen__TSC_Cloister_A_00000DB7_3.fuz` |
| `DD0_1` | *I can't promise that now.* | Then I will ask again. | `_TSC_Silen__TSC_Cloister_D_00000DD0_1.fuz` |

Direction: `DB3_1` costs her something: she is not used to asking. In `DB5` the worry is kept under
control in `_1`, she admits she has been fooling herself in `_2`, and `_3` is a plain request.
`DB7_1` is relief, with dry affection for her sister; `_2` is offhand, a small confession; `_3` is brisk again. `DD0_1` is level, without reproach.
**Record `DB5` once**; the same audio is used for `DD3`, saved under both sets of file names.

## 5. While the player is away

| Line ID | Player says | Talia | Voice file |
|---|---|---|---|
| `DB9_1` |  | Back already? It is a long road north. I can wait. | `_TSC_Silen__TSC_Cloister_H_00000DB9_1.fuz` |
| `DBA_1` |  | It works. Maren, you stubborn girl, it works. | `_TSC_Silen__TSC_Cloister_H_00000DBA_1.fuz` |
| `DD7_1` |  | Not yet. Some of these signs fight me. Come back when the day is out. | `_TSC_Silen__TSC_Cloister_H_00000DD7_1.fuz` |
| `DD8_1` |  | There you are. I have read it. All of it. | `_TSC_Silen__TSC_Cloister_H_00000DD8_1.fuz` |
| `DD9_1` |  | You have news. I can see it. Finish what you must, and then tell me all of it. | `_TSC_Silen__TSC_Cloister_H_00000DD9_1.fuz` |

Direction: `DB9_1` is patient, a little wry. `DD9_1` is for a player who has found Maren
and comes back too early: she reads it in their face and does not press. `DD7_1` is while she translates: distracted, tired.
`DD8_1` is a day later: spent, and holding something back. `DBA_1` is spoken straight after
she casts from the copy (section 7): breathless, close to tears and laughing at once.

## 6. The hand-in

The player has found Maren dead and brings her note, then the rubbing. Maren
believed the old inscription records a cure for the Red Madness.

| Line ID | Player says | Talia | Voice file |
|---|---|---|---|
| `DBD_1` | *I've been to the monastery.* | You are back. And you are not smiling. Tell me plainly. | `_TSC_Silen__TSC_Cloister_H_00000DBD_1.fuz` |
| `DC1_1` | *Maren is dead. The Red Madness broke out during the storm. She wrote you this.* | Give it here. | `_TSC_Silen__TSC_Cloister_L_00000DC1_1.fuz` |
| `DC1_2` |  | 'Do not be angry that I stayed.' Of course I am angry. I told her she would hate the cold, and she was happy there. | `_TSC_Silen__TSC_Cloister_L_00000DC1_2.fuz` |
| `DC1_3` |  | Thank you for bringing it. I would rather know. | `_TSC_Silen__TSC_Cloister_L_00000DC1_3.fuz` |
| `DC5_1` | *She thought the wall she was copying holds a cure for the Red Madness. I finished the copy.* | A cure. So that is why she stayed when she could have run. | `_TSC_Silen__TSC_Cloister_P_00000DC5_1.fuz` |
| `DC5_2` |  | Let me see. These are the signs from her margins. I asked about them in every letter, and she only ever told me to guess. So I did. I can read more of this than she knew. | `_TSC_Silen__TSC_Cloister_P_00000DC5_2.fuz` |
| `DC5_3` |  | But not at a glance. Give me a day. Maren would not forgive me if I did this badly. | `_TSC_Silen__TSC_Cloister_P_00000DC5_3.fuz` |

Direction: `DBD_1` reads the player's face and braces for it.
`DC1_1` is abrupt; `_2` reads the first sentence off the note, then anger that is really grief; `_3` is steady and sincere.
In `DC5`, `_1` is the moment she understands why her sister stayed: quiet, struck. `_2` turns to the
work as something to hold on to, with fondness under it. `_3` is firm, and ends quietly on Maren's name.

## 7. The result

She asks for a day. When the player returns she greets them with `DD8_1` (section 5) and tells them
what the wall says. The cure was no cure: the old people only burned their sick.

| Line ID | Player says | Talia | Voice file |
|---|---|---|---|
| `DDC_1` | *Is it the cure?* | No. Maren took this sign for mending. It means cleansing. They burned the afflicted, and when that was not enough, they burned the houses. | `_TSC_Silen__TSC_Cloister_C_00000DDC_1.fuz` |
| `DDC_2` |  | The Order does as much already. My sister died for something any Keeper could have told her. | `_TSC_Silen__TSC_Cloister_C_00000DDC_2.fuz` |
| `DDE_1` | *I'm sorry. Was it all for nothing?* | No. The rest of the wall is not about the sick. It is how those people made fire, and frost, and lightning. They watched some beast breathe, and wrote down what the air did. | `_TSC_Silen__TSC_Cloister_S_00000DDE_1.fuz` |
| `DDE_2` |  | I wanted a witness before I tried it. Stand back from the table. | `_TSC_Silen__TSC_Cloister_S_00000DDE_2.fuz` |

Direction: `DDC_1` is flat, each sentence set down like a stone. `_2` is the bitterest line she has: no tears, no
raised voice. `DDE_1` lifts in spite of her, the scholar seeing what the wall is really for. `_2` is brisk, a little nervous.

She goes to her table and casts from the copy, then speaks first (`DBA_1`, section 5):

| Line ID | Player says | Talia | Voice file |
|---|---|---|---|
| `DC8_1` | *What will you do with it?* | Write it down, every line of it. She gave that wall everything she had, and I will not let it go back into the dark. | `_TSC_Silen__TSC_Cloister_R_00000DC8_1.fuz` |
| `DC8_2` |  | The first tome is yours. The others go on my shelf. Fire, frost or lightning? | `_TSC_Silen__TSC_Cloister_R_00000DC8_2.fuz` |
| `DCA_1` | *Fire.* | Then take it. And mind where you point it. | `_TSC_Silen__TSC_Cloister_R_00000DCA_1.fuz` |
| `DCC_1` *(reused)* | *Frost.* | Then take it. And mind where you point it. | `_TSC_Silen__TSC_Cloister_R_00000DCC_1.fuz` |
| `DCE_1` *(reused)* | *Lightning.* | Then take it. And mind where you point it. | `_TSC_Silen__TSC_Cloister_R_00000DCE_1.fuz` |

Direction: `DC8_1` is resolve, for Maren. `_2` is tired and generous.
**Record `DCA_1` once**; the same audio is used for the other two choices (`DCC_1`, `DCE_1`),
saved under all three file names.

**57 responses** for Talia in total, **52 recordings**: the 5 rows marked *(reused)* share another row's audio.

<!-- TALIA:END -->
