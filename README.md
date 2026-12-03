# Path Helper for Pixel Lineage

An AutoHotkey v2 helper for the Roblox game **Pixel Lineage**. It plays runs for you: it picks paths, handles event screens, fights with your skills, dodges enemy attacks, opens the boss chest and replays the land. You set everything up in its window, so you don't need to edit any code.

## ⚠️ Disclaimer

- **The ATTACK minigame is only played for you with the SPEAR ("Thrust Combo") and MAGE ("Arcane Sigils") classes for now.** Pick yours next to **"Play the ATTACK minigame for me"** on the Battle tab.
  If you play another class, turn off **"Play the ATTACK minigame for me"** on the Battle tab. Answering *No* to the first-start question does this for you. When a fight reaches the point where only ATTACK is left, the helper then hands that fight to you instead of attacking.
- Skills, dodging, paths, events, chests and replays work for every class.
- **Use it at your own risk.** Automating a game may be against its rules or Roblox's rules.
- It reads the screen by pixel position and color, so a game update can break parts of it.

## What you need

1. Windows
2. [AutoHotkey v2](https://www.autohotkey.com). Get the v2 version, not v1.1.
3. Roblox **fullscreen at 1920×1080**. The screen positions the helper looks at are for that size.

## Getting started

1. Download `PathHelper.ahk` (or use **Code → Download ZIP**) and put it in its own folder. It saves its settings, log and screenshots next to itself.
2. Double-click `PathHelper.ahk`. The Path Helper window opens.
3. On first start it asks whether you play the **Spear** class:
   - **Yes** uses the built-in Spear setup (Dragon Dive / Wyrm Impaler / Dragon Lance / Jump).
   - **No** clears the skills and keeps "Fight for me" off until you set yours up.
4. Open Roblox, go to the CHOOSE YOUR PATH screen or a fight, and press **F7** (or **Start**).

| Key | What it does |
|---|---|
| F7 | Start / stop |
| F6 | Pause / resume |
| F8 | Take the current fight yourself / give it back |
| Ctrl+F6 | Show the window again (or double-click the tray icon) |
| Ctrl+F7 | Show what it sees right now, plus stats |

You can change F6, F7, F8 and Ctrl+F6 on the **Keys** tab. Closing the window only hides it. To quit, right-click the tray icon and choose **Exit**.

## Setting up your class (Battle tab)

Each skill has a name, which only shows up in the log, and the **keys** that use it, separated by commas. You can use:
`Enter`, `Up`, `Down`, `Left`, `Right`, `Space`, `Backspace`, `Tab`, `Esc`, or a letter.

A first `Enter` opens SKILLS from the battle menu; the helper re-sends it until the list is really open. Then move to the skill and use it. For example, for the skill 3 rows up in the list, followed by use and confirm:

```
Enter,Up,Up,Up,Enter,Enter
```

| Slot | When it's used |
|---|---|
| Opener (turn 1) | First turn of every fight |
| Boss opener | Turn 1 against the boss. Empty = the normal opener |
| Main (every turn) | Every turn after that, until the fight ends |
| Backup skill | When the main skill does nothing (not enough energy) |
| Backup from main | Shortcut to the backup while the list is still open on the main skill. Empty = it closes the list and uses the Backup skill keys |
| Close skills list | Keys that close the SKILLS list (default `Left,Backspace`) |
| Move target | Keys that move the red target arrow down, then up |

If a slot's keys are empty, that step is skipped. With no opener, the main skill is used from turn 1. With no main skill, it ATTACKs every turn; that only works for Spear and Mage, so other classes get the fight handed to them.

Use the **Try** button next to a skill during your turn in a fight. It presses those keys straight away, so you can check them before letting the helper run.

When skills run out of energy, it goes main skill → backup skill → ATTACK (if "ATTACK when out of energy" is on).

## HP safety

- **Give me the fight below HP %**: if your HP bar is under this % at the start of your turn, it beeps and leaves the fight to you. The default is 25%.
- **Or below HP (number)**: this needs your max HP, which is the number after the `/` over your character.
- **Max turns per fight**: hands a fight over if it goes on too long.
- **Big hits**: it also hands the fight over when your HP % is no more than the biggest chunk this enemy has taken off you between two turns, because one more hit like that would kill you.

## Other tabs

- **Dodge**: timing for enemy attacks, and for the Spear Thrust Combo. If you're getting LATE or hit, raise *Press early*. If it presses too soon, lower it.
- **Paths**:
  - How paths are picked (*best* = most reward stars, then the least danger)
  - Boss, events, chest, victory skip and replay
  - Go for MINI-BOSS / champion paths: takes an *ELITE BATTLE* path whenever one is offered, otherwise picks as usual
  - Torment farm: start it at the castle. It opens Torment floor 1 (SET OUT → CHOOSE A MODE → CLIMB SOLO → 1 → SET OUT!), takes Scout, then Blood Altar (offers blood), else the path with the fewest danger stars, and goes home right before the boss to start over. With HP at 25% or less on a path screen it goes home too. Each run's valor (the "+N" at the top right) is added up; the Discord stats card is posted after every run with *Valor earned* and *Valor / hour*.
  - Pause when the gear bag is full
- **Alerts**: Windows notifications, screenshots, and Discord (optional).
- **Keys**: hotkeys, the first-start question again, and resetting all settings.
- **Log**: everything it did. If something goes wrong, look here and in the `screenshots` folder.

Every change applies right away and is saved in `PathHelper.ini` next to the script. Copy that file to share your setup with someone who plays the same class.

## Discord (optional)

1. In your Discord server, go to channel settings → Integrations → Webhooks → New Webhook → Copy URL.
2. Make a text file named `discord_webhook.txt` next to `PathHelper.ahk` and paste the URL into it. For an optional second channel with boss loot pictures and stats, also make `discord_loot_webhook.txt`.
3. Restart the helper, tick **Post to Discord** on the Alerts tab, and press **Send test message**.

To get pinged when it needs you, put `<@your Discord user ID>` in **Ping**.
**Keep those `.txt` files private.** Anyone with the link can post in your channel.

## Troubleshooting

- **Nothing happens:** Roblox must be the active window, fullscreen, at 1920×1080.
- **A key gets skipped:** raise *Between keys* on the Battle tab.
- **It keeps saying a skill did nothing:** check that skill's keys with **Try** during your turn.
- **Don't cover the middle of the game with the window** while it runs, because the helper reads the screen. Use **Compact strip** on the Home tab for a small bar in the corner instead.
