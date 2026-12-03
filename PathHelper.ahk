; ============================================================
;  Pixel Lineage Path Helper  (AutoHotkey v2)
;
;  AUTO BATTLE: turn 1 your opener skill (a different one vs bosses), then your main skill every
;  turn (a backup skill / ATTACK if there isn't enough energy) until the fight is over; enemy
;  attacks are dodged. Keyboard only. Skills and keys are set up in the window's Battle tab.
;  If your HP gets low at the start of your turn it beeps and leaves the fight to you.
;
;  !! The ATTACK minigame is only played for you with the SPEAR (Thrust Combo) and MAGE (Arcane
;     Sigils) classes for now: pick yours in the Battle tab.
;     Other classes: turn the ATTACK minigame off (Battle tab) — when only ATTACK is left,
;     the fight is handed to you instead. Skills, dodging and paths work for every class.
;  Whenever the CHOOSE YOUR PATH screen shows up, this picks a path for
;  you, then handles the event screen: clicks the option (TRAIN, WALK AWAY, SHARPEN UP…) and
;  TO BATTLE! / DONE - TO BATTLE!. Then it puts your mouse back where it was.
;  After the boss it also clicks CONTINUE → REPLAY LAND → CONTINUE so the act starts over.
;
;  F6      = pause / resume (keeps the session: stats and running time carry on after resuming)
;  F7      = turn the helper on / off (it beeps: high = on, low = off)
;  Ctrl+F7 = show what screen it currently sees + run stats (wins, clears, per hour)
;  F8      = "I'll fight this one": auto battle leaves the current fight to you (press again to undo)
;  Ctrl+F6 = show the Path Helper window (also: double-click the tray icon)
;  (F6 / F7 / F8 / Ctrl+F6 can be changed in the window's Keys tab)
;
;  THE WINDOW: Home (start / pause / take a fight, what it's doing, stats, recent log), Battle,
;  Dodge, Paths, Alerts (settings, saved to PathHelper.ini) and Log. "Compact strip" swaps it for
;  a small always-on-top bar in the top-left corner. Closing the window only hides it; the helper
;  keeps running (tray icon → Exit to quit).
;  Ctrl+F9 = attack test (on your turn): ATTACK with the Thrust Combo timed for you; saves a timing picture
;  Shift+F9 = record me (on your turn): opens ATTACK, YOU press Space; saves your timing to compare
;
;  Everything it does is written to PathHelper.log next to this script. When it gets stuck or
;  hands a fight to you it also saves a screenshot in the "screenshots" folder and shows a
;  Windows notification — look there first if something goes wrong.
;
;  Needs Roblox fullscreen at 1920x1080 (it reads the screen by pixel position and color).
;  Use at your own risk: automating a game may be against its rules.
; ============================================================
#Requires AutoHotkey v2.0
#SingleInstance Force
Persistent

; ===================== SETTINGS =====================
PATH_PICK    := "best"    ; "best" = most REWARD stars (same reward: fewest DANGER stars),
                          ; "safest" = fewest DANGER stars, "top" = always the first (non-boss) path
PICK_BOSS    := true      ; when the boss is the only path left: true = click it, false = leave it to you
ELITE_FIRST  := false     ; true = take a MINI-BOSS / champion path (an "ELITE BATTLE") whenever one is offered;
                          ; none offered: pick by PATH_PICK as usual
TORMENT_FARM := false     ; true = farm Torment floor 1 for Valor: castle → SET OUT → CHOOSE A MODE → CLIMB SOLO →
                          ; floor 1 → SET OUT!; paths: Scout, then Blood Altar (offer blood), else fewest danger
                          ; stars; at the boss card (or HP 25% or less on a path screen) RETURN HOME and start over
AUTO_EVENTS  := true      ; true = also click the event option + TO BATTLE!; false = only pick the path
EVENT_OPTION := "last"    ; events with options: "last" = bottom one (WALK AWAY on the altar), "first" = top one
OPEN_CHEST   := true      ; boss chest: Space to open it, then Space once all the spoils have been shown
SKIP_VICTORY := true     ; when the VICTORY! banner shows, press Space until the next screen (path / popup) appears
STOP_WHEN_BAG_FULL := true ; "Your gear bag is full!" message: pause until you press F6 (resume)
AUTO_REPLAY  := true     ; after the boss: click REPLAY LAND (popup CONTINUEs, like ELITE DEFEATED, are always clicked)
; --- auto battle (keyboard only). The menu cursor can start on ATTACK (e.g. first fight after joining),
;     so it's moved to SKILLS (checked on screen) before every Enter that should open the skills list ---
AUTO_BATTLE  := true      ; true = fight for you: turn 1 opener, then the main skill (or backup / ATTACK if out of energy) every turn until it's over
SPEAR_COMBO  := true      ; play the ATTACK minigame for you (SPEAR and MAGE only). Other classes: false
                          ; (when only ATTACK is left, the fight is handed to you)
MY_CLASS     := "spear"   ; whose ATTACK minigame: "spear" = Thrust Combo, "mage" = Arcane Sigils
LOW_HP_PCT   := 25        ; your HP bar under this % at the start of your turn = the fight is handed to you (0 = never)
LOW_HP       := 0         ; or: your HP under this number (needs MY_MAX_HP; 0 = don't use)
MY_MAX_HP    := 0         ; your max HP (the number after the "/" over your character). HP is read from how full
                          ; the bar is, so update this when your max HP changes (0 = unknown: only % is used)
; --- skills. Keys are comma-separated: Enter, Up, Down, Left, Right, Space, Backspace, Tab, Esc or a letter.
;     A first "Enter" opens SKILLS (re-sent until the list is open). Empty keys = that step is skipped.
;     The defaults are a SPEAR setup — other classes put their own in the Battle tab. ---
TURN1_NAME   := "DRAGON DIVE"
TURN1_KEYS   := "Enter,Up,Up,Up,Enter,Enter"                  ; Dragon Dive: open SKILLS, wrap up 3 rows, use, confirm
BOSS_NAME    := "WYRM IMPALER"
BOSS_KEYS    := "Enter,Up,Up,Enter,Enter"                     ; boss fights, turn 1: Wyrm Impaler (2 up)
TURN2_NAME   := "DRAGON LANCE"
TURN2_KEYS   := "Enter,Up,Up,Up,Up,Up,Up,Up,Enter,Enter"     ; Dragon Lance: 4 rows above Dragon Dive (7 up)
TURN3_NAME   := "JUMP"    ; fallback on turn 2 when Dragon Lance does nothing (not enough energy)
FALLBACK_KEYS := "Up,Enter,Enter"                             ; still in the list on Dragon Lance: 1 up to Jump
TURN3_KEYS   := "Enter,Up,Up,Up,Up,Up,Up,Up,Up,Enter,Enter"  ; same Jump from the main menu (8 up), if the list closed
ATTACK_FALLBACK := true   ; main AND backup skill did nothing (no energy): plain ATTACK (minigame played only if SPEAR_COMBO)
MENU_BACK_KEYS := "Left,Backspace"   ; keys tried (in order) to close the SKILLS list before ATTACK
ATTACK_TARGET_X := 0      ; THRUST COMBO: x the mark should be at when Space lands (0 = center of the light part of the bar)
ATTACK_LEAD_MS := 35      ; press Space this many ms early (input lag). Late hits: raise it. Early hits: lower it.
ATTACK_HITS    := 12      ; Space presses per Thrust Combo if the squares under the track can't be counted
                          ; (normally it counts them: one press per square)
AUTO_DODGE     := true    ; enemy attacks: INCOMING! / HEAVY ATTACK! (ball, wave, walls, frame → white DODGE
                          ; zone) and BARRAGE! (cursor over several zones, one press each). Speeds are measured.
DODGE_LEAD_MS  := 35      ; press this many ms early (input lag). Late (BLOCK / LATE / hit): raise it. Early: lower it.
DODGE_OFFSET   := 0       ; aim this many px further (+) / shorter (-) than the white zone's center
DODGE_BOTH_SIDES_MS := 35 ; attacks closing in from both sides at once (shrinking frames like Blight
                          ; Tendrils, spiked walls): press this much earlier still
PARK_MOUSE     := true    ; keep the mouse off the enemy attack panel during fights (the cursor can hide the dodge zone)
TARGET_MOST_HP := true   ; when a target has to be chosen (ATTACK / skills), pick the foe with the most HP
TARGET_KEYS    := "Down,Up"  ; keys that move the red target arrow down / up the FOES list
MAX_AUTO_TURNS := 40    ; safety limit: a fight still going after this many turns is handed to you
FALLBACK_WAIT_MS := 1200  ; Dragon Lance counts as "nothing happened" if the menu is still up after this long
KEY_DELAY    := 120       ; ms between keys (raise if a key gets skipped)
BATTLE_START_DELAY := 350  ; first turn: the menu must stay up this long before pressing keys
NEXT_TURN_DELAY    := 200  ; later turns: same, shorter
; (the first Enter is re-sent until the SKILLS list is seen open, so short delays are safe)
STALL_SECONDS := 8        ; nothing recognized for this long (outside battle) = rescan the screen and recover
SCREENSHOTS  := true      ; save a screenshot when stuck / handing a fight over (keeps the newest 30)
NOTIFICATIONS := true     ; Windows notification when it needs you
; --- Discord (webhook URL goes in discord_webhook.txt next to this script; keep that file private) ---
DISCORD          := false ; post to Discord
DISCORD_ACTIONS  := true  ; post every action (batched into one message every DISCORD_BATCH_SEC)
DISCORD_BATCH_SEC := 5    ; Discord allows ~30 posts/minute per webhook, so actions are grouped
DISCORD_STATS_MIN := 15   ; stats card every N minutes while on (also on start, stop and every land clear); 0 = off
DISCORD_PING     := ""    ; e.g. "<@123456789012345678>" (your Discord user ID) to get pinged when it needs you
CHECK_MS     := 120       ; how often to look at the screen
WINDOW       := "Roblox"  ; window title of the game
TOL          := 12        ; color tolerance
GUI_ONTOP    := false     ; keep the Path Helper window above other windows
HK_PAUSE     := "F6"      ; hotkeys (AutoHotkey style: ^ = Ctrl, + = Shift, ! = Alt; "" = none)
HK_TOGGLE    := "F7"
HK_TAKE      := "F8"
HK_SHOW      := "^F6"
SETUP_DONE   := false     ; the first-start welcome (class choice) has been answered
; ====================================================
; The values above are the defaults. Anything you change in the Path Helper window is saved in
; PathHelper.ini next to this script and loaded over them at start.
INI_FILE := A_ScriptDir "\PathHelper.ini"
LoadSettings()

SetTitleMatchMode 3
CoordMode "Mouse", "Client"
CoordMode "Pixel", "Client"
SendMode "Input"

C_GOLD   := 0xE7C478   ; TO BATTLE! / CONTINUE buttons
C_GOLDHV := 0xEBCD8C   ; CONTINUE while the mouse is over it
C_DIMBTN := 0x7F6C42   ; TO BATTLE! dimmed until you pick an option
C_BANNER := 0x7A5432   ; CHOOSE YOUR PATH banner
C_STAR   := 0xF05046   ; filled red DANGER star
C_RSTAR  := 0xFFD25A   ; filled gold REWARD star (22 px under the DANGER stars)
C_BOSS   := 0xFF505A   ; red border of the boss path card
C_REPLAY := 0x8CDC82   ; green bar on the REPLAY LAND card (same banner, so it's excluded)
C_FRAME  := 0x547094   ; battle menu frame
C_VICBG  := 0x130F1C   ; dark VICTORY! banner
C_CHESTL := 0x0C121D   ; dark "CLICK TO OPEN!" label above the boss chest
C_BOSSBAR := 0x1A1222  ; boss name bar at the top of the screen (dark — not used for detection)
C_SKULL   := 0xF0E8D6  ; skull icons beside the boss name
C_BOSSGOLD := 0xFFE896 ; bright gold top line of the boss HP bar frame
C_WHITE  := 0xF5F6F9   ; ATTACK text in the battle menu
C_MENUSEL := 0x1E2D41  ; highlighted row in the battle menu (ATTACK / SKILLS / SCROLL / GUARD)
C_COMBO  := 0x6ED6DE   ; cyan top border of the THRUST COMBO (attack timing) panel
C_RED    := 0xD63C38   ; FOES tab (active), red target arrow, foe HP bars

On := false
Busy := false
Turns := 0             ; my turns taken by the auto battle in the current fight
HumanTurn := false     ; true once the auto battle has handed this fight over to you
HpBar := 0             ; where your HP bar was last seen this fight (capture coordinates)
LastPct := -1, BigHit := 0   ; this fight: your HP % last turn, and the most HP % lost between two turns
LastWasJump := false   ; last turn fell back to Jump (not enough energy for Dragon Lance)
BossFight := false     ; the boss path was picked: turn 1 uses Wyrm Impaler
PickedAt := 0          ; when we last picked a path; event screens are only handled shortly after
Paths := 0
LastProgress := 0      ; last time a known screen was handled (or a battle was going on)
Recoveries := 0        ; stall recoveries in a row without progress
Stats := Map("Wins", 0, "Clears", 0, "Bosses", 0, "Handovers", 0, "Recoveries", 0, "Jumps", 0, "Attacks", 0, "Dodges", 0, "Runs", 0, "Valor", 0)
FarmAltar := false     ; torment farm picked a Blood Altar path: its event gets OFFER BLOOD (the first option)
OnTime := 0            ; ms the helper has been switched on (for per-hour rates)
OnSince := 0
Paused := false        ; F6: on, but not doing anything (session kept)
PauseWhy := ""         ; why it's paused / why the fight was handed over (shown in the window)
HandWhy := ""
MainGui := 0, StripGui := 0, GC := 0   ; the window, the compact strip, and their controls
LastAttack := 0        ; the last enemy attack seen: {sig (title shape), name, ms (its timing nudge)}
LastCount := Map()     ; de-duplicates counts when the same screen is seen twice

DiscordQueue := []     ; action lines waiting for the next batch
DiscordReqs := []      ; in-flight web requests (kept alive until they finish)
LastStatsPost := 0
WEBHOOK := ""
try WEBHOOK := Trim(FileRead(A_ScriptDir "\discord_webhook.txt"), " `t`r`n")
LOOT_WEBHOOK := ""     ; second channel: boss loot pictures (+ mythic ping) and stats cards
try LOOT_WEBHOOK := Trim(FileRead(A_ScriptDir "\discord_loot_webhook.txt"), " `t`r`n")
if DISCORD && (WEBHOOK != "" || LOOT_WEBHOOK != "")
    SetTimer(DiscordFlush, DISCORD_BATCH_SEC * 1000)

LOG_FILE := A_ScriptDir "\PathHelper.log"
try if FileGetSize(LOG_FILE) > 2000000                  ; start a fresh log once it passes ~2 MB
    FileMove(LOG_FILE, LOG_FILE ".old", 1)

Status("Path Helper ready — " HkText("HK_TOGGLE") " on/off, " HkText("HK_PAUSE") " pause, Ctrl+F7 test + stats, " HkText("HK_TAKE") " take over a fight"
    . "`nDiscord: " (!DISCORD ? "off (DISCORD := false)" : WEBHOOK = "" ? "NO WEBHOOK — put the URL in discord_webhook.txt next to this script"
    : "connected — Ctrl+F8 sends a test message")
    . "`nLoot + stats channel: " (LOOT_WEBHOOK = "" ? "none (put a URL in discord_loot_webhook.txt)" : "connected"), 6000)

for hk in ["HK_PAUSE", "HK_TOGGLE", "HK_TAKE", "HK_SHOW"]
    SetHotkey(hk, "")
BuildGui()
if !SETUP_DONE
    SetTimer(Welcome, -300)

^F7::ShowState()
^F8::DiscordTest()
^F9::AttackTest(true)      ; attack test: on your turn, ATTACK + auto-timed Thrust Combo, saves a timing picture
+F9::AttackTest(false)     ; record me: on your turn, opens ATTACK and records YOUR Space timing (to calibrate)

; Ctrl+F8: send a test message right now and show Discord's answer
DiscordTest() {
    out := ""
    for pair in [["Log channel", WEBHOOK, "discord_webhook.txt"], ["Loot + stats channel", LOOT_WEBHOOK, "discord_loot_webhook.txt"]] {
        if pair[2] = "" {
            out .= pair[1] ": no webhook (put the URL in " pair[3] ")`n"
            continue
        }
        try {
            req := ComObject("WinHttp.WinHttpRequest.5.1")
            req.Open("POST", pair[2], false)
            req.SetTimeouts(3000, 3000, 5000, 5000)
            req.SetRequestHeader("Content-Type", "application/json")
            req.Send('{"content":' Json("Path Helper test message (Ctrl+F8) — " pair[1]) '}')
            ok := req.Status >= 200 && req.Status < 300
            out .= pair[1] ": " (ok ? "sent OK (" req.Status ")" : "REFUSED " req.Status " " req.StatusText " " SubStr(req.ResponseText, 1, 120)) "`n"
        } catch as e
            out .= pair[1] ": failed — " e.Message "`n"
    }
    Status(RTrim(out, "`n"), 6000)
}

; F6: pause / resume without ending the session (stats, running time and Discord keep going
; from where they were; the clock doesn't count paused time)
PauseHelper(why := "") {
    global Paused, OnTime, OnSince, LastProgress, Recoveries, PauseWhy
    if !On
        return Status("The helper is off — " HkText("HK_TOGGLE") " starts it", 2500)
    Paused := !Paused
    PauseWhy := why = "" ? "paused with " HkText("HK_PAUSE") : why
    if Paused {
        OnTime += A_TickCount - OnSince
        SetTimer(Check, 0)
        SoundBeep(900, 60), SoundBeep(700, 60)
        Log("=== PAUSED (" (why = "" ? HkText("HK_PAUSE") : why) ")")
        Status((why = "" ? "Path Helper PAUSED" : why " — PAUSED") " — " HkText("HK_PAUSE") " to resume, " HkText("HK_TOGGLE") " to stop`n" StatsLine(), 0)
    } else {
        OnSince := A_TickCount
        LastProgress := A_TickCount
        Recoveries := 0
        NewFight()                                      ; you may have played meanwhile
        SetTimer(Check, CHECK_MS)
        SoundBeep(700, 60), SoundBeep(900, 60)
        Log("=== resumed")
        Status("Path Helper resumed", 2000)
    }
}

Toggle() {
    global On, LastProgress, Recoveries, OnTime, OnSince, Paused
    wasPaused := Paused
    Paused := false
    On := !On
    LastProgress := A_TickCount
    Recoveries := 0
    if On
        OnSince := A_TickCount
    else if !wasPaused                                  ; paused time was already counted
        OnTime += A_TickCount - OnSince
    SetTimer(Check, On ? CHECK_MS : 0)
    SoundBeep(On ? 1200 : 700, 80)
    NewFight()
    Log(On ? "=== helper ON" : "=== helper OFF — " StatsLine())
    if On
        DiscordStats("Helper started", 0x57F287)
    else {
        DiscordFlush()
        DiscordStats("Helper stopped", 0x99AAB5)
    }
    Status(On ? "Path Helper ON" (AUTO_BATTLE ? " — auto battle on" : " — play your fights, I'll pick paths")
              : "Path Helper OFF`n" StatsLine(), On ? 2500 : 6000)
}

; F8: leave the current fight to you (or give it back to the auto battle)
TakeOver() {
    global HumanTurn, HandWhy
    HumanTurn := !HumanTurn
    HandWhy := "you took it (" HkText("HK_TAKE") ")"
    Log(HumanTurn ? "you took over this fight" : "auto battle back on for this fight")
    Status(HumanTurn ? "OK — this fight is yours (I'll take over again next fight). " HkText("HK_TAKE") " to undo."
                     : "Auto battle back on for this fight", 3000)
}

Check() {
    global Busy, PickedAt, LastProgress, Recoveries
    static popStuck := 0, popSkipUntil := 0            ; a CONTINUE popup that clicking doesn't close
    if Busy
        return
    if !WinActive(WINDOW) {
        LastProgress := A_TickCount                     ; you're in another window: not a stall
        return
    }
    Busy := true
    acted := true                                       ; set to false by the final "nothing to do" branch
    try {
        if STOP_WHEN_BAG_FULL && BagFullCheck() {
            ; paused: nothing more until you press F6
        } else if AUTO_BATTLE && IsMyTurn() {
            DoTurn()
        } else if AUTO_BATTLE && SPEAR_COMBO && !HumanTurn && IsComboOpen() {   ; ATTACK got used somehow: time it anyway
            Log("Thrust Combo on screen — timing it")
            RunCombo(true)
        } else if AUTO_DODGE && !HumanTurn && (dty := DodgePanel(&dkind)) {   ; enemy attack: dodge it
            Log("enemy attack (" (dkind = "barrage" ? "BARRAGE" : "INCOMING") ") — dodging")
            Stats["Dodges"] += DodgeRun(dty, dkind)
        } else if A_TickCount > popSkipUntil && FindPopupContinue(&cy) {   ; ELITE DEFEATED / "…CLEARED!" / BACK INTO THE FRAY!
            NewFight()
            Log("popup: CONTINUE")
            MouseGetPos(&mx, &my)
            Status("CONTINUE", 1500)
            ClickAt(960, cy + 20)
            Park()
            gone := WaitGone(() => FindPopupContinue(&y2), 2000) ; don't click twice (2nd click would hit a path card)
            MouseBack(mx, my)
            if gone
                popStuck := 0
            else if ++popStuck >= 3 {                    ; (it once clicked one for 7 minutes)
                Log("  CONTINUE doesn't close this popup — leaving it alone for 20 s")
                Screenshot("continue-stuck")
                popStuck := 0, popSkipUntil := A_TickCount + 20000
            }
        } else if OPEN_CHEST && IsChest() {
            NewFight()
            if Count("Bosses")
                Log("boss chest — opening")
            OpenChest()
        } else if SKIP_VICTORY && IsVictoryBanner() {
            NewFight()
            if Count("Wins")
                Log("VICTORY")
            Status("VICTORY!   " StatsLine(), 2500)
            SkipVictory()
        } else if AUTO_REPLAY && IsLandCleared() {
            NewFight()
            if Count("Clears") {
                Log("land cleared — REPLAY LAND")
                DiscordFlush()
                DiscordStats("Land cleared! (#" Stats["Clears"] ")", 0xFEE75C)
            }
            MouseGetPos(&mx, &my)
            Status("REPLAY LAND", 1500)
            ClickAt(1100, 550)
            Park()
            WaitGone(IsLandCleared, 2000)
            MouseBack(mx, my)
        } else if TORMENT_FARM && TormentNav() {         ; castle / SET OUT menus / RETURNED HOME
        } else if IsPathChoice() && !IsLandCleared() {
            NewFight()
            MouseGetPos(&mx, &my)
            if PickPath() = 1 {
                PickedAt := A_TickCount
                if AUTO_EVENTS && WaitForEvent(3000)    ; jump straight on the event screen once it settles
                    HandleEvent()
            }
            MouseBack(mx, my)                           ; give you your mouse back
        } else if AUTO_EVENTS && (A_TickCount - PickedAt) < 15000 && !InBattle() && FindEventButton(&bx, &by) {
            MouseGetPos(&mx, &my)
            HandleEvent()
            MouseBack(mx, my)
        } else
            acted := InBattle() || HumanTurn            ; fights / animations / your turn aren't stalls
    }
    if acted {
        LastProgress := A_TickCount
        Recoveries := 0
    } else if (A_TickCount - LastProgress) > STALL_SECONDS * 1000 {
        try Recover()
        LastProgress := A_TickCount                     ; give the recovery time before trying again
    }
    Busy := false
}

; ===================== STALL RECOVERY =====================
; Nothing recognized for STALL_SECONDS: look at the whole screen again and do the most likely
; thing to get moving (a reward panel's CONTINUE, an event screen, or Space to skip an animation).
Recover() {
    global Recoveries
    Recoveries++
    Stats["Recoveries"]++
    MouseGetPos(&mx, &my)
    if FindSpoilsContinue(&cy) {                        ; VICTORY rewards / spoils panel left open
        Log("stalled — CONTINUE on a rewards panel")
        Status("Stalled — clicking CONTINUE on the rewards panel", 2000)
        ClickAt(960, cy + 20)
        Park()
        WaitGone(() => FindSpoilsContinue(&y2), 2000)
    } else if AUTO_EVENTS && !InBattle() && FindEventButton(&bx, &by) {
        Log("stalled — finishing an event screen")
        Status("Stalled — finishing the event screen", 2000)
        HandleEvent()
    } else {
        Log("stalled — unknown screen, pressing Space (try " Recoveries ")")
        if Recoveries = 1
            Screenshot("stalled")
        Status("Stalled — rescanning (Space)… try " Recoveries, 2000)
        Tap("Space")                                    ; skips most animations and reward screens
    }
    MouseBack(mx, my)
    if Recoveries = 5 {                                 ; still lost: ask for help once, keep trying
        Log("STUCK — 5 recoveries without progress")
        Screenshot("stuck")
        Notify("Stuck on an unknown screen — check the game (screenshot saved).")
        DiscordAlert("STUCK on an unknown screen — needs you (screenshot saved on the PC)")
        Status("STUCK on an unknown screen — press Ctrl+F7; a screenshot is in the screenshots folder", 0)
        loop 3
            SoundBeep(500, 300)
    }
}

; ===================== AUTO BATTLE =====================
; Turn 1: Dragon Dive (Wyrm Impaler in boss fights). Every turn after that: Dragon Lance — if
; nothing happens (not enough energy), Jump instead in the same turn, and ATTACK if that does
; nothing too. Keeps going until the fight is over (enemy attacks are dodged in between). The fight
; is handed to you when your HP is under LOW_HP at the start of a turn, or after MAX_AUTO_TURNS.
DoTurn() {
    global Turns, HumanTurn, LastWasJump, LastPct, BigHit
    if HumanTurn
        return                                          ; your fight now; wait for it to end
    if !MenuSteady(Turns = 0 ? BATTLE_START_DELAY : NEXT_TURN_DELAY) || !On || !WinActive(WINDOW)
        return                                          ; menu went away (still animating): check again later
    if PARK_MOUSE {                                     ; cursor over where the enemy's attack panel shows: move it
        MouseGetPos(&pmx, &pmy)
        if OverPanel(pmx, pmy)
            Park()
    }
    useNum :=LOW_HP > 0 && MY_MAX_HP > 0
    lowPct := TORMENT_FARM ? Max(LOW_HP_PCT, 26) : LOW_HP_PCT    ; torment farm: never fight on at 25% or less
    if useNum || lowPct > 0 {
        hp := MyHp(&how, &pct)
        if hp >= 0
            Log("turn " (Turns + 1) ": your HP ≈ " (MY_MAX_HP > 0 ? hp " / " MY_MAX_HP : pct "%") how)
        if hp >= 0 && (useNum && hp < LOW_HP || lowPct > 0 && pct < lowPct)
            return HandOver("Your HP is low (≈ " (MY_MAX_HP > 0 ? hp : pct "%") ")", "low-hp")
        if hp >= 0 {                                    ; one more hit like this fight's biggest would kill you
            BigHit := LastPct > pct ? Max(BigHit, LastPct - pct) : BigHit, LastPct := pct
            if BigHit > 0 && pct <= BigHit
                return HandOver("One more hit like this enemy's biggest (-" BigHit "%) would kill you (HP " pct "%)", "low-hp")
        }
    }
    Turns++
    if Turns = 1 {
        boss := BossFight || IsBossBar()
        keys := boss && Trim(BOSS_KEYS) != "" ? BOSS_KEYS : TURN1_KEYS
        name := boss && Trim(BOSS_KEYS) != "" ? BOSS_NAME : TURN1_NAME
        if Trim(keys) = "" {                            ; no opener set up: straight to the main skill
            LanceOrJump()
            return
        }
        Log("turn 1: " name (boss ? " (boss fight)" : ""))
        Status("Turn 1 — " name, 2000)
        if !PressTurnKeys(keys)
            return GiveUp("Couldn't open SKILLS with Enter")
        if !WaitGone(IsMyTurn, 4000) {                  ; attack animation started = turn done
            ; skill locked (not enough energy): fall back to main skill → backup → ATTACK
            Log("  " name " didn't go off (energy?) — " SkillName(TURN2_NAME, TURN2_KEYS) " instead")
            if !CloseSkills()
                return GiveUp("Couldn't close the skills list")
            LanceOrJump()
        }
    } else if Turns <= MAX_AUTO_TURNS {
        LanceOrJump()
    } else {
        HandOver("The enemy is still alive after " (Turns - 1) " turns", "your-turn")
    }
}

; Hands the current fight over to you (HP low / too many turns) with a beep
HandOver(why, shot) {
    global HumanTurn, HandWhy
    HumanTurn := true
    HandWhy := why
    Stats["Handovers"]++
    Log("turn " (Turns + 1) ": " why " — handed to you")
    Screenshot(shot)
    Notify(why " — it's your turn.")
    DiscordAlert(why " — fight handed to you")
    Status(why " — YOUR TURN (I'll take over again next fight)", 0)
    loop 3
        SoundBeep(1100, 150)
}

SkillName(name, keys) => Trim(keys) = "" ? "ATTACK" : Trim(name) = "" ? "the skill" : name

; Main skill; if it does nothing (not enough energy), the backup skill in the same turn, then ATTACK
LanceOrJump() {
    global LastWasJump
    main := SkillName(TURN2_NAME, TURN2_KEYS), backup := SkillName(TURN3_NAME, TURN3_KEYS)
    if Trim(TURN2_KEYS) = "" {                          ; no main skill set up: ATTACK every turn
        Log("turn " Turns ": ATTACK (no main skill set up)")
        DoAttack(false)
        return
    }
    Log("turn " Turns ": " main (LastWasJump ? " (retry after " backup ")" : ""))
    Status("Turn " Turns " — " main, 2000)
    if !PressTurnKeys(TURN2_KEYS)
        return GiveUp("Couldn't open SKILLS with Enter")
    if WaitGone(IsMyTurn, FALLBACK_WAIT_MS) {           ; main skill went off
        LastWasJump := false
        return
    }
    ; still on the menu = not enough energy for the main skill: backup skill
    if Trim(TURN3_KEYS) = "" && Trim(FALLBACK_KEYS) = "" {
        Log("  " main " did nothing (energy?) — no backup skill set up")
        if !ATTACK_FALLBACK
            return GiveUp(main " didn't go off (out of energy?)")
        DoAttack()
        return
    }
    Stats["Jumps"]++
    Log("  " main " did nothing (energy?) — " backup " instead")
    Status("Not enough energy for " main " — trying " backup, 2000)
    if SkillsOpen() && Trim(FALLBACK_KEYS) != "" {      ; still in the list, on the main skill
        for k in StrSplit(FALLBACK_KEYS, ",", " ") {
            Tap(k)
            Sleep(KEY_DELAY)
        }
    } else {                                            ; open the list again and go to the backup
        if SkillsOpen() && !CloseSkills()
            return GiveUp("Couldn't close the skills list")
        if !PressTurnKeys(TURN3_KEYS)
            return GiveUp("Couldn't open SKILLS with Enter")
    }
    if !WaitGone(IsMyTurn, FALLBACK_WAIT_MS) {          ; backup did nothing either
        if !ATTACK_FALLBACK
            return GiveUp(backup " didn't go off either (out of energy?)")
        if !DoAttack()
            return
    }
    LastWasJump := true                                 ; next turn: try the main skill again
}

; Last resort when there's no energy: close the skills list, ATTACK, and time the Thrust Combo.
; The minigame is only played for the Spear class (SPEAR_COMBO); otherwise the fight is handed over.
DoAttack(noEnergy := true) {
    if !SPEAR_COMBO {
        if SkillsOpen()
            CloseSkills()
        return GiveUp("Only ATTACK is left, and the ATTACK minigame is only automated for Spear and Mage")
    }
    Stats["Attacks"]++
    Log("  " (noEnergy ? "skills did nothing — " : "") "ATTACK (Thrust Combo)")
    Status(noEnergy ? "No energy — ATTACK" : "ATTACK", 2000)
    if !CloseSkills()
        return GiveUp("Couldn't close the SKILLS list to ATTACK (set MENU_BACK_KEYS)")
    if !SelectMenuRow(1)
        return GiveUp("Couldn't move the menu cursor to ATTACK")
    if !StartAttack() {
        if !IsMyTurn() {                                ; attack went off, but no combo panel seen
            if WaitFor(IsComboOpen, 1500)               ; (it may just be slow to show up)
                return (RunCombo(true), true)
            Log("    ATTACK went off but the Thrust Combo panel wasn't found — screenshot saved")
            Screenshot("combo-missed")
            return true
        }
        return GiveUp("ATTACK didn't start")
    }
    RunCombo(true)
    if IsMyTurn() && !WaitGone(IsMyTurn, 4000)
        return GiveUp("ATTACK didn't finish the turn")
    return true
}

; Back from the skills list to the main battle menu
CloseSkills() {
    for k in StrSplit(MENU_BACK_KEYS, ",", " ") {
        if !SkillsOpen()
            break
        Tap(k)
        WaitGone(SkillsOpen, 600)
    }
    return !SkillsOpen() && IsMyTurn()
}

; Which battle menu row is highlighted: 1 ATTACK, 2 SKILLS, 3 SCROLL, 4 GUARD (0 = can't tell)
MenuRow() {
    for i, y in [848, 885, 921, 957]
        if Near(290, y, C_MENUSEL, 1)
            return i
    return 0
}

; Moves the battle menu cursor with Up/Down until row `want` is highlighted
SelectMenuRow(want) {
    loop 6 {
        r := MenuRow()
        if r = want
            return true
        if !r || !IsMyTurn()
            return false
        Tap(r < want ? "Down" : "Up")
        Sleep(KEY_DELAY + 30)
    }
    return MenuRow() = want
}

; Hands the current fight over to you with a warning beep
GiveUp(why) {
    global HumanTurn, HandWhy
    HumanTurn := true
    HandWhy := why
    Stats["Handovers"]++
    Log("GAVE UP: " why " — handed to you")
    Screenshot("gave-up")
    Notify(why " — it's your turn.")
    DiscordAlert(why " — fight handed to you")
    Status(why " — YOUR TURN (I'll take over again next fight)", 0)
    loop 3
        SoundBeep(500, 200)
}

; Called whenever a screen outside battle shows up: the next battle starts fresh
NewFight() {
    global Turns, HumanTurn, LastWasJump, BossFight, HpBar, LastPct, BigHit
    if HumanTurn
        ClearTip()
    HpBar := 0, LastPct := -1, BigHit := 0
    Turns := 0
    HumanTurn := false
    LastWasJump := false
    BossFight := false
}

; True once the battle menu has stayed up for ms in a row (intro / YOUR TURN banner done).
; Gives up after ms + 3s if it keeps flickering.
MenuSteady(ms) {
    start := A_TickCount
    since := A_TickCount
    while (A_TickCount - start) < ms + 3000 {
        if !IsMyTurn()
            since := A_TickCount + 60
        else if (A_TickCount - since) >= ms
            return true
        Sleep(60)
    }
    return false
}

; Presses a turn's keys. The first Enter (open SKILLS) is the one the game drops when it comes
; too early, so it's repeated until the SKILLS list is actually open; the rest follow at KEY_DELAY.
PressTurnKeys(list) {
    if Trim(list, " ,") = ""                            ; nothing set up for this step
        return false
    keys := StrSplit(Trim(list, " ,"), ",", " ")
    first := 1
    if keys.Length && keys[1] = "Enter" {
        first := 2
        opened := SkillsOpen()                          ; already open (e.g. you opened it): don't re-press
        loop 6 {
            if opened
                break
            if !SelectMenuRow(2) && MenuRow() {         ; cursor seen on another row and won't move
                Log("  couldn't move the menu cursor to SKILLS")
                return false
            }
            Tap("Enter")
            t := A_TickCount
            while (A_TickCount - t) < 300 {
                Sleep(40)
                if SkillsOpen() {
                    opened := true
                    break
                }
            }
            if !IsMyTurn() {
                if SPEAR_COMBO && WaitFor(IsComboOpen, 500) {   ; Enter hit ATTACK after all: time the combo
                    Log("  Enter landed on ATTACK — timing the Thrust Combo")
                    RunCombo(true)
                    return -1                           ; turn used (counts as done)
                }
                return false
            }
        }
        if !opened
            return false
        Sleep(KEY_DELAY)
    }
    i := first
    while i <= keys.Length {
        if i = keys.Length && i > 2 && keys[i] = "Enter"  ; last Enter = confirm target: aim at the most HP first
            PickTarget()
        Tap(keys[i])
        Sleep(KEY_DELAY)
        i++
    }
    return true
}

; After picking a path: wait for the event panel to finish sliding in (button found at the same
; spot twice in a row). Returns false if no event screen shows up in time.
WaitForEvent(ms) {
    start := A_TickCount
    lastY := -1
    while (A_TickCount - start) < ms {
        if !InBattle() && FindEventButton(&bx, &by) {
            if by = lastY
                return true
            lastY := by
        } else
            lastY := -1
        Sleep(60)
    }
    return false
}

; Pick the option if the event needs one, then click TO BATTLE!
HandleEvent() {
    global PickedAt
    loop 12 {
        if !FindEventButton(&bx, &by, &enabled)
            return
        if enabled {
            Log("event: TO BATTLE")
            Status("TO BATTLE!", 1500)
            ClickAt(bx + 105, by + 20)
            PickedAt := 0                               ; done until the next path screen
            Sleep(400)
            return
        }
        if FindEventChoice(by, &cy) {
            Log("event: picking option at y=" cy)
            Status("Picking event option…", 1500)
            ClickAt(1000, cy)
            Park()                                      ; hover would change the button's color
        }
        Sleep(200)                                      ; TO BATTLE! lights up; check again quickly
    }
}

; After a won fight: tap Space (skips the rewards) until CHOOSE YOUR PATH, a popup, the
; LAND CLEARED screen or another battle shows up. Gives up after 15 seconds.
SkipVictory() {
    start := A_TickCount
    while (A_TickCount - start) < 15000 && On && !Paused && WinActive(WINDOW) {
        if STOP_WHEN_BAG_FULL && BagFullCheck()         ; the bag-full message shows up right here
            return
        if IsPathChoice() || FindPopupContinue(&cy) || IsLandCleared() || InBattle() || IsChest()
            return                                      ; (boss chest has its own, slower handling)
        Tap("Space")
        Sleep(100)
        if STOP_WHEN_BAG_FULL && BagFullCheck()         ; (it's only up for about half a second)
            return
        Sleep(100)
    }
}

; "Your gear bag is full! Sell an unequipped piece between battles." — a red-bordered message at
; the bottom of the screen for about half a second. If it's up: pause (F6 resumes) and tell you.
BagFullCheck() {
    if !IsBagFullMsg()
        return false
    Log("gear bag is FULL — stopping until you resume (" HkText("HK_PAUSE") ")")
    Screenshot("bag-full")
    Notify("Your gear bag is full — sell gear, then press " HkText("HK_PAUSE") " to resume.")
    DiscordAlert("Gear bag is full — farming paused until you resume (" HkText("HK_PAUSE") ")")
    loop 3
        SoundBeep(1000, 150)
    PauseHelper("Gear bag is FULL — sell gear")
    return true
}

IsBagFullMsg() {
    ; red frame: top line at y≈944, bottom line at y≈988, dark inside. Matched by "strong red", not
    ; an exact shade (the exact red can differ a little between screen and recording)
    for bx in [700, 960, 1220] {
        col := ReadPixels(bx, 934, 1, 64)                   ; y 934 … 997
        top := 0, bot := 0
        for i, c in col {
            y := 933 + i
            if IsRedish(c) {
                if y >= 938 && y <= 950
                    top := y
                else if y >= 980 && y <= 995
                    bot := y
            }
        }
        if !top || !bot || Lum(col[955 - 933]) > 120     ; (955 = inside, dark)
            return false
    }
    ; the red text: this message runs from about x=740 to x=1175 (other messages are longer / shorter)
    static X0 := 645, W := 630, H := 12
    px := ReadPixels(X0, 962, W, H)
    n := 0, lo := 9999, hi := 0
    for i, c in px
        if IsRedish(c) {
            x := X0 + Mod(i - 1, W)
            n++, lo := Min(lo, x), hi := Max(hi, x)
        }
    return n >= 100 && lo >= 715 && lo <= 770 && hi >= 1150 && hi <= 1200
}
IsRedish(c) => (r := c >> 16 & 255) > 130 && r > (c >> 8 & 255) + 45 && r > (c & 255) + 35

; Boss chest: Space until it opens, then wait for the BOSS DEFEATED! spoils to finish appearing
; one by one, and only then press Space once to continue.
OpenChest() {
    start := A_TickCount
    Status("Boss chest — Space to open", 2000)
    while IsChest() && (A_TickCount - start) < 10000 && On && WinActive(WINDOW) {
        Tap("Space")
        Sleep(400)
    }

    ; wait for the spoils panel's CONTINUE > button
    start := A_TickCount
    while !FindSpoilsContinue(&y) {
        if (A_TickCount - start) > 6000 || !On || !WinActive(WINDOW)
            return                                      ; never showed up; normal checks take over
        Sleep(100)
    }

    ; wait until the item grid stops changing (all items revealed), max 12s
    Status("Spoils — waiting for all items…", 3000)
    shown := A_TickCount
    prev := SpoilsSnapshot()
    stableFor := 0
    while (A_TickCount - shown) < 12000 && On && WinActive(WINDOW) {
        Sleep(250)
        cur := SpoilsSnapshot()
        stableFor := SameEnough(prev, cur) ? stableFor + 250 : 0
        prev := cur
        if stableFor >= 1000                            ; nothing new for 1 second
            break
    }
    if !On || !WinActive(WINDOW)
        return
    PostLoot()
    Status("Spoils done — Space", 1500)
    Tap("Space")
    WaitGone(() => FindSpoilsContinue(&y2), 3000)
}

; CONTINUE > at the bottom of the BOSS DEFEATED! spoils panel (normal or hovered)
FindSpoilsContinue(&cy) {
    for c in [C_GOLD, C_GOLDHV] {
        if FindSolidIn(c, 830, 700, 1090, 1000, &x, &cy)
            return true
    }
    return false
}

; A few vertical strips through the item grid, read in one grab each
SpoilsSnapshot() {
    s := []
    for x in [688, 824, 960, 1096, 1232]
        for c in ReadColumn(x, 250, 820)
            s.Push(c)
    return s
}

; true when at most 1% of the pixels differ (ignores small sparkles)
SameEnough(a, b) {
    if a.Length != b.Length
        return false
    diff := 0
    for i, c in a
        if c != b[i]
            diff++
    return diff <= a.Length // 100
}

; Polls until test() is false (screen moved on), up to ms
WaitGone(test, ms) {
    start := A_TickCount
    while (A_TickCount - start) < ms {
        Sleep(60)
        if !test()
            return true
    }
    return false
}

; Polls until test() is true, up to ms
WaitFor(test, ms) {
    start := A_TickCount
    loop {
        if test()
            return true
        if (A_TickCount - start) >= ms
            return false
        Sleep(30)
    }
}

; ===================== THRUST COMBO (attack timing) =====================
; Each mark is a small red/white shield sliding right → left (~880 px/s) along the gold bar.
; The bar and spear jump between three lanes (y ≈ 237 / 307 / 377) from mark to mark.
; Space has to land while the shield is over the LIGHT part of the bar (x ≈ 908–1100).
; This watches all three lanes every frame, follows the shield, measures its speed and presses
; Space so the shield is at ATTACK_TARGET_X (default: light part's center) when it lands.
;   auto   = true: press Space for you; false: only watch (you press it — "record me")
;   record = save a timing picture in .\screenshots: one line per frame, time goes down.
;            Panels left→right: lane 1 (top), lane 2 (middle), lane 3 (bottom).
;            Margin: red = my Space, green = your Space. Magenta dots = the x I aim at.
; Returns a one-line summary.
RunCombo(auto, record := false) {
    if MY_CLASS = "mage"
        return RunSigils(auto)
    static X0 := 700, W := 772, YTOP := 225, NR := 165, LANES := [237, 307, 377], MAXT := 1500
    static MARGIN := 12, GAP := 10
    WinGetClientPos(&wx, &wy, , , WINDOW)
    stride := W * 4
    size := stride * NR
    hdc := DllCall("GetDC", "ptr", 0, "ptr")
    cdc := DllCall("CreateCompatibleDC", "ptr", hdc, "ptr")
    bi := Buffer(40, 0)
    NumPut("UInt", 40, "Int", W, "Int", -NR, "UShort", 1, "UShort", 32, bi)   ; top-down 32-bit
    pBits := 0
    hbm := DllCall("CreateDIBSection", "ptr", cdc, "ptr", bi, "uint", 0, "ptr*", &pBits, "ptr", 0, "uint", 0, "ptr")
    old := DllCall("SelectObject", "ptr", cdc, "ptr", hbm, "ptr")
    prev := Buffer(size, 0)
    havePrev := false
    FW := MARGIN + 3 * W + 2 * GAP
    film := record ? Buffer(FW * 4 * MAXT, 0) : 0
    t := 0
    DllCall("winmm\timeBeginPeriod", "uint", 1)

    ; the whole panel moves with its top line (lower in boss fights): capture that much lower.
    ; Lane rows are relative to the capture, so they stay the same.
    ctop := ComboSettledTop()
    shift := ctop ? ctop - 68 : 0
    YCAP := YTOP + shift
    target := ATTACK_TARGET_X ? ATTACK_TARGET_X : 1004
    presses := 0, userPresses := 0, armed := true, lastPress := -1000, myPressT := -1000
    pos := 0, lane := 0, lastPos := 0, lastLane := 0, lastPosT := 0, pressPos := 0, pressLane := 0, hitGap := false
    speed := 0.88, samples := 0                         ; px/ms (measured ~880 px/s in your video)
    frameMs := 17.0, lastFrameT := 0
    releaseAt := 0, closedSince := 0, wasOpen := false, iter := 0, open := true, hits := 0
    userDown := GetKeyState("Space", "P")
    notes := []
    start := NowMs()
    while NowMs() - start < 12000 {
        DllCall("BitBlt", "ptr", cdc, "int", 0, "int", 0, "int", W, "int", NR
            , "ptr", hdc, "int", wx + X0, "int", wy + YCAP, "uint", 0x00CC0020)
        now := NowMs()
        if releaseAt && now >= releaseAt {
            Send("{Space up}")
            releaseAt := 0
        }
        if Mod(iter++, 4) = 0 {                         ; panel still open? (cyan top border)
            open := (ct := ComboTop()) > 0
            if open && !ctop && !wasOpen {              ; it only showed up now: follow it
                ctop := ComboSettledTop()
                shift := ctop ? ctop - 68 : 0, YCAP := YTOP + shift
                now := NowMs()
            }
            if open && !hits && now - start < 1500 {    ; count the squares once the panel is up
                hits := CountComboHits(shift)
                if hits
                    notes.Push("this combo needs " hits " hits (squares under the track)")
            }
            if open {
                wasOpen := true
                closedSince := 0
            } else if !wasOpen {
                if now - start > 1500
                    break                               ; never opened
            } else if !closedSince
                closedSince := now
            else if now - closedSince > 400
                break                                   ; combo over
        }

        mark := 0                                       ; margin color for this line
        ud := GetKeyState("Space", "P")
        if ud && !userDown && now - myPressT > 120 {    ; (ignore my own Space)
            userPresses++
            mark := 0x00C000
            notes.Push("you: Space with the shield at x=" (pos ? pos " (" (pos - target) " px from " target ", lane " lane ")" : "? (not seen)"))
        }
        userDown := ud

        ; work only on new game frames
        changed := !havePrev || DllCall("ntdll\RtlCompareMemory", "ptr", pBits, "ptr", prev, "uptr", size, "uptr") != size
        if changed && wasOpen {
            if lastFrameT
                frameMs := frameMs * 0.8 + Min(now - lastFrameT, 80) * 0.2
            lastFrameT := now
            ; the shield = red pixels on a lane's middle rows
            pos := 0, lane := 0, bestN := 0
            for li, ly in LANES {
                first := 0, last := 0, n := 0
                for dy in [-4, 0, 4] {
                    row := pBits + (ly + dy - YTOP) * stride
                    i := 4
                    while i < W - 4 {
                        c := NumGet(row, i * 4, "UInt")
                        if (c >> 16 & 255) > 170 && (c >> 8 & 255) < 110 && (c & 255) < 110 {
                            if !first || i < first
                                first := i
                            if i > last
                                last := i
                            n++
                        }
                        i += 2
                    }
                }
                if n >= 2 && n > bestN && last - first <= 40
                    pos := (first + last) // 2 + X0, lane := li, bestN := n
            }
            ; speed is measured fresh for every shield (it differs per boss, maybe per mark):
            ; the first reading replaces the old value, later ones are averaged in
            if pos && (!lastPos || lane != lastLane || pos > lastPos + 120)
                samples := 0                            ; new shield
            if pos && lastPos && lane = lastLane && pos < lastPos && lastPos - pos < 400 && now > lastPosT {
                v := (lastPos - pos) / (now - lastPosT)
                if v > 0.1 && v < 6 {
                    speed := samples ? speed * 0.5 + v * 0.5 : v
                    samples++
                }
            }
            if !pos && now - lastPress > 60
                hitGap := true                             ; shield gone after my press (hit)
            if !armed && pos && now - lastPress > 120 && (hitGap || lane != pressLane || pos > pressPos + 120)
                armed := true                           ; a new shield came in
            if pos
                lastPos := pos, lastLane := lane, lastPosT := now
            if auto && armed && pos && presses < (hits ? hits : ATTACK_HITS) && pos > 900 {
                eta := (pos - target) / speed - ATTACK_LEAD_MS          ; ms until Space should go down
                if eta <= frameMs * 0.75 {              ; due before the next frame: wait it out exactly
                    due := now + Max(eta, 0)
                    while NowMs() < due
                        continue
                    Send("{Space down}")
                    myPressT := NowMs()
                    releaseAt := myPressT + 45
                    presses++
                    armed := false
                    lastPress := myPressT, pressPos := pos, pressLane := lane, hitGap := false
                    mark := 0xE00000
                    notes.Push("me: Space with the shield at x=" pos " (" (pos - target) " px from " target ", lane " lane
                        . ", " Round(speed * 1000) " px/s, waited " Round(Max(eta, 0)) " ms, aimed " ATTACK_LEAD_MS " ms early)")
                }
            }
            DllCall("ntdll\RtlMoveMemory", "ptr", prev, "ptr", pBits, "uptr", size)
            havePrev := true
        }

        if record && t < MAXT && (changed || mark) {
            line := film.Ptr + t * FW * 4
            loop MARGIN
                NumPut("UInt", mark, line, (A_Index - 1) * 4)
            for k, ly in LANES {
                dst := line + (MARGIN + (k - 1) * (W + GAP)) * 4
                DllCall("ntdll\RtlMoveMemory", "ptr", dst, "ptr", pBits + (ly - YTOP) * stride, "uptr", stride)
                NumPut("UInt", 0xFF00FF, dst, (target - X0) * 4)
            }
            t++
        }
        Sleep(-1)
    }
    if releaseAt
        Send("{Space up}")
    DllCall("winmm\timeEndPeriod", "uint", 1)
    DllCall("SelectObject", "ptr", cdc, "ptr", old)
    DllCall("DeleteObject", "ptr", hbm)
    DllCall("DeleteDC", "ptr", cdc)
    DllCall("ReleaseDC", "ptr", 0, "ptr", hdc)

    summary := auto ? "Thrust Combo: pressed Space " presses "x" : "Thrust Combo recorded: you pressed Space " userPresses "x"
    summary .= ", shield speed ~" Round(speed * 1000) " px/s, frame ~" Round(frameMs) " ms" (shift ? ", panel " shift " px lower" : "")
    if !wasOpen
        summary := "Thrust Combo panel not found on screen"
    Log("  " summary)
    for n in notes
        Log("    " n)
    if record && t
        SaveFilm(film, FW, t, auto ? "attack-test" : "attack-you")
    return summary
}

; How many hits this Thrust Combo needs = squares under the track (28 px wide, y 456–479).
; Empty squares are dark navy, the current one grey, landed ones white; the panel around them
; is darker still. Returns 0 if it can't tell.
CountComboHits(shift := 0) {
    for y in [468, 460] {
        px := ReadPixels(500, y + shift, 920, 1)
        n := 0, run := 0
        for c in px {
            if (c >> 16 & 255) + (c >> 8 & 255) + (c & 255) >= 68   ; square (101825 = 77) vs panel (0C121D = 59)
                run++
            else {
                if run >= 22 && run <= 34
                    n++
                run := 0
            }
        }
        if n
            return n
    }
    return 0
}

; ===================== ARCANE SIGILS (mage attack timing) =====================
; A white frame shrinks onto a rune; once it "locks on" it turns gold for ~270 ms, and Space has
; to land then. So: one press each time a gold frame shows up, until the panel closes. This needs
; no hit count: however many squares there are, each one gets its own gold frame.
; Gold is counted relative to the last white-frame picture, so landed (gold) squares don't count.
RunSigils(auto) {
    static DELAY := 40                                  ; ms into the gold window before pressing
    start := NowMs()
    while !(top := SigilTop()) && NowMs() - start < 1500
        Sleep(10)
    if !top {
        Log("  Arcane Sigils panel not found on screen")
        return "Arcane Sigils panel not found on screen"
    }
    cap := CapOpen(420, top + 140, 1080, 340)           ; rune area … squares (relative to the top line)
    DllCall("winmm\timeBeginPeriod", "uint", 1)
    presses := 0, userPresses := 0, armed := false, base := 0, goldAt := 0, lastSeen := NowMs(), iter := 0
    userDown := GetKeyState("Space", "P"), myPressT := -1000, notes := []
    while NowMs() - start < 20000 {
        if Mod(iter++, 5) = 0 {
            if SigilTop()
                lastSeen := NowMs()
            else if NowMs() - lastSeen > 800            ; (its top line flashes gold on CAST!)
                break
        }
        ud := GetKeyState("Space", "P")
        if ud && !userDown && NowMs() - myPressT > 120 {
            userPresses++
            notes.Push("you: Space " (goldAt ? Round(NowMs() - goldAt) " ms after the frame turned gold" : "with no gold frame"))
        }
        userDown := ud
        if !CapGrab(cap) {
            Sleep(-1)
            continue
        }
        gold := 0, white := 0
        y := 0
        while y < cap.h {
            row := cap.bits + y * cap.stride
            x := 0
            while x < cap.w {
                c := NumGet(row, x * 4, "UInt")
                r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
                if r > 200 && g > 165 && b < 160 && r - b > 60
                    gold++
                else if r > 215 && g > 215 && b > 215
                    white++
                x += 4
            }
            y += 6
        }
        now := NowMs()
        if white >= 12                                  ; a white frame closing in: next gold is a new rune
            armed := true, base := gold, goldAt := 0
        else if armed && gold - base >= 20 {
            if !goldAt
                goldAt := now
            if auto && now - goldAt >= DELAY {
                Send("{Space down}")
                myPressT := NowMs()
                Sleep(45)
                Send("{Space up}")
                presses++, armed := false
                notes.Push("me: Space " Round(myPressT - goldAt) " ms after the frame turned gold")
            }
        }
        Sleep(-1)
    }
    DllCall("winmm\timeEndPeriod", "uint", 1)
    CapClose(cap)
    summary := auto ? "Arcane Sigils: pressed Space " presses "x" : "Arcane Sigils recorded: you pressed Space " userPresses "x"
    Log("  " summary)
    for n in notes
        Log("    " n)
    return summary
}

; y of the ARCANE SIGILS panel's purple top line (0 = not open)
SigilTop() {
    for i, c in ReadPixels(960, 50, 1, 160) {
        if !ColorNear(c, 0xB283F3, 28)
            continue
        y := 50 + i - 1
        if ColorNear(PixelAt(600, y), 0xB283F3, 28) && ColorNear(PixelAt(1300, y), 0xB283F3, 28)
            return y
    }
    return 0
}

; ===================== DODGE (enemy attacks) =====================
; Two kinds of panels. Both sit 50 px lower in boss fights (under the boss HP bar), so they're
; found by their top line instead of fixed spots:
;  INCOMING! / HEAVY ATTACK!  (red top line): something — a ball, a wave, spiked walls, a shrinking
;     frame — flies at a zone next to your shield (white = DODGE, blue edges = BLOCK), from the
;     left, the right or both sides at once. Space has to land while it's over the white part.
;  BARRAGE!  (orange top line): an orange cursor sweeps along a bar with several zones (light
;     blue = BLOCK, white middle = DODGE). One Space per zone, as the cursor crosses it.
; Speeds differ per attack, so each attack's speed is measured while it moves (like the combo).

; Finds an enemy-attack panel: returns the y of its top line (0 = none), kind "incoming" / "barrage"
; Read on the right half: the helper's own status tooltip / strip (top left, x 10-800) covers the left
DodgePanel(&kind := "") {
    kind := ""
    run := 0, k := ""
    for i, c in ReadPixels(1490, 60, 1, 200) {
        kk := LineKind(c)
        run := kk != "" && kk = k ? run + 1 : (kk != "" ? 1 : 0)
        k := kk
        if run != 3
            continue
        y0 := 60 + i - 3
        n := 0
        for c2 in ReadPixels(1300, y0, 1, 6)             ; same line further in
            n += LineKind(c2) = k
        if n < 3
            continue
        if k = "incoming"
            ok := ColorNear(PixelAt(1100, y0 + 12), 0x1A1C31, 16) && ColorNear(PixelAt(1000, y0 + 12), 0x1A1C31, 16)
                && ColorNear(PixelAt(1000, y0 + 45), 0x1A1C31, 16)     ; dark title strip under the line
        else
            ok := Lum(PixelAt(1150, y0 + 40)) < 130 && (Lum(PixelAt(700, y0 + 240)) < 130 || Lum(PixelAt(1150, y0 + 240)) < 130)
        if ok {
            kind := k
            return y0
        }
    }
    return 0
}
LineKind(c) {
    r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
    return r > 165 && g < 95 && b < 100 ? "incoming" : r > 195 && g >= 95 && g < 160 && b < 110 ? "barrage" : ""
}
Lum(c) => (c >> 16 & 255) + (c >> 8 & 255) + (c & 255)
PixelAt(x, y) => Integer(PixelGetColor(x, y))

; The attack's name (top right of the panel, big white letters) as a shape: "total width/last word
; width/ink columns" in px, e.g. "250/89/194" for MOONLESS SLASH. Text can't be read, but the shape
; tells attacks apart well enough to give some their own timing. "" = no title seen.
; Read from a dodge capture whose row 0 is the panel's top line and column 0 is screen x cx0.
; Quick (~2 ms): every 3rd row (the title's letters are drawn in 3 px blocks), and only from the
; right end leftwards until the title's start
TitleSigCap(bits, stride, cx0, cw) {
    x1 := 900 - cx0, W := Min(cw - 1, 1495 - cx0) - x1 + 1
    inkAt(x) {                                          ; x = 1 … W
        o := (x1 + x - 1) * 4
        tsy := 22
        while tsy < 52 {
            c := NumGet(bits, tsy * stride + o, "UInt")
            if (c >> 16 & 255) > 175 && (c >> 8 & 255) > 175 && (c & 255) > 175
                return true
            tsy += 3
        }
        return false
    }
    return TitleShape(inkAt, W)
}
TitleShape(ink, W) {
    right := 0
    x := W
    while x >= 1 && !right {
        if ink(x)
            right := x
        x--
    }
    if !right
        return ""
    left := right, lastWord := 0, gap := 0, cols := 0
    x := right
    while x >= 1 {
        if ink(x) {
            if gap >= 12 && !lastWord                   ; first space from the right: end of the last word
                lastWord := right - (x + gap) + 1
            left := x, gap := 0, cols++
        } else if ++gap > 40                            ; past the start of the title
            break
        x--
    }
    return (right - left + 1) "/" (lastWord ? lastWord : right - left + 1) "/" cols
}

; --- per-attack timing: some attacks need their own nudge (ms; + = press later, - = earlier).
; Built in from recorded clips; more can be saved in the window (Dodge tab), stored in
; PathHelper.ini [AttackTiming] as  shape = ms|name
AttackTable() {
    static tbl := 0
    if !tbl {
        tbl := Map()
        ; Moonless Slash: two long swords, the tip counts and it's hidden behind the zone at the end
        ; Cage Swing: the fist slows its speed-up near the end, so it was pressed early (BLOCK)
        for sig, v in Map("250/89/194", [-30, "Moonless Slash"], "178/89/142", [35, "Cage Swing"])
            tbl[sig] := {ms: v[1], name: v[2], builtIn: true}
        try for line in StrSplit(IniRead(INI_FILE, "AttackTiming"), "`n", "`r") {
            if !(p := InStr(line, "="))
                continue
            sig := Trim(SubStr(line, 1, p - 1)), v := StrSplit(SubStr(line, p + 1), "|")
            if IsNumber(Trim(v[1]))
                tbl[sig] := {ms: Integer(Number(Trim(v[1]))), name: v.Length > 1 ? Trim(v[2]) : ""
                    , builtIn: tbl.Has(sig) && tbl[sig].builtIn}
        }
    }
    return tbl
}
AttackAdjust(sig, &name := "") {
    name := ""
    if sig = ""
        return 0
    for k, e in AttackTable()
        if SigMatch(sig, k) {
            name := e.name
            return e.ms
        }
    return 0
}
SaveAttack(sig, ms, name) {
    for k, e in AttackTable()                           ; already listed under a near-identical shape
        if SigMatch(sig, k) {
            sig := k
            break
        }
    t := AttackTable()
    t[sig] := {ms: ms, name: name, builtIn: t.Has(sig) && t[sig].builtIn}
    try IniWrite(ms "|" name, INI_FILE, "AttackTiming", sig)
}
RemoveAttack(sig) {
    t := AttackTable()
    if !t.Has(sig)
        return
    if t[sig].builtIn {                                 ; built in: keep it listed, at 0 ms
        t[sig].ms := 0
        try IniWrite("0|" t[sig].name, INI_FILE, "AttackTiming", sig)
    } else {
        t.Delete(sig)
        try IniDelete(INI_FILE, "AttackTiming", sig)
    }
}

; Does title shape `sig` ("w/last/ink") match `want`? (width and last word ±1 px, ink ±8%)
SigMatch(sig, want) {
    a := StrSplit(sig, "/"), b := StrSplit(want, "/")
    if a.Length < 3 || b.Length < 3
        return false
    return Abs(a[1] - b[1]) <= 1 && Abs(a[2] - b[2]) <= 1 && Abs(a[3] - b[3]) <= Max(4, b[3] * 0.08)
}

; y of the panel's top line, 0 = gone (the full panel check: a boss's portrait at the top has the same red)
TopLineY(kind) => (y := DodgePanel(&k)) && k = kind ? y : 0

; Waits until the panel stops sliding in; returns its final top line (0 = it went away)
DodgeSettle(ty, kind) {
    loop 8 {
        Sleep(40)                                       ; > 2 game frames: same y twice = it stopped
        t2 := TopLineY(kind)
        if !t2 || t2 = ty
            return t2
        ty := t2
    }
    return ty
}

DodgeRun(ty, kind) {
    ty := DodgeSettle(ty, kind)
    if !ty
        return 0
    n := kind = "barrage" ? RunBarrage(ty) : RunIncoming(ty)
    try GuiLastAttack()                                 ; window updated after the dodge, never during
    return n
}

; --- screen capture into a buffer (one BitBlt per frame) ---
CapOpen(x, y, w, h) {
    WinGetClientPos(&wx, &wy, , , WINDOW)
    cap := {x: wx + x, y: wy + y, w: w, h: h, stride: w * 4, size: w * 4 * h}
    cap.hdc := DllCall("GetDC", "ptr", 0, "ptr")
    cap.cdc := DllCall("CreateCompatibleDC", "ptr", cap.hdc, "ptr")
    bi := Buffer(40, 0)
    NumPut("UInt", 40, "Int", w, "Int", -h, "UShort", 1, "UShort", 32, bi)   ; top-down 32-bit
    bits := 0
    cap.hbm := DllCall("CreateDIBSection", "ptr", cap.cdc, "ptr", bi, "uint", 0, "ptr*", &bits, "ptr", 0, "uint", 0, "ptr")
    cap.bits := bits
    cap.old := DllCall("SelectObject", "ptr", cap.cdc, "ptr", cap.hbm, "ptr")
    cap.prev := Buffer(cap.size, 0)
    cap.havePrev := false
    return cap
}
; grabs a frame; true if it differs from the last one
CapGrab(cap) {
    DllCall("BitBlt", "ptr", cap.cdc, "int", 0, "int", 0, "int", cap.w, "int", cap.h
        , "ptr", cap.hdc, "int", cap.x, "int", cap.y, "uint", 0x00CC0020)
    if cap.havePrev && DllCall("ntdll\RtlCompareMemory", "ptr", cap.bits, "ptr", cap.prev, "uptr", cap.size, "uptr") = cap.size
        return false
    DllCall("ntdll\RtlMoveMemory", "ptr", cap.prev, "ptr", cap.bits, "uptr", cap.size)
    cap.havePrev := true
    return true
}
CapClose(cap) {
    DllCall("SelectObject", "ptr", cap.cdc, "ptr", cap.old)
    DllCall("DeleteObject", "ptr", cap.hbm)
    DllCall("DeleteDC", "ptr", cap.cdc)
    DllCall("ReleaseDC", "ptr", 0, "ptr", cap.hdc)
}

; --- INCOMING! / HEAVY ATTACK! ---
; The first frame is kept as the "still picture": zones and shield are found in it, and anything
; bright that wasn't bright there is an attack. For each zone, the attack is looked for on the
; side away from the shield (both sides if there's no shield).
RunIncoming(ty) {
    static X0 := 440, W := 1040, NR := 238, TOP := 79       ; capture = top line … track bottom
    cap := CapOpen(X0, ty, W, TOP + NR)
    stride := cap.stride
    trk := cap.bits + TOP * stride                      ; the track part of the capture
    DllCall("winmm\timeBeginPeriod", "uint", 1)
    CapGrab(cap)
    bg := Buffer(stride * NR)
    DllCall("ntdll\RtlMoveMemory", "ptr", bg, "ptr", trk, "uptr", stride * NR)
    zones := FindDodgeZones(bg, W, NR, &sL, &sR)
    global LastAttack
    sig := TitleSigCap(cap.bits, stride, X0, W)         ; which attack (by its title's shape)
    adj := AttackAdjust(sig, &aname)
    LastAttack := {sig: sig, name: aname, ms: adj}
    atkTxt := sig = "" ? "" : ", attack " (aname != "" ? aname " " : "") "[" sig "]" (adj ? " " (adj > 0 ? "+" : "") adj " ms" : "")
    if !zones.Length && (orb := OrbitSetup(bg, stride, W, NR))   ; no straight track: a ring (Hollow Siphon…)?
        return RunOrbit(cap, trk, bg, stride, W, NR, orb, X0, adj, atkTxt)
    ; or a track bar with a cursor sliding along it (Stonefall, Wheel Roll, Echoes, Grate Shower…)
    if !zones.Length && BarrageZones(cap.bits + 200 * stride, W).Length {
        DllCall("winmm\timeEndPeriod", "uint", 1)
        CapClose(cap)
        return RunCursorBar(ty, "track", adj, atkTxt)
    }
    watch := []
    for z in zones {
        sides := sR ? [(sL + sR) / 2 > z.c ? -1 : 1] : [-1, 1]   ; -1 = attack comes from the left
        for sd in sides
            watch.Push({z: z, side: sd, edge: StillEdge(bg, stride, W, z, sd), dist: 0, t: 0, seen: 0
                , moving: false, aT: 0, hist: [], q: 0, v: 0, width: 0, rawW: 0, trail0: 0, armed: true, pressT: -1000})
    }
    zoneTxt := ""
    for z in zones
        zoneTxt .= (zoneTxt = "" ? "" : ", ") (z.l + X0) "-" (z.r + X0)
    presses := 0, releaseAt := 0, closedSince := 0, frameMs := 17.0, lastFrameT := 0, bothSides := false
    notes := []
    start := NowMs()
    if !zones.Length {
        Log("  dodge: couldn't find the DODGE zone on this INCOMING panel" (atkTxt != "" ? " (" SubStr(atkTxt, 3) ")" : ""))
        Screenshot("dodge-unknown")
    }
    while zones.Length && NowMs() - start < 10000 {
        changed := CapGrab(cap)
        now := NowMs()
        if releaseAt && now >= releaseAt {
            Send("{Space up}")
            releaseAt := 0
        }
        ; panel still up? (its red top line)
        if LineKind(NumGet(cap.bits, 3 * stride + 10 * 4, "UInt")) = "incoming" || LineKind(NumGet(cap.bits, 3 * stride + (W - 10) * 4, "UInt")) = "incoming"
            closedSince := 0
        else if !closedSince
            closedSince := now
        else if now - closedSince > 250
            break
        if !changed {
            Sleep(-1)
            continue
        }
        if lastFrameT
            frameMs := frameMs * 0.8 + Min(now - lastFrameT, 80) * 0.2
        lastFrameT := now

        best := 0, bestEta := 99999, movingSides := 0
        for wt in watch {
            z := wt.z
            ; nearest new-and-bright column outside the zone's still picture, then how wide it is
            lead := -1, trail := -1, gap := 0, blob := []
            x := wt.edge
            while x >= 0 && x < W {
                n := 0
                y := z.top
                while y <= z.bot {
                    o := y * stride + x * 4
                    c := NumGet(trk, o, "UInt")
                    if ((c >> 16 & 255) > 120 || (c >> 8 & 255) > 120 || (c & 255) > 120) {
                        c0 := NumGet(bg, o, "UInt")
                        if !((c0 >> 16 & 255) > 120 || (c0 >> 8 & 255) > 120 || (c0 & 255) > 120)
                            n++
                    }
                    y += 4
                }
                if n >= 2 {
                    if lead < 0
                        lead := x
                    gap := 0
                } else if lead >= 0 && (gap += 2) > 16
                    break
                if lead >= 0
                    blob.Push([x, n])
                x += wt.side < 0 ? -2 : 2
            }
            if lead >= 0 {                                  ; width = its solid body (not a thin tail)
                peak := 0
                for p in blob
                    peak := Max(peak, p[2])
                for p in blob
                    if p[2] >= Max(2, peak // 3)
                        trail := p[1]
            }
            if lead < 0 {
                if wt.seen && now - wt.seen > 250
                    wt.moving := false, wt.width := 0, wt.seen := 0
            } else {
                dist := wt.side < 0 ? z.c - lead : lead - z.c  ; leading edge → white zone center
                ; at the zone's edge it slides behind the zone's own picture: from there on the
                ; last clear position + speed are used instead
                atEdge := Abs(lead - wt.edge) <= 16
                if wt.moving && wt.armed && wt.v > 0.15 && dist > wt.dist - wt.v * (now - wt.t) + 80 && DodgeEta(wt, now) > -150 {
                    ; something far behind while this one is still on its way (its tail, a splash): ignore
                } else if !wt.seen || now - wt.seen > 250 || dist > wt.dist + 80 {   ; a new strike
                    wt.moving := false, wt.width := 0, wt.rawW := 0, wt.trail0 := trail, wt.dist := dist, wt.t := now, wt.v := 0, wt.q := 0
                    wt.armed := wt.armed || now - wt.pressT > 300
                } else if !atEdge && Abs(dist - wt.dist) > 1 {
                    if !wt.moving && Abs(dist - wt.dist) > 3
                        wt.moving := true, wt.aT := wt.t, wt.hist := [[wt.t, wt.dist]]
                    if wt.moving && now - wt.t > 150 {
                        ; seen again after a long while out of sight: keep the speed it had
                    } else if wt.moving {
                        ; speed over the last ~150 ms, plus a fit of the whole run that allows for
                        ; speeding up (waves and frames start slow and get faster)
                        ; it stood still a while and only now really got going (spiked walls stall
                        ; before closing in): that's not speeding up, so start measuring from here
                        hp := wt.hist[wt.hist.Length]
                        if wt.hist.Length >= 2 {
                            pp := wt.hist[wt.hist.Length - 1]
                            stallV := Abs(pp[2] - hp[2]) / Max(hp[1] - pp[1], 1)
                            curV := Abs(dist - hp[2]) / Max(now - hp[1], 1)
                            if hp[1] - pp[1] > 60 && stallV < 0.5 * curV
                                wt.hist := [hp]
                        }
                        wt.hist.Push([now, dist])
                        if wt.hist.Length > 40
                            wt.hist.RemoveAt(1)
                        i := wt.hist.Length
                        while i > 1 && now - wt.hist[i - 1][1] <= 150
                            i--
                        h := wt.hist[Max(i - 1, 1)]
                        if now - h[1] > 50
                            wt.v := (h[2] - dist) / (now - h[1])
                        wt.q := FitMotion(wt.hist)
                    }
                    wt.dist := dist, wt.t := now
                    wt.rawW := Min(Abs(lead - trail) + 2, 220)  ; what's visible now (stand-in until measured)
                    if Abs(trail - wt.trail0) > 6               ; it has left its starting spot: real width
                        wt.width := Min(Abs(lead - trail) + 2, 220)
                }
                wt.seen := now
            }
            if wt.armed && wt.moving && wt.t - wt.aT > 50 && wt.v > 0.15 && wt.v < 8 {
                movingSides |= wt.side < 0 ? 1 : 2
                eta := DodgeEta(wt, now)
                if eta > -60 && eta < bestEta
                    best := wt, bestEta := eta
            }
        }
        if movingSides = 3                              ; closing in from both sides (frame / walls)
            bothSides := true
        if best && bothSides
            bestEta -= DODGE_BOTH_SIDES_MS
        if best
            bestEta += adj                              ; this attack's own nudge (if it has one)
        if best && bestEta <= frameMs * 0.75 {
            due := now + Max(bestEta, 0)
            while NowMs() < due
                continue
            Send("{Space down}")
            t := NowMs()
            releaseAt := t + 45
            presses++
            for wt in watch                                  ; attacks landing together = one press
                if wt.armed && wt.moving && wt.v > 0.15 && DodgeEta(wt, now) < bestEta + 120
                    wt.armed := false, wt.pressT := t
            notes.Push("Space with the attack's center " Round(best.dist + best.width / 2 - best.v * (now - best.t)) " px before the zone center ("
                . (best.side < 0 ? "from the left" : "from the right") ", " Round(best.v * 1000) " px/s, "
                . best.width " px wide, waited " Round(Max(bestEta, 0)) " ms" (bothSides ? ", both sides: " DODGE_BOTH_SIDES_MS " ms earlier" : "") ")")
        }
        Sleep(-1)
    }
    if releaseAt
        Send("{Space up}")
    DllCall("winmm\timeEndPeriod", "uint", 1)
    CapClose(cap)
    if zones.Length
        Log("  dodge: pressed Space " presses "x (zones " zoneTxt (sR ? ", shield " (sL + X0) "-" (sR + X0) : ", no shield") atkTxt ")")
    for n in notes
        Log("    " n)
    return presses
}

; --- ring attacks (Hollow Siphon, Root of Ruin, Corona Glare…): a dotted ring around the shield
; (purple, gold, red… dots), a white arc with blue ends on it (the DODGE zone), and a small square
; going round the ring, turning the dots behind it another color. Space has to land while the square is on the white arc. Positions are angles
; around the shield: the square is found from what changed since the last frame (minus the gold
; trail), its turning speed is measured, and Space goes down as it reaches each arc's middle.

; Is this a ring panel? Returns {cx, cy, r, zones: [{a1, a2, ac}]} (angles in degrees) or 0
OrbitSetup(bg, stride, W, NR) {
    px(x, y) => NumGet(bg, y * stride + x * 4, "UInt")
    ; the shield (gold rim) = the ring's center. Gold ring dots look the same, so the shield is the
    ; bunch of gold around the middle (median) of all of it
    gxs := [], gys := []
    y := 0
    while y < NR {
        x := W // 2 - 260
        while x < W // 2 + 260 {
            c := px(x, y)
            if (c >> 16 & 255) > 200 && (c >> 8 & 255) > 140 && (c >> 8 & 255) < 225 && (c & 255) < 110
                gxs.Push(x), gys.Push(y)
            x += 2
        }
        y += 2
    }
    if gxs.Length < 30
        return 0
    mx := Median(gxs), my := Median(gys)
    gx1 := 9999, gx2 := 0, gy1 := 9999, gy2 := 0, gn := 0
    for i, gx in gxs
        if Abs(gx - mx) < 70 && Abs(gys[i] - my) < 70
            gn++, gx1 := Min(gx1, gx), gx2 := Max(gx2, gx), gy1 := Min(gy1, gys[i]), gy2 := Max(gy2, gys[i])
    if gn < 30 || gx2 - gx1 > 140 || gy2 - gy1 > 140
        return 0
    cx := (gx1 + gx2) / 2, cy := (gy1 + gy2) / 2
    ; the ring: small colored dots (purple, gold, red… depends on the attack, and the ones behind the
    ; square change color) all at about the same distance, all the way round, outside the shield
    minD := Sqrt(((gx2 - gx1) / 2) ** 2 + ((gy2 - gy1) / 2) ** 2) + 8
    dists := [], angs := []
    y := 0
    while y < NR {
        x := Max(0, Round(cx) - 230)
        while x < Min(W, Round(cx) + 230) {
            c := px(x, y)
            r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
            hi := Max(r, g, b), lo := Min(r, g, b)
            ; colored (not the arcs' blue ends), or the dim slate-blue dots of some rings (Sad Twinkle)
            if hi > 110 && hi - lo > 60 && !(b > 200 && g > 110 && r < 110)
                || b > 90 && b < 160 && b > r + 35 && b > g + 25 {
                d := Sqrt((x - cx) ** 2 + (y - cy) ** 2)
                if d > minD && d < 220
                    dists.Push(d), angs.Push(OrbitAngle(x - cx, y - cy))
            }
            x += 2
        }
        y += 2
    }
    if dists.Length < 40
        return 0
    rad := Median(dists)
    near := 0, sectors := Map()                         ; most of it on one circle, all the way round
    for i, d in dists
        if Abs(d - rad) <= 18
            near++, sectors[Floor(angs[i] / 30)] := 1
    if near < 30 || near < dists.Length * 0.6 || sectors.Count < 7
        return 0
    ; DODGE arcs: white on the ring with blue ends, in 5° steps
    white := Map(), blue := Map()
    y := 0
    while y < NR {
        x := Max(0, Round(cx - rad - 45))
        while x < Min(W, Round(cx + rad + 45)) {
            if x >= gx1 - 6 && x <= gx2 + 6 && y >= gy1 - 6 && y <= gy2 + 6 {
                x += 2
                continue
            }
            d := Sqrt((x - cx) ** 2 + (y - cy) ** 2)
            if Abs(d - rad) <= 45 {
                c := px(x, y)
                r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
                k := Floor(OrbitAngle(x - cx, y - cy) / 5)
                if r > 225 && g > 225 && b > 225
                    white[k] := (white.Has(k) ? white[k] : 0) + 1
                else if b > 200 && g > 110 && r < 110
                    blue[k] := (blue.Has(k) ? blue[k] : 0) + 1
            }
            x += 2
        }
        y += 2
    }
    zones := []
    done := Map()
    for k, n in white {
        if done.Has(k) || n < 3
            continue
        ; grow the run of white bins both ways (wrapping round)
        lo := k, hi := k, total := 0
        while white.Has(Mod(lo - 1 + 72, 72)) && white[Mod(lo - 1 + 72, 72)] >= 3 && hi - lo < 70
            lo--
        while white.Has(Mod(hi + 1, 72)) && white[Mod(hi + 1, 72)] >= 3 && hi - lo < 70
            hi++
        hasBlue := false
        i := lo
        while i <= hi {
            kk := Mod(i + 72, 72)
            done[kk] := 1
            total += white[kk]
            i++
        }
        i := lo - 3
        while i <= hi + 3 {
            if blue.Has(Mod(i + 72, 72))
                hasBlue := true
            i++
        }
        if total >= 30 && hasBlue
            zones.Push({a1: lo * 5, a2: hi * 5 + 5, ac: Mod((lo * 5 + hi * 5 + 5) / 2 + 720, 360)})
    }
    if !zones.Length
        return 0
    return {cx: cx, cy: cy, r: rad, zones: zones}
}

OrbitAngle(dx, dy) => Mod(OrbAtan2(dy, dx) * 57.29578 + 360, 360)   ; screen angle: 0 = right, 90 = down
OrbAtan2(y, x) => DllCall("msvcrt\atan2", "double", y, "double", x, "cdecl double")
Median(arr) {
    s := ""
    for v in arr
        s .= Format("{:010.3f}", v) "`n"
    s := Sort(RTrim(s, "`n"))
    parts := StrSplit(s, "`n")
    return Number(parts[(parts.Length + 1) // 2])
}

RunOrbit(cap, trk, bg, stride, W, NR, orb, X0, adj := 0, atkTxt := "") {
    pv := Buffer(stride * NR)
    DllCall("ntdll\RtlMoveMemory", "ptr", pv, "ptr", bg, "uptr", stride * NR)
    zoneTxt := ""
    for z in orb.zones
        zoneTxt .= (zoneTxt = "" ? "" : ", ") Round(z.a1) "-" Round(z.a2) "°"
    presses := 0, releaseAt := 0, closedSince := 0, frameMs := 17.0, lastFrameT := 0
    notes := [], hist := [], ang := -1, angT := 0, omega := 0
    done := Map()
    ; the ring's pixels (every 3rd), worked out once so each frame is one quick pass
    rIn := orb.r - 35, rOut := orb.r + 35
    ringPx := []
    y := Max(0, Round(orb.cy - rOut))
    while y <= Min(NR - 1, Round(orb.cy + rOut)) {
        x := Max(0, Round(orb.cx - rOut))
        while x <= Min(W - 1, Round(orb.cx + rOut)) {
            d2 := (x - orb.cx) ** 2 + (y - orb.cy) ** 2
            if d2 >= rIn * rIn && d2 <= rOut * rOut
                ringPx.Push(y * stride + x * 4, x, y)
            x += 3
        }
        y += 3
    }
    start := NowMs()
    while NowMs() - start < 10000 {
        changed := CapGrab(cap)
        now := NowMs()
        if releaseAt && now >= releaseAt {
            Send("{Space up}")
            releaseAt := 0
        }
        if LineKind(NumGet(cap.bits, 3 * stride + 10 * 4, "UInt")) = "incoming" || LineKind(NumGet(cap.bits, 3 * stride + (W - 10) * 4, "UInt")) = "incoming"
            closedSince := 0
        else if !closedSince
            closedSince := now
        else if now - closedSince > 250
            break
        if !changed {
            Sleep(-1)
            continue
        }
        if lastFrameT
            frameMs := frameMs * 0.8 + Min(now - lastFrameT, 80) * 0.2
        lastFrameT := now
        ; what moved on the ring since the last frame (not the dots turning gold behind it)
        sx := 0, sy := 0, n := 0, mvX := [], mvY := []
        i := 1, cnt := ringPx.Length
        while i < cnt {
            o := ringPx[i]
            c := NumGet(trk, o, "UInt"), p := NumGet(pv, o, "UInt")
            if c != p {
                diff := Abs((c >> 16 & 255) - (p >> 16 & 255)) + Abs((c >> 8 & 255) - (p >> 8 & 255)) + Abs((c & 255) - (p & 255))
                if diff > 90 && !((c >> 16 & 255) > 200 && (c >> 8 & 255) > 140 && (c & 255) < 120)
                    sx += ringPx[i + 1], sy += ringPx[i + 2], n++, mvX.Push(ringPx[i + 1]), mvY.Push(ringPx[i + 2])
            }
            i += 3
        }
        DllCall("ntdll\RtlMoveMemory", "ptr", pv, "ptr", trk, "uptr", stride * NR)
        if n >= 4 {
            ; the square is the big bunch of change; single dots changing color elsewhere on the ring
            ; (trails that aren't gold) are dropped: keep what's near the middle of it all
            mx := sx / n, my := sy / n, sx := 0, sy := 0, k := 0
            for j, vx in mvX
                if Abs(vx - mx) < 45 && Abs(mvY[j] - my) < 45
                    sx += vx, sy += mvY[j], k++
            if k >= 4 && k < n
                n := k
            else
                sx := mx * n, sy := my * n
            a := OrbitAngle(sx / n - orb.cx, sy / n - orb.cy)
            if ang >= 0 {                                   ; unwrap: shortest way from the last angle
                da := Mod(a - Mod(ang, 360) + 540, 360) - 180
                a := ang + da
            }
            ang := a, angT := now
            hist.Push([now, a])
            while hist.Length > 1 && now - hist[1][1] > 300
                hist.RemoveAt(1)
            if hist.Length >= 3 && now - hist[1][1] >= 60 {
                ; least-squares turning speed (°/ms) over the last 300 ms
                st := 0, sa := 0
                for h in hist
                    st += h[1], sa += h[2]
                tm := st / hist.Length, am := sa / hist.Length, sxy := 0, sxx := 0
                for h in hist
                    sxy += (h[1] - tm) * (h[2] - am), sxx += (h[1] - tm) ** 2
                if sxx > 0
                    omega := sxy / sxx
            }
        }
        if ang < 0 || Abs(omega) < 0.02 || Abs(omega) > 3
            continue
        ; next arc ahead of the square (in the way it turns)
        best := 0, bestD := 999
        for i, z in orb.zones {
            if done.Has(i)
                continue
            cur := Mod(ang + omega * (now - angT), 360)
            dd := omega > 0 ? Mod(z.ac - cur + 720, 360) : Mod(cur - z.ac + 720, 360)
            if dd > 360 - (z.a2 - z.a1) / 2 + 2 {          ; past the middle but still on the arc: now
                dd := 0
            } else if dd > 300 {                            ; gone past the arc
                done[i] := 1
                continue
            }
            if dd < bestD
                best := i, bestD := dd
        }
        if !best
            continue
        eta := bestD / Abs(omega) - DODGE_LEAD_MS + adj
        if eta <= frameMs * 0.75 {
            due := now + Max(eta, 0)
            while NowMs() < due
                continue
            Send("{Space down}")
            releaseAt := NowMs() + 45
            presses++
            done[best] := 1
            z := orb.zones[best]
            notes.Push("Space with the square " Round(bestD) "° before the arc's middle (" Round(z.ac) "°, turning "
                . Round(Abs(omega) * 1000) "°/s, waited " Round(Max(eta, 0)) " ms)")
        }
        Sleep(-1)
    }
    if releaseAt
        Send("{Space up}")
    DllCall("winmm\timeEndPeriod", "uint", 1)
    CapClose(cap)
    Log("  dodge (ring): pressed Space " presses "x (arcs " zoneTxt ", ring r=" Round(orb.r) " around " Round(orb.cx + X0) "," Round(orb.cy) atkTxt ")")
    for n2 in notes
        Log("    " n2)
    return presses
}

; ms until Space should go down so the attack's center is on the white zone's center when it lands
; (from its last clearly seen position, moved on by its speed — or by the speeding-up fit)
DodgeEta(wt, now) {
    goal := -((wt.width ? wt.width : wt.rawW) / 2 + DODGE_OFFSET)   ; leading edge this far past the zone center
    if wt.q {                                           ; d(τ) = c0 + c1·τ + c2·τ²  (τ = ms since q.t0)
        q := wt.q
        a := q.c2, b := q.c1, c := q.c0 - goal
        disc := b * b - 4 * a * c
        if Abs(a) > 1e-9 && disc >= 0 {
            r1 := (-b - Sqrt(disc)) / (2 * a), r2 := (-b + Sqrt(disc)) / (2 * a)
            tau := Min(r1, r2) > 0 ? Min(r1, r2) : Max(r1, r2)
            if tau > 0
                return q.t0 + tau - now - DODGE_LEAD_MS
        }
    }
    return (wt.dist - goal) / wt.v - (now - wt.t) - DODGE_LEAD_MS
}

; least-squares fit of distance over time, allowing for speeding up. 0 = not enough to go on,
; or it isn't speeding up (then plain speed is used)
FitMotion(hist) {
    n := hist.Length
    if n < 6 || hist[n][1] - hist[1][1] < 200
        return 0
    t0 := hist[1][1]
    s1 := s2 := s3 := s4 := d0 := d1 := d2 := 0
    for p in hist {
        x := (p[1] - t0) / 100, y := p[2]                ; τ in 100 ms units keeps the sums small
        s1 += x, s2 += x * x, s3 += x * x * x, s4 += x * x * x * x
        d0 += y, d1 += x * y, d2 += x * x * y
    }
    det := n * (s2 * s4 - s3 * s3) - s1 * (s1 * s4 - s3 * s2) + s2 * (s1 * s3 - s2 * s2)
    if Abs(det) < 1e-9
        return 0
    c0 := (d0 * (s2 * s4 - s3 * s3) - s1 * (d1 * s4 - s3 * d2) + s2 * (d1 * s3 - s2 * d2)) / det
    c1 := (n * (d1 * s4 - d2 * s3) - d0 * (s1 * s4 - s3 * s2) + s2 * (s1 * d2 - d1 * s2)) / det
    c2 := (n * (s2 * d2 - s3 * d1) - s1 * (s1 * d2 - s2 * d1) + d0 * (s1 * s3 - s2 * s2)) / det
    if c2 >= 0 || c2 < -60                              ; not speeding up / nonsense
        return 0
    return {t0: t0, c0: c0, c1: c1 / 100, c2: c2 / 10000}
}

; first column next to the zone (on side sd) that isn't part of its still picture (blue edges etc.)
StillEdge(bg, stride, W, z, sd) {
    x := sd < 0 ? z.l - 2 : z.r + 2
    while x > 0 && x < W - 1 {
        n := 0
        y := z.top
        while y <= z.bot {
            c := NumGet(bg, y * stride + x * 4, "UInt")
            if (c >> 16 & 255) > 120 || (c >> 8 & 255) > 120 || (c & 255) > 120
                n++
            y += 4
        }
        if n < 2
            return x
        x += sd < 0 ? -2 : 2
    }
    return x
}

; Zones = tall white columns with blue right next to them (not the shield, which has a gold rim).
; Returns [{l, r, c, top, bot}] in capture coordinates; sL/sR = shield x range (0 = none).
FindDodgeZones(p, W, NR, &sL, &sR) {
    stride := W * 4
    cols := []
    sL := 0, sR := 0
    x := 0
    while x < W {
        wr := 0, wBest := 0, wTop := 0, wBot := 0, wStart := 0, br := 0, bBest := 0, gold := 0, blueAny := 0
        y := 0
        while y < NR {
            c := NumGet(p, y * stride + x * 4, "UInt")
            r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
            if r > 225 && g > 225 && b > 225 {
                if !wr
                    wStart := y
                wr++
                if wr > wBest
                    wBest := wr, wTop := wStart, wBot := y
            } else
                wr := 0
            if b > 200 && g > 110 && r < 110 {
                br++
                bBest := Max(bBest, br)
            } else
                br := 0
            if r > 200 && g > 140 && g < 225 && b < 110
                gold++
            if b > 200 && g > 110 && r < 110
                blueAny++
            y += 2
        }
        cols.Push({x: x, w: wBest, top: wTop, bot: wBot, b: bBest, gold: gold, blue: blueAny})
        x += 2
    }
    ; shield = a gold-rimmed group of columns with blue inside (an orange fireball has no blue)
    for grp in ColumnGroups(cols, c => c.gold >= 3) {
        hasBlue := false
        loop grp.j - grp.i + 1
            hasBlue := hasBlue || cols[grp.i + A_Index - 1].blue >= 3
        if hasBlue && grp.r - grp.l >= 30 && grp.r - grp.l <= 160 {
            sL := grp.l, sR := grp.r
            break
        }
    }
    ; zones = groups of tall-white columns (outside the shield) with tall blue within 40 px
    out := []
    for grp in ColumnGroups(cols, c => c.w >= 25 && !(sR && c.x >= sL - 10 && c.x <= sR + 10)) {
        blue := false
        j := Max(1, grp.i - 20)
        while j <= Min(cols.Length, grp.j + 20) && !blue
            blue := cols[j++].b >= 25
        top := 9999, bot := 0
        loop grp.j - grp.i + 1
            top := Min(top, cols[grp.i + A_Index - 1].top), bot := Max(bot, cols[grp.i + A_Index - 1].bot)
        if blue && grp.r - grp.l >= 4 && bot - top >= 50
            out.Push({l: grp.l, r: grp.r, c: (grp.l + grp.r) / 2, top: top, bot: bot})
    }
    return out
}
; runs of neighbouring columns (2 px apart, gaps up to 6 px) that pass test → [{i, j, l, r}]
ColumnGroups(cols, test) {
    groups := []
    cur := 0
    for i, c in cols {
        if !test(c)
            continue
        if cur && c.x - cur.r <= 6
            cur.r := c.x, cur.j := i
        else
            groups.Push(cur := {i: i, j: i, l: c.x, r: c.x})
    }
    return groups
}

; --- BARRAGE! and the track bar (Stonefall, Wheel Roll, Echoes, Grate Shower…) ---
; One row through the bar: zones = light-blue/white boxes, cursor = a bar sliding along it (orange
; on BARRAGE! panels, red with a white marker on INCOMING! / HEAVY ATTACK! track bars; it can come
; from either side, at any speed). Space as the cursor reaches each zone's white middle.
RunBarrage(ty) => RunCursorBar(ty, "barrage")
RunCursorBar(ty, mode, adj := 0, atkTxt := "") {
    track := mode = "track"
    X0 := track ? 440 : 400, W := track ? 1040 : 1030
    BAR_Y := track ? 200 : 266                          ; bar row = top line + BAR_Y
    panelLine := track ? "incoming" : "barrage"
    cap := CapOpen(X0, ty, W, BAR_Y + 5)
    row := cap.bits + BAR_Y * cap.stride
    DllCall("winmm\timeBeginPeriod", "uint", 1)
    zones := []
    loop 10 {                                           ; zones (they can take a frame or two to draw)
        CapGrab(cap)
        zones := BarrageZones(row, W)
        if zones.Length
            break
        Sleep(20)
    }
    zoneTxt := ""
    for z in zones
        zoneTxt .= (zoneTxt = "" ? "" : ", ") (z.c + X0)
    presses := 0, releaseAt := 0, closedSince := 0, frameMs := 17.0, lastFrameT := 0
    pos := 0, lastPos := 0, lastT := 0, moving := false, aPos := 0, aT := 0, v := 0
    notes := []
    start := NowMs()
    if !zones.Length {
        Log("  dodge: couldn't find the zones on this " (track ? "track bar" : "BARRAGE panel"))
        Screenshot("dodge-unknown")
    }
    while zones.Length && NowMs() - start < 15000 {
        changed := CapGrab(cap)
        now := NowMs()
        if releaseAt && now >= releaseAt {
            Send("{Space up}")
            releaseAt := 0
        }
        if LineKind(NumGet(cap.bits, 3 * cap.stride + 30 * 4, "UInt")) = panelLine     ; panel's top line still there?
            || LineKind(NumGet(cap.bits, 3 * cap.stride + (W - 30) * 4, "UInt")) = panelLine
            closedSince := 0
        else if !closedSince
            closedSince := now
        else if now - closedSince > 400                 ; (the border flashes when a strike lands)
            break
        if !changed {
            Sleep(-1)
            continue
        }
        if lastFrameT
            frameMs := frameMs * 0.8 + Min(now - lastFrameT, 80) * 0.2
        lastFrameT := now
        ; the cursor: an orange (barrage) or red (track bar) run 4-30 px wide
        pos := 0, run := 0
        loop W {
            c := NumGet(row, (A_Index - 1) * 4, "UInt")
            r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
            if track ? r > 170 && g < 110 && b < 110 : r > 190 && g >= 90 && g < 170 && b < 110
                run++
            else {
                if run >= 4 && run <= 30 {
                    pos := A_Index - 1 - run / 2
                    break
                }
                run := 0
            }
        }
        if !pos {
            Sleep(-1)
            continue
        }
        if lastPos && Abs(pos - lastPos) > 300 {             ; restarted
            moving := false
            if track                                    ; a new pass along the track bar: zones count again
                for z in zones
                    z.done := false
        }
        else if lastPos && !moving && Abs(pos - lastPos) > 2
            moving := true, aPos := lastPos, aT := lastT
        if moving && now - aT > 50
            v := (pos - aPos) / (now - aT)
        lastPos := pos, lastT := now
        if !moving || now - aT <= 50 || Abs(v) < 0.1 || Abs(v) > 8
            continue
        nxt := 0                                        ; next zone ahead of the cursor
        for z in zones
            if !z.done && (z.c - pos) * (v > 0 ? 1 : -1) > -15 && (!nxt || Abs(z.c - pos) < Abs(nxt.c - pos))
                nxt := z
        if !nxt
            continue
        eta := (nxt.c - pos + (v > 0 ? DODGE_OFFSET : -DODGE_OFFSET)) / v - DODGE_LEAD_MS + adj
        if eta <= frameMs * 0.75 {
            due := now + Max(eta, 0)
            while NowMs() < due
                continue
            Send("{Space down}")
            releaseAt := NowMs() + 45
            presses++
            nxt.done := true
            notes.Push("Space with the cursor at x=" Round(pos + X0) " (" Round(pos - nxt.c) " px from the zone center "
                . Round(nxt.c + X0) ", " Round(Abs(v) * 1000) " px/s, waited " Round(Max(eta, 0)) " ms)")
        }
        Sleep(-1)
    }
    if releaseAt
        Send("{Space up}")
    DllCall("winmm\timeEndPeriod", "uint", 1)
    CapClose(cap)
    if zones.Length
        Log("  " (track ? "dodge (track bar)" : "barrage") ": pressed Space " presses "x for " zones.Length " zone(s) at x=" zoneTxt atkTxt)
    for n in notes
        Log("    " n)
    return presses
}

; light-blue / white boxes on the bar row → [{l, r, c (center of the white part), done}]
; The cursor (red/orange with a dark outline, < 30 px) can sit on a zone when the panel opens: a
; gap with cursor colour in it, zone on both sides, is part of that zone, not a split into two
BarrageZones(row, W) {
    zones := []
    l := -1, wl := -1, wr := -1, lz := -1, gapCur := false
    push() {
        if lz - l >= 29 && lz - l <= 319
            zones.Push({l: l, r: lz, c: wl >= 0 ? (wl + wr) / 2 : (l + lz) / 2, done: false})
        l := -1, wl := -1, wr := -1
    }
    loop W + 1 {
        x := A_Index - 1
        c := x < W ? NumGet(row, x * 4, "UInt") : 0
        r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255
        if x < W && b > 200 && g > 170 && r > 110 {
            if l >= 0 && x - lz > 1 && !gapCur          ; a plain gap: that was a separate zone
                push()
            if l < 0
                l := x
            lz := x, gapCur := false
            if r > 225 && g > 225 && b > 225 {
                if wl < 0
                    wl := x
                wr := x
            }
        } else if l >= 0 {
            if x < W && x - lz <= 30 {                  ; maybe the cursor: wait for the zone to go on
                gapCur := gapCur || r > 170 && g < 170 && b < 110
                continue
            }
            push()
        }
    }
    return zones
}

; Ctrl+F9 / Shift+F9: try the Thrust Combo timing on your turn
AttackTest(auto) {
    global Busy
    fail(why) {                                         ; say why it didn't start: log + low beep + tooltip
        Log("ATTACK TEST didn't start: " why)
        SoundBeep(400, 250)
        Status("Attack test: " why, 4000)
    }
    if Busy
        return fail("the helper is busy with another screen — try again in a second")
    if !WinActive(WINDOW)
        return fail("Roblox isn't the active window")
    SoundBeep(1500, 60)                                 ; heard the hotkey
    Busy := true
    try {
        if !IsComboOpen() {
            if !IsMyTurn()
                return fail("not your turn (the ATTACK / SKILLS menu has to be showing)")
            if SkillsOpen() && !CloseSkills()
                return fail("couldn't close the SKILLS list")
            if !SelectMenuRow(1)
                return fail("couldn't find the menu cursor / move it to ATTACK (cursor row seen: " MenuRow() ")")
            if !StartAttack()
                return fail("the Thrust Combo didn't open after ATTACK")
        }
        Log(auto ? "ATTACK TEST (auto timing, lead " ATTACK_LEAD_MS " ms)" : "ATTACK RECORD (you press Space)")
        if !auto
            Status("Your turn to time it — press Space when each mark is in the light part of the bar", 3000)
        s := RunCombo(auto, true)
        Status(s "`nDetails in PathHelper.log, timing picture in the screenshots folder", 8000)
    } finally Busy := false
}

; Saves the recorded timing picture (32-bit rows in buf) as a PNG in .\screenshots
SaveFilm(buf, w, h, tag) {
    try {
        GdipStart()
        dir := A_ScriptDir "\screenshots"
        DirCreate(dir)
        bmp := 0
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w, "int", h, "int", w * 4, "int", 0x22009, "ptr", buf, "ptr*", &bmp)
        clsid := Buffer(16)
        DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
        file := dir "\" FormatTime(, "yyyy-MM-dd_HH-mm-ss") "_" tag ".png"
        DllCall("gdiplus\GdipSaveImageToFile", "ptr", bmp, "wstr", file, "ptr", clsid, "ptr", 0)
        DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
        SplitPath(file, &fname)
        Log("  timing picture saved: " fname)
    }
}

GdipStart() {
    static token := 0
    if token
        return
    DllCall("LoadLibrary", "str", "gdiplus", "ptr")
    si := Buffer(24, 0)
    NumPut("UInt", 1, si)
    DllCall("gdiplus\GdiplusStartup", "ptr*", &token, "ptr", si, "ptr", 0)
}

; High-resolution clock in ms
NowMs() {
    static f := 0
    if !f
        DllCall("QueryPerformanceFrequency", "int64*", &f)
    DllCall("QueryPerformanceCounter", "int64*", &c := 0)
    return c * 1000 / f
}

; ===================== YOUR HP =====================
; Your HP bar is on the small name plate over your character (it sits in a different spot in boss
; fights). It's 128 px wide and changes color as HP drops (green, then yellow at about half, ...),
; but always has the same shading: a light band, the main color, and a darker bottom band. That
; shading is what's searched for (the EN / ET bars under it have no dark bottom band).
; HP ≈ filled part × MY_MAX_HP. The "1220/1823" text covers the middle of the bar, but the fill
; still shows between its letters. Returns -1 if the bar can't be seen.
MyHp(&how := "", &pct := 0) {
    global HpBar
    static X0 := 300, Y0 := 200, CW := 800, CH := 500
    how := ""
    cap := CapOpen(X0, Y0, CW, CH)
    CapGrab(cap)
    bits := cap.bits, stride := cap.stride
    pix(x, y) => NumGet(bits, y * stride + x * 4, "UInt") & 0xFFFFFF
    lum(c) => (c >> 16 & 255) + (c >> 8 & 255) + (c & 255)
    ; a real color (not white / grey / dark / the dim purple of sprites behind)
    isColor(c) => (hi := Max(c >> 16 & 255, c >> 8 & 255, c & 255)) > 110 && hi - Min(c >> 16 & 255, c >> 8 & 255, c & 255) > 60
    isDark(c) => (c >> 16 & 255) < 40 && (c >> 8 & 255) < 40 && (c & 255) < 56
    topCh(c) => (r := c >> 16 & 255, g := c >> 8 & 255, b := c & 255, r >= g && r >= b ? 1 : g >= b ? 2 : 3)
    ; light / main / dark shading of the bar at (x, y) = first light row; dark band 6 or 7 rows down
    isBar(x, y) {
        lc := pix(x, y)
        if lum(lc) < 450 || !isColor(lc)
            return 0
        mc := pix(x, y + 4)
        if !isColor(mc) || lum(lc) - lum(mc) < 40 || !isDark(pix(x, y - 2))
            return 0
        for ibDy in [7, 6] {
            dc := pix(x, y + ibDy)
            if isColor(dc) && lum(mc) - lum(dc) > 60 && topCh(dc) = topCh(mc)
                return {l: lc, m: mc, d: dc}
        }
        return 0
    }
    ; columns that have the bar's own colors in them
    fillAt(x, top, cols) {
        loop 10 {
            faC := pix(x, top + A_Index - 1)
            if ColorNear(faC, cols.l, 40) || ColorNear(faC, cols.m, 40) || ColorNear(faC, cols.d, 40)
                return true
        }
        return false
    }
    anyColor(x, top, cols := 0) {
        loop 8
            if isColor(pix(x, top + A_Index))
                return true
        return false
    }
    ; filled part of the bar at (bx, top): last column with fill in it
    fillFrac(bx, top, test, cols) {
        ffW := barWidth(bx, top)
        ffLast := bx
        loop ffW - 1 {
            ffX := bx + A_Index
            if ffX < CW && test(ffX, top, cols)
                ffLast := ffX
        }
        return Min((ffLast - bx + 1) / ffW, 1)
    }
    ; the bar's dark frame: left of it, above it and under it (the "!" badge etc. have none).
    ; Sprites can cover a bit of it, so most of the samples are enough.
    framed(bx, top) {
        if bx < 3 || bx + 100 >= CW || top < 2 || top + 12 >= CH
            return false
        if !isDark(pix(bx - 1, top + 5)) && !isDark(pix(bx - 2, top + 5))
            return false
        frN := 0
        for frDx in [10, 30, 50, 70, 90]
            frN += isDark(pix(bx + frDx, top - 1)) + (isDark(pix(bx + frDx, top + 10)) || isDark(pix(bx + frDx, top + 11)))
        return frN >= 8
    }
    ; your plate has the blue EN bar (filled or empty segments) right under the HP bar; foe plates
    ; have the same red/green HP bar but nothing blue under it
    ; (nested functions share the outer function's variables by name: their own names are unique)
    hasEn(bx, top) {
        enN := 0
        loop 11 {
            enY := top + 12 + A_Index
            if enY >= CH
                break
            for enDx in [2, 6, 40, 80] {
                enC := pix(Min(bx + enDx, CW - 1), enY)
                enN += (enC & 255) >= 0x40 && (enC & 255) > (enC >> 16 & 255) + 30
            }
        }
        return enN >= 12
    }
    ; bar width (it's smaller in some fights): the dark frame line over the bar ends just past it
    barWidth(bx, top) {
        bwX := bx + 40
        while bwX < CW - 1 && bwX < bx + 150 && lum(pix(bwX, top - 1)) < 60
            bwX++
        bwW := bwX - bx - 1
        return bwW >= 100 && bwW <= 140 ? bwW : 128
    }
    bx := -1, top := -1, cols := 0
    y := 2
    while bx < 0 && y < CH - 12 {
        x := 0
        while x < CW - 8 {
            if (cols := isBar(x, y)) {
                lx := x
                while lx > 0 && fillAt(lx - 1, y - 1, cols)   ; left end of the fill = left end of the bar
                    lx--
                if framed(lx, y - 1) && hasEn(lx, y - 1) {
                    top := y - 1, bx := lx
                    break
                }
            }
            x += 3
        }
        y++
    }
    hp := -1
    if bx >= 0 {
        HpBar := {x: bx, y: top}
        frac := fillFrac(bx, top, fillAt, cols)
        hp := Round(frac * MY_MAX_HP)
        how := " (" Round(frac * 100) "% of the bar" (topCh(cols.m) = 2 ? "" : ", bar not green") ")"
    } else if HpBar && framed(HpBar.x, HpBar.y) && hasEn(HpBar.x, HpBar.y) {
        ; the bar's frame is still where it was earlier this fight but its shading isn't found:
        ; (nearly) empty
        frac := anyColor(HpBar.x, HpBar.y) ? fillFrac(HpBar.x, HpBar.y, anyColor, 0) : 0
        hp := Round(frac * MY_MAX_HP)
        how := " (" Round(frac * 100) "% of the bar — nearly empty?)"
    }
    pct := hp >= 0 ? Round(frac * 100) : -1
    if hp >= 0 && MY_MAX_HP <= 0                        ; max HP unknown: only the % means anything
        how := RegExReplace(how, "\d+% of the bar,? ?", ""), how := how = " ()" ? "" : how
    CapClose(cap)
    return hp
}

; ===================== TARGETING =====================
; Enter on ATTACK (cursor already on it). If a target has to be chosen first, aims at the foe
; with the most HP and confirms. True once the Thrust Combo is open.
StartAttack() {
    foes := Near(1650, 795, C_RED) ? ReadFoes().Length : 0
    Tap("Enter")
    if foes = 1                                         ; one enemy: no target to choose
        return WaitFor(IsComboOpen, 2500)
    if WaitFor(IsComboOpen, 500)
        return true
    if !IsMyTurn() && !TargetRow()
        return WaitFor(IsComboOpen, 1500)
    PickTarget()
    if !IsComboOpen()
        Tap("Enter")                                    ; confirm the target
    return WaitFor(IsComboOpen, 2000)
}

; Moves the red target arrow to the foe with the most HP (only when there's more than one).
; If the arrow doesn't move (no target choice on screen) the key is undone.
PickTarget() {
    if !TARGET_MOST_HP || !Near(1650, 795, C_RED)      ; FOES tab not showing
        return false
    hp := ReadFoes()
    if hp.Length < 2
        return false
    best := 1
    list := ""
    for i, v in hp {
        list .= (i > 1 ? ", " : "") v
        if v > hp[best]
            best := i
    }
    keys := StrSplit(TARGET_KEYS, ",", " ")
    loop 6 {
        cur := TargetRow()
        if !cur
            return false
        if cur = best {
            if A_Index > 1
                Log("  target: foe " best " of " hp.Length " (HP " list ")")
            return true
        }
        k := cur < best ? 1 : 2
        Tap(keys[k])
        Sleep(KEY_DELAY + 30)
        if TargetRow() = cur {                          ; arrow didn't move: not choosing a target
            Tap(keys[3 - k])
            Sleep(KEY_DELAY)
            return false
        }
    }
    return false
}

FoeRowY(i) => 848 + 56 * (i - 1)                       ; foe name rows in the FOES list

; Row (1-4) the red target arrow is on, 0 = none
TargetRow() {
    loop 4
        if Near(1460, FoeRowY(A_Index), C_RED, 1)
            return A_Index
    return 0
}

; Current HP of every foe in the FOES list, top to bottom. Reads the "53/53" numbers; if any
; can't be read, falls back to the length of the red HP bars for all of them.
ReadFoes() {
    hp := [], bars := [], ok := true
    loop 4 {
        y := FoeRowY(A_Index)
        v := ReadHpText(1740, y + 14, 150, 22)
        if v = "" {
            if !Near(1460, y, C_RED, 1) && !Box(1480, y + 18, 1720, y + 30, C_RED) && !Box(1740, y + 14, 1890, y + 34, C_WHITE)
                break                                   ; no foe in this row
            ok := false
        }
        hp.Push(v = "" ? -1 : v)
        px := ReadPixels(1478, y + 24, 244, 1)
        n := 0
        for c in px
            if ColorNear(c, C_RED, 30)
                n++
        bars.Push(n)
    }
    return ok ? hp : bars
}

; Reads "12345/12345" (or "12.3K/…") in the given box and returns the number before the "/",
; or "" if it can't be read.
ReadHpText(x0, y0, w, h) {
    static T := Map(
        "0", "0011100|0111110|1100011|1100011|1100111|1101011|1110011|1100011|1100011|0111110|0011100",
        "1", "00000|00111|11111|00011|00011|00011|00011|00011|00011|00011|00011",
        "2", "00111100|01111110|11000110|00000110|00000110|00001100|00011000|00111000|01110000|11111111|11111111",
        "3", "00111110|01111111|01100011|00000011|00011110|00011110|00000111|00000011|01100011|01111111|00111100",
        "4", "00000110|00001110|00011110|00011110|00110110|01100110|01100110|11111111|11111111|00000110|00000110",
        "5", "0111111|0111110|1100000|1100000|1111110|1111111|0000011|0000011|1100011|1111111|0111100",
        "6", "0001100|0111100|0110000|1100000|1111110|1111111|1100011|1100011|1100011|0111110|0011100",
        "7", "11111111|11111111|00000110|00000110|00001100|00001100|00011100|00011000|00111000|00110000|01110000",
        "8", "0111110|1111111|1100011|1100011|0111110|0111110|1110111|1100011|1100011|1111111|0111110",
        "9", "0011100|0111110|1100011|1100011|1100011|1110011|0111111|0011011|0000110|0011110|0011000",
        "/", "000110|000110|000110|001100|001100|001100|011000|011000|011000|110000|110000",
        ".", "000|000|000|000|000|000|000|000|010|111|110",
        "K", "11000111|11000110|11001100|11011100|11111000|11111000|11111100|11001100|11001110|11000110|11000011")
    static TB := 0
    if !TB {                                            ; templates as arrays of row strings
        TB := Map()
        for ch, s in T
            TB[ch] := StrSplit(s, "|")
    }
    px := ReadPixels(x0, y0, w, h)
    lum(x, y) => (c := px[y * w + x + 1], ((c >> 16 & 255) + (c >> 8 & 255) + (c & 255)) // 3)
    top := -1
    loop h {
        y := A_Index - 1
        loop w
            if lum(A_Index - 1, y) > 150 {
                top := y
                break
            }
        if top >= 0
            break
    }
    if top < 0 || top + 10 >= h
        return ""
    on := []
    loop w {
        x := A_Index - 1, v := false
        loop 11
            if lum(x, top + A_Index - 1) > 90 {
                v := true
                break
            }
        on.Push(v)
    }
    text := ""
    x := 0
    while x < w {
        if !on[x + 1] {
            x++
            continue
        }
        s := x
        while x < w && on[x + 1]
            x++
        gw := x - s
        best := "", bestScore := 999
        for ch, rows in TB {
            tw := StrLen(rows[1])
            score := Abs(tw - gw) * 4
            loop 11 {
                r := rows[A_Index], yy := top + A_Index - 1
                loop Max(tw, gw) {
                    i := A_Index
                    a := i <= tw ? SubStr(r, i, 1) = "1" : false
                    b := i <= gw ? lum(s + i - 1, yy) > 120 : false
                    if a != b
                        score++
                }
            }
            if score < bestScore
                best := ch, bestScore := score
        }
        if bestScore > 22                               ; not one of our characters
            return ""
        if best = "/"
            break
        text .= best
    }
    if !RegExMatch(text, "^(\d+(?:\.\d+)?)(K?)$", &m)
        return ""
    return Round(m[1] * (m[2] = "K" ? 1000 : 1))
}

; Colors (0xRRGGBB) of a w×h box of the game window, row by row, in one screen grab
ReadPixels(x, y, w, h) {
    WinGetClientPos(&wx, &wy, , , WINDOW)
    hdc := DllCall("GetDC", "ptr", 0, "ptr")
    cdc := DllCall("CreateCompatibleDC", "ptr", hdc, "ptr")
    bi := Buffer(40, 0)
    NumPut("UInt", 40, "Int", w, "Int", -h, "UShort", 1, "UShort", 32, bi)
    pBits := 0
    hbm := DllCall("CreateDIBSection", "ptr", cdc, "ptr", bi, "uint", 0, "ptr*", &pBits, "ptr", 0, "uint", 0, "ptr")
    old := DllCall("SelectObject", "ptr", cdc, "ptr", hbm, "ptr")
    DllCall("BitBlt", "ptr", cdc, "int", 0, "int", 0, "int", w, "int", h, "ptr", hdc, "int", wx + x, "int", wy + y, "uint", 0x00CC0020)
    px := []
    px.Capacity := w * h
    loop w * h
        px.Push(NumGet(pBits, (A_Index - 1) * 4, "UInt") & 0xFFFFFF)
    DllCall("SelectObject", "ptr", cdc, "ptr", old)
    DllCall("DeleteObject", "ptr", hbm)
    DllCall("DeleteDC", "ptr", cdc)
    DllCall("ReleaseDC", "ptr", 0, "ptr", hdc)
    return px
}

ColorNear(c, ref, tol) => Abs((c >> 16 & 255) - (ref >> 16 & 255)) <= tol
    && Abs((c >> 8 & 255) - (ref >> 8 & 255)) <= tol && Abs((c & 255) - (ref & 255)) <= tol

; ===================== SCREEN DETECTION =====================
IsComboOpen() => (MY_CLASS = "mage" ? SigilTop() : ComboTop()) > 0

; ComboTop once the panel has stopped sliding in (two reads 40 ms apart agree); within 12 px
; of the normal spot counts as the normal spot
ComboSettledTop() {
    last := ComboTop()
    loop 8 {
        Sleep(40)
        y := ComboTop()
        if y && y = last
            break
        last := y
    }
    return !last ? 0 : Abs(last - 68) <= 12 ? 68 : last
}

; y of the THRUST COMBO panel's cyan top line (68 in normal fights; lower in boss fights, under
; the boss HP bar), 0 = not open
ComboTop() {
    for i, c in ReadPixels(960, 50, 1, 160) {
        if !ColorNear(c, C_COMBO, TOL)
            continue
        y := 50 + i - 1
        if Near(600, y, C_COMBO) && Near(1300, y, C_COMBO)
            return y
    }
    return 0
}
; CONTINUE on the small popups (ELITE DEFEATED, "…CLEARED!", BACK INTO THE FRAY!). Your own VICTORY! screen
; has its CONTINUE lower down (below y=680), so it's left for you.
FindPopupContinue(&cy) {
    for c in [C_GOLD, C_GOLDHV] {
        if FindSolidIn(c, 850, 560, 1070, 680, &x, &cy)
            return true
    }
    return false
}
IsPathChoice()  => Near(1097, 150, C_BANNER) && Near(900, 135, C_BANNER)
    || Near(1097, 170, C_BANNER) && Near(900, 155, C_BANNER)     ; Torment: 20 px lower (modifier line above it)
; green bar on the REPLAY LAND card: x 607-614 normally, x 617-624 while the mouse hovers the card
IsLandCleared() => Near(1097, 150, C_BANNER) && Box(605, 548, 626, 552, C_REPLAY) && Box(605, 598, 626, 602, C_REPLAY)
InBattle()      => Near(22, 900, C_FRAME)
IsMyTurn()      => Near(22, 900, C_FRAME) && Box(60, 840, 140, 858, C_WHITE)   ; battle menu with white ATTACK
; skills list open: gold outline of the "< BACK" button (top and bottom edge) + list frame
SkillsOpen()    => Box(225, 781, 300, 785, C_GOLD) && Box(225, 817, 300, 821, C_GOLD) && Near(345, 600, C_FRAME)
; boss chest: dark "CLICK TO OPEN!" label with gold text, boss bar at the top
; boss HP bar at the top: white skulls on both sides of the name + bright gold frame line
; (the old dark-purple check matched the night sky in some lands)
IsBossBar() => Near(826, 22, C_SKULL) && Near(1153, 22, C_SKULL)
    && Near(600, 40, C_BOSSGOLD) && Near(1300, 40, C_BOSSGOLD)
IsChest() => Box(1166, 314, 1180, 328, C_CHESTL) && Box(1382, 334, 1396, 348, C_CHESTL)
    && Box(1225, 322, 1340, 342, C_GOLD) && IsBossBar() && !InBattle()   ; (some bosses wear gold armor there)
; dark banner with gold lines above and below it at the top of the screen
IsVictoryBanner() => Near(600, 200, C_VICBG) && Near(1330, 200, C_VICBG)
    && Near(700, 159, C_GOLD) && Near(1200, 159, C_GOLD) && Near(700, 235, C_GOLD) && Near(1200, 235, C_GOLD)

FindEventButton(&x, &y, &enabled := 0) {
    for c in [C_GOLD, C_DIMBTN] {
        if FindSolidIn(c, 1285, 400, 1495, 1000, &x, &y) {
            enabled := (c = C_GOLD)
            return true
        }
    }
    return false
}

; Finds a solid, full-width (~200px) button of color c inside the given area
FindSolidIn(c, x1, y1, x2, y2, &x, &y) {
    x := 0, y := 0
    top := y1
    while top < y2 {
        try found := PixelSearch(&x, &y, x1, top, x2, y2, c, TOL)
        catch
            found := false
        if !found
            return false
        if Near(x + 10, y + 15, c, 1) && Near(x + 190, y + 15, c, 1)
            return true
        top := y + 25                                   ; not it (shop BUY button / thin line): jump past it
    }
    return false
}

; Option boxes (TRAIN, WALK AWAY, SHARPEN UP…) have a tall bright bar on their left edge
FindEventChoice(btnY, &cy) {
    bars := []
    run := 0
    col := ReadColumn(700, 280, btnY)                   ; one screen grab instead of one per pixel
    for c in col {
        y := 279 + A_Index
        if y < btnY && Max((c >> 16) & 0xFF, (c >> 8) & 0xFF, c & 0xFF) >= 0xC0 {
            run++
        } else {
            if run >= 40
                bars.Push(y - run + 31)
            run := 0
        }
    }
    if !bars.Length
        return false
    cy := EVENT_OPTION = "first" || FarmAltar ? bars[1] : bars[bars.Length]
    return true
}

; Finds each path card by its red DANGER stars; returns [{y, stars, boss}, ...]
GetPaths() {
    paths := []
    y := 380
    while y < 950 {
        try found := PixelSearch(&fx, &fy, 1465, y, 1473, 950, C_STAR, TOL)
        catch
            found := false
        if !found
            break
        stars := 0
        loop 5 {
            sx := 1469 + 20 * (A_Index - 1)
            if Box(sx - 4, fy, sx + 4, fy + 12, C_STAR)
                stars++
        }
        reward := 0
        loop 5 {
            sx := 1469 + 20 * (A_Index - 1)
            if Box(sx - 4, fy + 22, sx + 4, fy + 34, C_RSTAR)
                reward++
        }
        ; boss card: red title (THE ANCIENT SENTINEL…) or red border. Normal cards have gold /
        ; blue / orange ones. (5 DANGER stars alone doesn't mean boss: normal paths can have 5 too)
        paths.Push({y: fy, stars: stars, reward: reward, elite: IsElitePath(fy)
            , boss: Box(884, fy - 12, 1100, fy + 4, C_BOSS) || Box(604, fy + 10, 616, fy + 40, C_BOSS)})
        y := fy + 60
    }
    return paths
}

; MINI-BOSS / champion card: its subtitle (under the title) ends in "ELITE BATTLE" where normal cards
; end in "THEN A BATTLE". So the word before BATTLE is long ("ELITE"), not the single letter "A".
IsElitePath(fy) {
    words := SubtitleWords(fy)
    return words.Length >= 3 && words[words.Length] >= 25 && words[words.Length - 1] >= 12
}
; Torment valor paths, by the subtitle's first words (5 letters ≈ 30 px, the dash ≈ 4 px):
; "SCOUT - …" = 5-letter word, dash; "BLOOD ALTAR - …" = two 5-letter words, dash.
; shortcut: any other 5-letter path type would read as Scout; check the log if a wrong path gets picked
ValorKind(fy) {
    w := SubtitleWords(fy)
    five(i) => w.Length >= i && w[i] >= 26 && w[i] <= 36
    dash(i) => w.Length >= i && w[i] <= 7
    return five(1) && dash(2) ? "scout" : five(1) && five(2) && dash(3) ? "altar" : ""
}
; Widths (px) of the ink runs in a path card's subtitle line (the gold one under the title).
; Rows fy+12…fy+31 hold it in normal and Torment cards (Torment draws it ~5 px lower).
SubtitleWords(fy) {
    static X0 := 880, W := 420, H := 20
    px := ReadPixels(X0, fy + 12, W, H)
    words := [], st := -1, last := 0, gap := 0
    loop W {
        col := A_Index - 1, ink := false
        loop H {
            c := px[(A_Index - 1) * W + col + 1]
            if Max(c >> 16 & 255, c >> 8 & 255, c & 255) > 140 {
                ink := true
                break
            }
        }
        if ink {
            if st < 0
                st := col
            last := col, gap := 0
        } else if st >= 0 && ++gap >= 5 {
            words.Push(last - st + 1), st := -1
        }
    }
    if st >= 0
        words.Push(last - st + 1)
    return words
}

; Returns 1 = a path was clicked, -1 = went home (torment farm), 0 = nothing done
PickPath() {
    global FarmAltar := false
    paths := GetPaths()
    best := 0
    if TORMENT_FARM
        return FarmPath(paths)
    if ELITE_FIRST {                                    ; an elite path wins over everything else
        for p in paths
            if p.elite && !p.boss && (!best || BetterPath(p, best))
                best := p
        if best {
            Log("path: ELITE (mini-boss / champion), reward " best.reward ", danger " best.stars)
            Status("Picked the ELITE path", 1500)
            ClickAt(1100, best.y + 20)
            return true
        }
    }
    for p in paths {
        if p.boss
            continue
        if !best || BetterPath(p, best)
            best := p
        if PATH_PICK = "top"
            break
    }
    if !best {
        if paths.Length && PICK_BOSS {
            global BossFight := true
            Log("path: BOSS")
            Status("BOSS path", 1500)
            ClickAt(1100, paths[1].y + 20)
            return true
        }
        return false                                    ; boss left for you, or no cards found yet
    }
    list := ""
    for p in paths
        list .= (list = "" ? "" : ", ") p.reward "/" p.stars
    Log("path: reward " best.reward ", danger " best.stars " (reward/danger of the " paths.Length " paths: " list ")")
    Status("Picked path: reward " best.reward ", danger " best.stars, 1500)
    ClickAt(1100, best.y + 20)
    return true
}

; ===================== TORMENT FARM =====================
; Path screen in a Torment farm run: home at the boss card or at low HP; else Scout, then Blood Altar
; (only with HP over 45%: offering costs 20%), else the fewest DANGER stars.
FarmPath(paths) {
    if !paths.Length
        return 0
    hp := PartyHpPct()
    allBoss := true
    for p in paths
        allBoss := allBoss && p.boss
    if allBoss || hp >= 0 && hp <= 25
        return GoHome(allBoss ? "boss next" : "HP " hp "%")
    pick := 0, why := ""
    for want in ["scout", "altar"] {
        for p in paths
            if !p.boss && !pick && (want = "scout" || hp < 0 || hp > 45) && ValorKind(p.y) = want
                pick := p, why := want = "scout" ? "SCOUT (valor)" : "BLOOD ALTAR (valor)"
    }
    if !pick {
        for p in paths
            if !p.boss && (!pick || p.stars < pick.stars)
                pick := p
        why := "fewest danger stars"
    }
    global FarmAltar := InStr(why, "ALTAR") > 0
    Log("path: " why ", danger " pick.stars (hp >= 0 ? " (HP " hp "%)" : ""))
    Status("Torment farm: " why, 1500)
    ClickAt(1100, pick.y + 20)
    return 1
}

; RETURN HOME (bottom left) twice; the RETURNED HOME box is handled by TormentNav.
; The run ends here: its valor (top right) is added up and the stats card goes to Discord.
GoHome(why) {
    v := ReadRunValor()
    if v < 0 {
        Log("torment farm: couldn't read this run's valor (top right) — counted 0")
        Screenshot("valor-unreadable")
        v := 0
    }
    Stats["Runs"]++, Stats["Valor"] += v
    Log("torment run " Stats["Runs"] ": +" v " valor (total " Stats["Valor"] ", " ValorRate() ")")
    DiscordStats("Torment run #" Stats["Runs"] ": +" v " valor", 0xB46EFF)
    Log("torment farm: " why " — RETURN HOME")
    Status("Torment farm: " why " — going home", 1500)
    ClickAt(142, 1045)
    Sleep(150)
    ClickAt(142, 1045)
    Park()
    Sleep(800)
    return -1
}

ValorRate() {
    hours := (OnTime + (On && !Paused ? A_TickCount - OnSince : 0)) / 3600000
    return hours >= 0.05 ? Round(Stats["Valor"] / hours) " valor/h" : "— valor/h"
}

; This run's valor: the "+N" next to the pink gem at the top right of the path screen. -1 = can't read.
; Digits are matched against the game's own font (from its castle counters / this counter). The 7
; has never been seen: a digit that matches nothing else but has a full top bar and a thin bottom is 7.
ReadRunValor() {
    static X0 := 1862, W := 56, Y0 := 72, H := 20
    static T := [["+", "000000|001000|001000|001000|111111|111110|001000|001000|000000"]
        , ["0", "011100|110110|100010|100111|111111|110011|100010|110110|011100"]
        , ["0", "01110|11011|10001|10011|10111|11001|10001|11011|01110"]
        , ["0", "001110|011011|110011|110011|110111|110011|110011|011011|001110"]
        , ["1", "0011|1111|0011|0011|0011|0011|0011|0011|0011"]
        , ["2", "011100|110110|100010|000010|000110|001100|011000|110000|111111"]
        , ["2", "0011100|0110110|1100010|0000110|0000100|0001100|0011000|0110000|1111111"]
        , ["3", "011100|110110|000011|000010|001110|000010|000011|110011|011100"]
        , ["3", "001110|011011|000001|000011|001110|000011|000001|110011|001110"]
        , ["4", "0001100|0001100|0011100|0010100|0100100|1100110|1111111|0000110|0000100"]
        , ["5", "11111|11000|10000|11110|10011|00001|10001|11011|01110"]
        , ["6", "001100|011000|110000|111110|110110|100011|100010|110110|011100"]
        , ["6", "000110|011100|010000|111110|110011|110011|110011|010011|001110"]
        , ["8", "001110|011011|010011|010011|011110|010011|110001|011011|001110"]
        , ["9", "011100|110110|110011|110011|110011|011111|000010|000110|011000"]]
    px := ReadPixels(X0, Y0, W, H)
    lines := [], top := 0, bot := 0                     ; the area as rows of "0"/"1" (1 = bright ink)
    loop H {
        y := A_Index - 1, s := ""
        loop W {
            c := px[y * W + A_Index]
            s .= Max(c >> 16 & 255, c >> 8 & 255, c & 255) > 150 ? "1" : "0"
        }
        lines.Push(s)
        if InStr(s, "1")
            top := top ? top : A_Index, bot := A_Index
    }
    if !top || bot - top + 1 < 8
        return -1
    top := bot - 8                                      ; the 9 digit rows (the "+" sits a row lower)
    band := []
    loop 9
        band.Push(lines[top + A_Index - 1])
    text := "", x := 1
    while x <= W {
        colInk := false
        for r in band
            colInk := colInk || SubStr(r, x, 1) = "1"
        if !colInk {
            x++
            continue
        }
        gx := x                                         ; (not x0: names ignore case, X0 is the area's x)
        loop {                                          ; to the end of this glyph (first empty column)
            x++
            more := false
            for r in band
                more := more || SubStr(r, x, 1) = "1"
        } until !more || x > W
        rows := []
        for r in band
            rows.Push(SubStr(r, gx, x - gx))
        best := "", bestS := 1.0
        for t in T {
            s := GlyphDiff(rows, StrSplit(t[2], "|"))
            if s < bestS
                bestS := s, best := t[1]
        }
        if bestS > 0.25 {                               ; nothing close: 7, or unreadable
            top1 := StrLen(StrReplace(rows[1], "0")), last := StrLen(StrReplace(rows[9], "0"))
            if !(top1 >= 4 && last <= 2)
                return -1
            best := "7"
        }
        text .= best
    }
    text := LTrim(text, "+")
    return RegExMatch(text, "^\d{1,4}$") ? Integer(text) : -1
}
; Share of pixels that differ between two glyphs (best of shifting one by a column either way)
GlyphDiff(a, b) {
    if Abs(StrLen(a[1]) - StrLen(b[1])) > 1
        return 1.0
    best := 1.0
    for off in [-1, 0, 1] {
        diff := 0, n := 0
        loop 9 {
            ra := a[A_Index], rb := b[A_Index]
            loop Max(StrLen(ra), StrLen(rb)) + 1 {
                i := A_Index
                pa := SubStr(ra, i, 1) = "1", ib := i - off
                pb := ib >= 1 && SubStr(rb, ib, 1) = "1"
                if pa || pb
                    n++, diff += pa != pb
            }
        }
        if n && diff / n < best
            best := diff / n
    }
    return best
}

; HP % from the bar in the PARTY panel (left side of the path screen); -1 = not seen.
; Fill is green (other colors when low); the lost part is dark red 3A1A1A.
PartyHpPct() {
    y0 := 0, fc := 0
    px := ReadPixels(82, 180, 16, 60)                   ; the bar's left end: one solid bright color
    loop 60 {
        r := A_Index - 1, c := px[r * 16 + 3]
        if Lum(c) >= 150 && px[r * 16 + 7] = c && px[r * 16 + 11] = c && px[r * 16 + 15] = c {
            y0 := 180 + r, fc := c
            break
        }
    }
    if !y0
        return -1
    fill := 0, lost := 0
    for c in ReadPixels(81, y0 + 1, 181, 1) {           ; (row above the "3211/3649" text)
        if ColorNear(c, 0x3A1A1A, 24)
            lost++
        else if ColorNear(c, fc, 30)
            fill++
    }
    return fill + lost >= 150 ? Round(fill * 100 / (fill + lost)) : -1
}

; Castle → SET OUT → CHOOSE A MODE → CLIMB SOLO → floor 1 → SET OUT!, and RETURN TO CASTLE after
; going home. True if it clicked something.
TormentNav() {
    if IsPathChoice() || InBattle()
        return false
    if FindSolidIn(C_GOLD, 850, 690, 1070, 760, &x, &y) {               ; RETURNED HOME box
        Log("torment farm: RETURN TO CASTLE")
        return FarmClick(960, 722, () => FindSolidIn(C_GOLD, 850, 690, 1070, 760, &x2, &y2))
    }
    if FindSolidIn(C_GOLD, 1690, 1025, 1905, 1075, &x, &y) {            ; castle: SET OUT > (bottom right)
        Log("torment farm: SET OUT")
        return FarmClick(1798, 1049, () => FindSolidIn(C_GOLD, 1690, 1025, 1905, 1075, &x2, &y2))
    }
    setOut() => Near(445, 442, C_GOLD) && Near(800, 442, 0x6EAAFF) && Near(1160, 442, 0xE2B4FF)  ; SET OUT box: JUST YOU / UP TO 4 / ENDGAME tags
    if setOut() {
        Log("torment farm: CHOOSE A MODE")
        return FarmClick(1318, 760, setOut)
    }
    modes() => Near(560, 799, C_GOLD) && Near(660, 799, C_GOLD) && Near(995, 799, C_GOLD)   ; CLIMB SOLO + START
    if modes() {
        Log("torment farm: CLIMB SOLO")
        return FarmClick(611, 799, modes)
    }
    tower() => Near(1240, 909, C_GOLD) && Near(1450, 909, C_GOLD)       ; TORMENT TOWER: SET OUT!
    if tower() {
        Log("torment farm: floor 1, SET OUT!")
        ClickAt(638, 864)                               ; floor 1 at the bottom of the tower
        Sleep(500)
        return FarmClick(1343, 909, tower)
    }
    return false
}
FarmClick(x, y, still) {
    MouseGetPos(&mx, &my)
    ClickAt(x, y)
    Park()
    WaitGone(still, 3000)
    MouseBack(mx, my)
    return true
}

; true if path p beats path b under PATH_PICK
BetterPath(p, b) {
    if PATH_PICK = "safest"
        return p.stars < b.stars
    if PATH_PICK = "best"                               ; most reward; same reward: least danger
        return p.reward > b.reward || p.reward = b.reward && p.stars < b.stars
    return false
}

ShowState() {
    if FindPopupContinue(&cy)
        msg := "Screen: popup with CONTINUE (cleared / back into the fray)"
    else if IsChest()
        msg := "Screen: boss chest (Space to open)"
    else if FindSpoilsContinue(&cy)
        msg := "Screen: spoils / rewards panel with CONTINUE"
    else if IsVictoryBanner()
        msg := "Screen: VICTORY! banner (Space until next screen)"
    else if IsLandCleared()
        msg := "Screen: land cleared (REPLAY LAND)"
    else if IsPathChoice() {
        msg := "Screen: CHOOSE YOUR PATH"
        for p in GetPaths()
            msg .= "`n  path at y=" p.y ": " p.stars " danger, " p.reward " reward" (p.boss ? " (BOSS)" : "") (p.elite ? " (ELITE)" : "")
    } else if !InBattle() && FindEventButton(&x, &y, &en)
        msg := "Screen: event (TO BATTLE " (en ? "ready" : "needs an option") ")"
    else
        msg := "Screen: nothing for me to do"
    if InBattle()
        msg .= "`nBattle: turn " Turns (HumanTurn ? " — YOUR fight (" HkText("HK_TAKE") " to give it back)" : "")
    WinGetClientPos(, , &w, &h, "A")
    msg .= "`nWindow: " w "x" h (WinActive(WINDOW) ? " (Roblox)" : " (not Roblox!)")
    msg .= "`nHelper is " (On ? "ON" : "OFF")
    msg .= "`n`n" StatsLine()
    Status(msg, 7000)
}

; ===================== STATS / LOG / SCREENSHOTS =====================
; Counts an event once (the same screen seen again within 5 s isn't counted twice)
Count(name) {
    if LastCount.Has(name) && (A_TickCount - LastCount[name]) < 5000
        return false
    LastCount[name] := A_TickCount
    Stats[name]++
    return true
}

StatsLine() {
    ms := OnTime + (On && !Paused ? A_TickCount - OnSince : 0)
    hours := ms / 3600000
    s := ms // 1000
    line := "Wins " Stats["Wins"] " · Clears " Stats["Clears"] " · Bosses " Stats["Bosses"]
        . " · Backup skill " Stats["Jumps"] " · Attacks " Stats["Attacks"] " · Dodges " Stats["Dodges"] " · Handed to you " Stats["Handovers"]
        . " · Recoveries " Stats["Recoveries"] (TORMENT_FARM ? " · Torment runs " Stats["Runs"] " · Valor " Stats["Valor"] " (" ValorRate() ")" : "")
        . "`nRunning " Format("{:d}h {:02d}m", s // 3600, Mod(s // 60, 60))
    if hours >= 0.05
        line .= Format("  ({:.1f} wins/h, {:.2f} clears/h)", Stats["Wins"] / hours, Stats["Clears"] / hours)
    return line
}

Log(msg) {
    try FileAppend(FormatTime(, "yyyy-MM-dd HH:mm:ss") "  " msg "`n", LOG_FILE, "UTF-8")
    GuiLog(FormatTime(, "HH:mm:ss") "  " msg)
    if DISCORD && DISCORD_ACTIONS && WEBHOOK != ""
        DiscordQueue.Push(FormatTime(, "HH:mm:ss") "  " Trim(msg))
}

; ===================== DISCORD =====================
; Every DISCORD_BATCH_SEC: send the queued action lines as one message, and the periodic stats card
DiscordFlush() {
    global LastStatsPost
    DiscordCheckErrors()
    if DiscordQueue.Length {
        text := ""
        while DiscordQueue.Length {
            line := DiscordQueue[1]
            if StrLen(text) + StrLen(line) > 1850 && text != ""
                break                                   ; Discord max 2000 chars; rest goes next batch
            text .= SubStr(line, 1, 1800) "`n"
            DiscordQueue.RemoveAt(1)
        }
        DiscordSend('{"content":' Json("``````" "`n" text "``````") '}')
    }
    if On && !Paused && DISCORD_STATS_MIN && (A_TickCount - LastStatsPost) > DISCORD_STATS_MIN * 60000
        DiscordStats("Stats update", 0x5865F2)
}

; Stats card (Discord embed)
DiscordStats(title, color) {
    global LastStatsPost
    url := LOOT_WEBHOOK != "" ? LOOT_WEBHOOK : WEBHOOK  ; stats go to the loot/stats channel
    if !DISCORD || url = ""
        return
    LastStatsPost := A_TickCount
    ms := OnTime + (On && !Paused ? A_TickCount - OnSince : 0)
    hours := ms / 3600000
    s := ms // 1000
    fields := ""
    for pair in [["Wins", "Wins"], ["Clears", "Land clears"], ["Bosses", "Bosses"], ["Jumps", "Backup skill used"], ["Attacks", "Attack fallbacks"], ["Dodges", "Dodges"]
               , ["Handovers", "Handed to you"], ["Recoveries", "Stall recoveries"]]
        fields .= '{"name":' Json(pair[2]) ',"value":' Json(String(Stats[pair[1]])) ',"inline":true},'
    fields .= '{"name":"Running","value":' Json(Format("{:d}h {:02d}m", s // 3600, Mod(s // 60, 60))) ',"inline":true},'
    rate := hours >= 0.05 ? Format("{:.1f} wins/h · {:.2f} clears/h", Stats["Wins"] / hours, Stats["Clears"] / hours) : "—"
    fields .= '{"name":"Rate","value":' Json(rate) ',"inline":true}'
    if TORMENT_FARM || Stats["Runs"]
        fields .= ',{"name":"Torment runs","value":' Json(String(Stats["Runs"])) ',"inline":true}'
            . ',{"name":"Valor earned","value":' Json(String(Stats["Valor"])) ',"inline":true}'
            . ',{"name":"Valor / hour","value":' Json(ValorRate()) ',"inline":true}'
    DiscordSend('{"embeds":[{"title":' Json(title) ',"color":' color ',"fields":[' fields ']'
        . ',"footer":{"text":"Pixel Lineage helper"},"timestamp":' Json(UtcNow()) '}]}', url)
}

; Boss loot: picture of the BOSS DEFEATED! panel + rarity count to the loot webhook; ping on a mythic.
; Rarity = color of each card's top border (mythic pink is the same shade as in your inventory).
PostLoot() {
    static RAR := [["Mythic", 0xFF5AD2, 0xFF5AD2], ["Legendary", 0xFFB032, 0xFFB032], ["Epic", 0xBE6EFF, 0xA855F7]
                 , ["Rare", 0x5AA0FF, 0x3B82F6]]
    counts := Map()
    summary := ""
    for r in RAR {
        n := CountCardTops(r[2])
        counts[r[1]] := n
        if n
            summary .= (summary = "" ? "" : " · ") n " " r[1]
    }
    mythic := counts["Mythic"] > 0
    Log("boss loot: " (summary = "" ? "nothing rare" : summary) (mythic ? "  *** MYTHIC ***" : ""))
    file := SaveRegionPng(590, 170, 742, 740, "loot")
    if mythic {
        SoundBeep(1800, 300), SoundBeep(2200, 300)
        Notify("MYTHIC DROP from the boss chest!")
    }
    if !DISCORD || LOOT_WEBHOOK = ""
        return
    color := mythic ? 0xFF5AD2 : counts["Legendary"] ? 0xFFB032 : counts["Epic"] ? 0xBE6EFF : 0x5AA0FF
    embed := '{"title":' Json((mythic ? "MYTHIC DROP! " : "") "Boss loot #" Stats["Bosses"]) ',"color":' color
        . ',"description":' Json(summary = "" ? "No rare+ items" : summary)
        . (file != "" ? ',"image":{"url":"attachment://loot.png"}' : "")
        . ',"footer":{"text":"Pixel Lineage helper"},"timestamp":' Json(UtcNow()) '}'
    payload := '{' (mythic && DISCORD_PING != "" ? '"content":' Json(DISCORD_PING " **MYTHIC DROP!**") ',' : "")
        . '"embeds":[' embed ']}'
    if file != ""
        DiscordUpload(LOOT_WEBHOOK, payload, file, "loot.png")
    else
        DiscordSend(payload, LOOT_WEBHOOK)
}

; Number of spoils cards whose top border has color c (cards are ~128 px wide, rows ~180 px apart)
CountCardTops(c) {
    n := 0, y0 := 250, guard := 0
    while y0 < 830 && guard++ < 80 {
        try found := PixelSearch(&fx, &fy, 600, y0, 1320, 830, c, 20)
        catch
            found := false
        if !found
            break
        k := 0, run := 0                                ; card borders = runs of 100+ px on this row
        for p in ReadPixels(600, fy + 1, 720, 1) {
            if ColorNear(p, c, 20)
                run++
            else {
                if run >= 100
                    k++
                run := 0
            }
        }
        if run >= 100
            k++
        n += k
        y0 := k ? fy + 175 : fy + 1                     ; top border: skip the card (bottom border, label); icon pixel: next line
    }
    return n
}

; Saves part of the game window as a PNG in .\screenshots; returns the file path ("" on failure)
SaveRegionPng(x, y, w, h, tag) {
    try {
        GdipStart()
        dir := A_ScriptDir "\screenshots"
        DirCreate(dir)
        WinGetClientPos(&wx, &wy, , , WINDOW)
        hdc := DllCall("GetDC", "ptr", 0, "ptr")
        mdc := DllCall("CreateCompatibleDC", "ptr", hdc, "ptr")
        hbm := DllCall("CreateCompatibleBitmap", "ptr", hdc, "int", w, "int", h, "ptr")
        old := DllCall("SelectObject", "ptr", mdc, "ptr", hbm, "ptr")
        DllCall("BitBlt", "ptr", mdc, "int", 0, "int", 0, "int", w, "int", h, "ptr", hdc, "int", wx + x, "int", wy + y, "uint", 0x00CC0020)
        DllCall("SelectObject", "ptr", mdc, "ptr", old)
        bmp := 0
        DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "ptr", hbm, "ptr", 0, "ptr*", &bmp)
        clsid := Buffer(16)
        DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)
        file := dir "\" FormatTime(, "yyyy-MM-dd_HH-mm-ss") "_" tag ".png"
        DllCall("gdiplus\GdipSaveImageToFile", "ptr", bmp, "wstr", file, "ptr", clsid, "ptr", 0)
        DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
        DllCall("DeleteObject", "ptr", hbm)
        DllCall("DeleteDC", "ptr", mdc)
        DllCall("ReleaseDC", "ptr", 0, "ptr", hdc)
        return FileExist(file) ? file : ""
    }
    return ""
}

; Posts a message with a file attached (multipart/form-data), async like DiscordSend
DiscordUpload(url, payload, file, name) {
    global DiscordReqs
    try {
        data := FileRead(file, "RAW")
        bnd := "----PLHelper" A_TickCount
        head := "--" bnd "`r`nContent-Disposition: form-data; name=`"payload_json`"`r`nContent-Type: application/json`r`n`r`n"
            . payload "`r`n--" bnd "`r`nContent-Disposition: form-data; name=`"files[0]`"; filename=`"" name "`"`r`n"
            . "Content-Type: image/png`r`n`r`n"
        tail := "`r`n--" bnd "--`r`n"
        hb := Buffer(StrPut(head, "UTF-8") - 1), StrPut(head, hb, "UTF-8")
        tb := Buffer(StrPut(tail, "UTF-8") - 1), StrPut(tail, tb, "UTF-8")
        total := hb.Size + data.Size + tb.Size
        arr := ComObjArray(0x11, total)                 ; byte array for WinHttp
        p := 0
        DllCall("oleaut32\SafeArrayAccessData", "ptr", ComObjValue(arr), "ptr*", &p)
        DllCall("ntdll\RtlMoveMemory", "ptr", p, "ptr", hb, "uptr", hb.Size)
        DllCall("ntdll\RtlMoveMemory", "ptr", p + hb.Size, "ptr", data, "uptr", data.Size)
        DllCall("ntdll\RtlMoveMemory", "ptr", p + hb.Size + data.Size, "ptr", tb, "uptr", tb.Size)
        DllCall("oleaut32\SafeArrayUnaccessData", "ptr", ComObjValue(arr))
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.Open("POST", url, true)
        req.SetRequestHeader("Content-Type", "multipart/form-data; boundary=" bnd)
        req.Send(arr)
        DiscordReqs.Push(req)
    }
}

; Something needs you: send the queued actions first, then a highlighted alert (+ ping)
DiscordAlert(msg) {
    if !DISCORD || WEBHOOK = ""
        return
    DiscordFlush()
    DiscordSend('{"content":' Json((DISCORD_PING != "" ? DISCORD_PING " " : "") "**" msg "**") '}')
}

; Looks at finished posts: anything Discord refused is written to the log and shown on screen
; (written straight to the file, not through Log(), so a broken webhook can't loop)
DiscordCheckErrors() {
    i := 1
    while i <= DiscordReqs.Length {
        req := DiscordReqs[i]
        try st := req.Status                            ; throws while the request is still running
        catch {
            i++
            continue
        }
        if st < 200 || st >= 300 {
            msg := "Discord refused a post: " st " " req.StatusText " " SubStr(req.ResponseText, 1, 150)
            try FileAppend(FormatTime(, "yyyy-MM-dd HH:mm:ss") "  " msg "`n", LOG_FILE, "UTF-8")
            Status(msg, 5000)
        }
        DiscordReqs.RemoveAt(i)
    }
}

DiscordSend(json, url := "") {
    global DiscordReqs
    if url = ""
        url := WEBHOOK
    if url = ""
        return
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.Open("POST", url, true)               ; async: never blocks the game loop
        req.SetRequestHeader("Content-Type", "application/json")
        req.Send(json)
        DiscordReqs.Push(req)
        while DiscordReqs.Length > 50                   ; finished ones are removed by DiscordCheckErrors
            DiscordReqs.RemoveAt(1)
    }
}

; JSON string literal; everything outside plain ASCII is \u-escaped so encoding can't break it
Json(str) {
    out := '"'
    p := StrPtr(str)
    loop StrLen(str) {
        u := NumGet(p, (A_Index - 1) * 2, "UShort")
        if u = 34
            out .= '\"'
        else if u = 92
            out .= '\\'
        else if u = 10
            out .= '\n'
        else if u < 32 || u > 126
            out .= Format("\u{:04x}", u)
        else
            out .= Chr(u)
    }
    return out '"'
}

UtcNow() => FormatTime(A_NowUTC, "yyyy-MM-ddTHH:mm:ss") ".000Z"

Notify(msg) {
    if NOTIFICATIONS
        try TrayTip(msg, "Pixel Lineage helper", 2)     ; 2 = warning icon
}

; Saves the game window as a PNG in .\screenshots (keeps the newest 30)
Screenshot(tag) {
    static token := 0
    if !SCREENSHOTS
        return
    try {
        dir := A_ScriptDir "\screenshots"
        DirCreate(dir)
        if !token {
            DllCall("LoadLibrary", "str", "gdiplus", "ptr")
            si := Buffer(24, 0)
            NumPut("UInt", 1, si)
            DllCall("gdiplus\GdiplusStartup", "ptr*", &token, "ptr", si, "ptr", 0)
        }
        WinGetClientPos(&wx, &wy, &w, &h, WINDOW)
        hdc := DllCall("GetDC", "ptr", 0, "ptr")
        mdc := DllCall("CreateCompatibleDC", "ptr", hdc, "ptr")
        hbm := DllCall("CreateCompatibleBitmap", "ptr", hdc, "int", w, "int", h, "ptr")
        old := DllCall("SelectObject", "ptr", mdc, "ptr", hbm, "ptr")
        DllCall("BitBlt", "ptr", mdc, "int", 0, "int", 0, "int", w, "int", h
            , "ptr", hdc, "int", wx, "int", wy, "uint", 0x00CC0020)
        DllCall("SelectObject", "ptr", mdc, "ptr", old)
        bmp := 0
        DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "ptr", hbm, "ptr", 0, "ptr*", &bmp)
        clsid := Buffer(16)
        DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", clsid)   ; PNG
        file := dir "\" FormatTime(, "yyyy-MM-dd_HH-mm-ss") "_" tag ".png"
        DllCall("gdiplus\GdipSaveImageToFile", "ptr", bmp, "wstr", file, "ptr", clsid, "ptr", 0)
        DllCall("gdiplus\GdipDisposeImage", "ptr", bmp)
        DllCall("DeleteObject", "ptr", hbm)
        DllCall("DeleteDC", "ptr", mdc)
        DllCall("ReleaseDC", "ptr", 0, "ptr", hdc)
        SplitPath(file, &fname)
        Log("  screenshot saved: " fname)

        files := []
        loop files dir "\*.png"
            files.Push(A_LoopFileName)
        if files.Length > 30 {
            list := ""
            for f in files
                list .= f "`n"
            list := Sort(RTrim(list, "`n"))              ; names start with the date, so this is oldest first
            for f in StrSplit(list, "`n")
                if A_Index <= files.Length - 30
                    FileDelete(dir "\" f)
        }
    }
}

; ===================== HELPERS =====================
Near(x, y, c, r := 2) => Box(x - r, y - r, x + r, y + r, c)

Box(x1, y1, x2, y2, c) {
    try return PixelSearch(&fx, &fy, x1, y1, x2, y2, c, TOL)
    return false
}

; Roblox ignores clicks unless the mouse actually moves first
ClickAt(x, y) {
    MouseMove(x, y, 0)
    Sleep(40)
    MouseMove(x + 1, y, 0)
    Sleep(40)
    Send("{LButton down}")
    Sleep(70)
    Send("{LButton up}")
}

Park() => MouseMove(1700, 330, 0)

; Puts your mouse back where it was, unless that's over the enemy attack panel (top middle of the
; screen): the game draws the cursor there, which can hide the DODGE zone or the ring from the
; dodge reader, so it stays parked off to the side (PARK_MOUSE)
MouseBack(mx, my) {
    if PARK_MOUSE && OverPanel(mx, my)
        Park()
    else
        MouseMove(mx, my, 0)
}
OverPanel(mx, my) => mx >= 390 && mx <= 1530 && my >= 50 && my <= 520

; Holds the key briefly; Roblox misses instant presses
Tap(key) {
    Send("{" key " down}")
    Sleep(60)
    Send("{" key " up}")
}

; Copies a 1-pixel-wide column of the game window (client coords) in a single screen grab and
; returns its colors top to bottom. Much faster than calling PixelGetColor for every pixel.
ReadColumn(x, y1, y2) {
    WinGetClientPos(&wx, &wy, , , WINDOW)
    h := y2 - y1 + 1
    hdc := DllCall("GetDC", "ptr", 0, "ptr")
    mdc := DllCall("CreateCompatibleDC", "ptr", hdc, "ptr")
    hbm := DllCall("CreateCompatibleBitmap", "ptr", hdc, "int", 1, "int", h, "ptr")
    old := DllCall("SelectObject", "ptr", mdc, "ptr", hbm, "ptr")
    DllCall("BitBlt", "ptr", mdc, "int", 0, "int", 0, "int", 1, "int", h
        , "ptr", hdc, "int", wx + x, "int", wy + y1, "uint", 0x00CC0020)
    cols := []
    loop h
        cols.Push(DllCall("GetPixel", "ptr", mdc, "int", 0, "int", A_Index - 1, "uint"))
    DllCall("SelectObject", "ptr", mdc, "ptr", old)
    DllCall("DeleteObject", "ptr", hbm)
    DllCall("DeleteDC", "ptr", mdc)
    DllCall("ReleaseDC", "ptr", 0, "ptr", hdc)
    return cols
}

Status(msg, timeout := 0) {
    GuiStatus(msg)
    if GuiStripShown()                                  ; the compact strip shows it instead
        return
    ToolTip(msg, 10, 130)
    SetTimer(ClearTip, timeout ? -timeout : 0)
}

ClearTip() => ToolTip()

; ===================== SETTINGS FILE =====================
; Every setting the window can change, with its kind: b = on/off, n = number, s = text
SettingDefs() {
    static defs := 0
    if !defs {
        defs := Map()
        for name in ["PICK_BOSS", "ELITE_FIRST", "TORMENT_FARM", "AUTO_EVENTS", "OPEN_CHEST", "SKIP_VICTORY", "STOP_WHEN_BAG_FULL", "AUTO_REPLAY"
            , "AUTO_BATTLE", "ATTACK_FALLBACK", "AUTO_DODGE", "TARGET_MOST_HP", "SCREENSHOTS", "NOTIFICATIONS"
            , "DISCORD", "DISCORD_ACTIONS", "GUI_ONTOP", "SPEAR_COMBO", "SETUP_DONE", "PARK_MOUSE"]
            defs[name] := "b"
        for name in ["LOW_HP_PCT", "LOW_HP", "MY_MAX_HP", "ATTACK_TARGET_X", "ATTACK_LEAD_MS", "ATTACK_HITS", "DODGE_LEAD_MS"
            , "DODGE_OFFSET", "DODGE_BOTH_SIDES_MS", "MAX_AUTO_TURNS", "FALLBACK_WAIT_MS", "KEY_DELAY"
            , "BATTLE_START_DELAY", "NEXT_TURN_DELAY", "STALL_SECONDS", "DISCORD_BATCH_SEC", "DISCORD_STATS_MIN"]
            defs[name] := "n"
        for name in ["PATH_PICK", "EVENT_OPTION", "TURN1_NAME", "TURN1_KEYS", "BOSS_NAME", "BOSS_KEYS", "TURN2_NAME"
            , "TURN2_KEYS", "TURN3_NAME", "FALLBACK_KEYS", "TURN3_KEYS", "MENU_BACK_KEYS", "TARGET_KEYS", "DISCORD_PING"
            , "HK_PAUSE", "HK_TOGGLE", "HK_TAKE", "HK_SHOW", "MY_CLASS"]
            defs[name] := "s"
    }
    return defs
}

GetSetting(name) {
    global
    return %name%
}
PutSetting(name, value) {
    global
    %name% := value
}

; Loads PathHelper.ini over the defaults (missing or broken values keep the default)
LoadSettings() {
    static MISSING := "<<missing>>"
    for name, kind in SettingDefs() {
        v := IniRead(INI_FILE, "Settings", name, MISSING)
        if v == MISSING
            continue
        if kind = "b"
            PutSetting(name, v = "1" || v = "true")
        else if kind = "n" {
            if IsNumber(Trim(v))
                PutSetting(name, Integer(Number(Trim(v))))
        } else
            PutSetting(name, v)
    }
}

SaveSetting(name) {
    v := GetSetting(name)
    try IniWrite(SettingDefs()[name] = "b" ? (v ? 1 : 0) : v, INI_FILE, "Settings", name)
}

; ===================== HOTKEYS / FIRST START =====================
; (Re)binds one of the changeable hotkeys (HK_PAUSE …) after it was `old`. False if the key can't be used.
SetHotkey(name, old) {
    static acts := Map("HK_PAUSE", (*) => PauseHelper(), "HK_TOGGLE", (*) => Toggle()
        , "HK_TAKE", (*) => TakeOver(), "HK_SHOW", (*) => ShowMain())
    if old != ""
        try Hotkey(old, "Off")
    new := GetSetting(name)
    if new = ""
        return true
    try {
        Hotkey(new, acts[name], "On")
        return true
    } catch {
        Status("Can't use " new " as a hotkey", 3000)
        return false
    }
}

; A hotkey setting as people write it ("^F6" → "Ctrl+F6"), with text around it; "" when it's unset
HkText(name, pre := "", post := "") {
    static mods := Map("^", "Ctrl+", "+", "Shift+", "!", "Alt+", "#", "Win+")
    hk := GetSetting(name)
    if hk = ""
        return ""
    s := ""
    while StrLen(hk) > 1 && mods.Has(SubStr(hk, 1, 1))
        s .= mods[SubStr(hk, 1, 1)], hk := SubStr(hk, 2)
    return pre s StrUpper(SubStr(hk, 1, 1)) SubStr(hk, 2) post
}

; First start (no answer saved yet): disclaimer + which class you play
Welcome() {
    global SPEAR_COMBO, AUTO_BATTLE, SETUP_DONE
    ShowMain()
    ans := MsgBox("Welcome to Path Helper for Pixel Lineage.`n`n"
        . "Use it at your own risk: automating a game may be against its rules.`n"
        . "Needs Roblox fullscreen at 1920x1080.`n`n"
        . "NOTE: the ATTACK minigame is only played for you with the SPEAR class (Thrust Combo) right now. "
        . "Skills, dodging, paths and events work for every class.`n`n"
        . "Do you play the SPEAR class?`n`n"
        . "Yes = use the built-in Spear setup (Dragon Dive, Dragon Lance, Jump; ATTACK minigame on).`n"
        . "No = other class: the ATTACK minigame is turned off, and fighting for you stays off until "
        . "you've put your own skills in the Battle tab."
        , "Path Helper — first start", "YesNo Iconi Owner" MainGui.Hwnd)
    if ans = "No" {
        SPEAR_COMBO := false, AUTO_BATTLE := false
        for name in ["TURN1_NAME", "TURN1_KEYS", "BOSS_NAME", "BOSS_KEYS", "TURN2_NAME", "TURN2_KEYS"
            , "TURN3_NAME", "TURN3_KEYS", "FALLBACK_KEYS"]
            PutSetting(name, "")
        for name in ["SPEAR_COMBO", "AUTO_BATTLE", "TURN1_NAME", "TURN1_KEYS", "BOSS_NAME", "BOSS_KEYS"
            , "TURN2_NAME", "TURN2_KEYS", "TURN3_NAME", "TURN3_KEYS", "FALLBACK_KEYS"]
            SaveSetting(name), GuiSet(name)
        GC["tabs"].Choose(2)
        Log("first start: other class — skills cleared, set them up in the Battle tab")
    } else
        Log("first start: Spear setup (" ans ")")
    SETUP_DONE := true
    SaveSetting("SETUP_DONE")
}

; Battle tab "Try": presses one skill's keys right now (your turn, in a fight)
TrySkill(name, *) {
    global Busy
    keys := GetSetting(name)
    if Trim(keys) = ""
        return Status("No keys set for that one yet", 2500)
    if Busy
        return Status("The helper is busy — try again in a second", 2500)
    if !WinExist(WINDOW)
        return Status("Roblox isn't open", 2500)
    WinActivate(WINDOW)
    if !WinWaitActive(WINDOW, , 1)
        return Status("Couldn't bring Roblox to the front", 2500)
    Sleep(300)
    if !IsMyTurn()
        return Status("Not your turn — be in a fight with the ATTACK / SKILLS menu showing, then press Try", 4000)
    Busy := true
    try {
        Log("TRY " name ": " keys)
        ok := PressTurnKeys(keys)
        Status(ok ? "Pressed: " keys : "Couldn't open SKILLS with Enter", 3000)
    } finally Busy := false
}

ResetSettings(*) {
    if MsgBox("Put every setting back to its default?`n`n(PathHelper.ini is deleted and the helper restarts; "
        . "the first-start question comes up again.)", "Path Helper", "YesNo Icon! Owner" MainGui.Hwnd) != "Yes"
        return
    try FileDelete(INI_FILE)
    Reload()
}

; ===================== THE WINDOW =====================
; Home / Battle / Dodge / Paths / Alerts / Log tabs. Settings controls write straight into the
; settings (they apply at once) and into PathHelper.ini. Stats and buttons refresh twice a second,
; but never in the middle of an action (that could upset the dodge / combo timing).
BuildGui() {
    global MainGui, StripGui, GC := Map()
    MainGui := Gui("+OwnDialogs", "Path Helper")
    MainGui.SetFont("s9", "Segoe UI")
    MainGui.OnEvent("Close", (*) => MainGui.Hide())
    tabs := MainGui.Add("Tab3", "x8 y8 w548 h612", ["Home", "Battle", "Dodge", "Paths", "Alerts", "Keys", "Log"])
    GC["tabs"] := tabs

    ; ---------- Home ----------
    tabs.UseTab(1)
    GC["start"] := MainGui.Add("Button", "x20 y44 w160 h32", "Start (F7)")
    GC["start"].OnEvent("Click", (*) => (Toggle(), BackToGame()))
    GC["pause"] := MainGui.Add("Button", "x188 y44 w160 h32", "Pause (F6)")
    GC["pause"].OnEvent("Click", (*) => (PauseHelper(), BackToGame()))
    GC["take"] := MainGui.Add("Button", "x356 y44 w184 h32", "Take this fight (F8)")
    GC["take"].OnEvent("Click", (*) => (TakeOver(), BackToGame()))
    GC["bannerBg"] := MainGui.Add("Progress", "x20 y86 w404 h30 BackgroundFFE9A8 Disabled Hidden", 0)
    GC["banner"] := MainGui.Add("Text", "x26 y86 w392 h30 +0x200 BackgroundTrans Hidden", "")
    GC["bannerBtn"] := MainGui.Add("Button", "x430 y86 w110 h30 Hidden", "Resume")
    GC["bannerBtn"].OnEvent("Click", BannerClick)
    GC["now"] := MainGui.Add("Text", "x20 y124 w520 h36 c555555", "Off. Press Start (F7) with Roblox open.")
    tiles := [["Wins", "wins"], ["Land clears", "clears"], ["Bosses", "bosses"], ["Dodges", "dodges"]
        , ["Handed to you", "hand"], ["Backup skill used", "jumps"], ["Attacks", "attacks"], ["Running", "time"]]
    for i, t in tiles {
        x := 20 + Mod(i - 1, 4) * 130, y := 168 + (i > 4 ? 58 : 0)
        MainGui.Add("Text", "x" x " y" y " w124 c777777", t[1])
        MainGui.SetFont("s14 bold")
        GC["t_" t[2]] := MainGui.Add("Text", "x" x " y" (y + 16) " w124", "0")
        MainGui.SetFont("s9 norm")
    }
    GC["rate"] := MainGui.Add("Text", "x20 y286 w520 c777777", "")
    MainGui.Add("Text", "x20 y308", "Recent")
    MainGui.SetFont("s8", "Consolas")
    GC["recent"] := MainGui.Add("Edit", "x20 y326 w520 h230 ReadOnly -Wrap +HScroll")
    MainGui.SetFont("s9", "Segoe UI")
    GuiCheck("GUI_ONTOP", "Keep this window on top", "x20 y572")
    b := MainGui.Add("Button", "x388 y566 w152 h28", "Compact strip")
    b.OnEvent("Click", (*) => ShowStrip())

    ; ---------- Battle ----------
    tabs.UseTab(2)
    GuiCheck("AUTO_BATTLE", "Fight for me", "x20 y40")
    GuiCheck("ATTACK_FALLBACK", "ATTACK when out of energy", "x140 y40")
    GuiCheck("TARGET_MOST_HP", "Aim at the foe with the most HP", "x330 y40")
    GuiCheck("SPEAR_COMBO", "Play the ATTACK minigame for me, class:", "x20 y62")
    GuiChoice("MY_CLASS", ["spear", "mage"], "x262 y58 w80")
    MainGui.Add("Text", "x38 y82 w506 cB03020"
        , "Spear and Mage only. Other classes: turn this off (only ATTACK left = the fight is handed to you).")
    MainGui.Add("GroupBox", "x16 y102 w528 h252", "Skills: name, and keys (comma-separated)")
    rows := [["Opener (turn 1)", "TURN1_NAME", "TURN1_KEYS"], ["Boss opener", "BOSS_NAME", "BOSS_KEYS"]
        , ["Main (every turn)", "TURN2_NAME", "TURN2_KEYS"], ["Backup skill", "TURN3_NAME", "TURN3_KEYS"]
        , ["Backup from main", "", "FALLBACK_KEYS"], ["Close skills list", "", "MENU_BACK_KEYS"], ["Move target", "", "TARGET_KEYS"]]
    for i, r in rows {
        y := 122 + (i - 1) * 32
        MainGui.Add("Text", "x26 y" (y + 3) " w100", r[1])
        if r[2] != "" {
            GuiText(r[2], "x128 y" y " w104")
            GuiText(r[3], "x238 y" y " w248")
            b := MainGui.Add("Button", "x490 y" (y - 1) " w46 h24", "Try")
            b.OnEvent("Click", TrySkill.Bind(r[3]))
        } else
            GuiText(r[3], "x128 y" y " w" (i = 5 ? 358 : 408))
    }
    MainGui.Add("GroupBox", "x16 y360 w528 h88", "HP and limits")
    GuiNum("LOW_HP_PCT", "Give me the fight below HP %", 26, 382, 160)
    GuiNum("LOW_HP", "…or below HP (number)", 26, 412, 160)
    GuiNum("MY_MAX_HP", "Your max HP (0 = unknown)", 290, 382, 160)
    GuiNum("MAX_AUTO_TURNS", "Max turns per fight", 290, 412, 160)
    MainGui.Add("GroupBox", "x16 y454 w528 h82", "Key timing (ms)")
    GuiNum("KEY_DELAY", "Between keys", 26, 474, 150)
    GuiNum("FALLBACK_WAIT_MS", "Skill did nothing after", 26, 504, 150)
    GuiNum("BATTLE_START_DELAY", "Wait before turn 1", 290, 474, 160)
    GuiNum("NEXT_TURN_DELAY", "Wait before later turns", 290, 504, 160)
    MainGui.Add("Text", "x20 y542 w520 h72 c777777"
        , "Keys: Enter, Up, Down, Left, Right, Space, Backspace, Tab, Esc or a letter. A first Enter opens SKILLS;"
        . " then e.g. Up,Up to reach the skill, Enter to use it, Enter to confirm. Empty = step skipped (no opener:"
        . " main skill from turn 1; no main skill: ATTACK). Try = press it now (be on your turn in a fight)."
        . " HP number needs your max HP (the number after the / over your character); 0 = off.")

    ; ---------- Dodge ----------
    tabs.UseTab(3)
    GuiCheck("AUTO_DODGE", "Dodge enemy attacks", "x20 y44")
    GuiCheck("PARK_MOUSE", "Keep the mouse off the attack panel in fights", "x200 y44")
    MainGui.Add("GroupBox", "x16 y72 w528 h120", "Enemy attacks")
    GuiNum("DODGE_LEAD_MS", "Press early (ms)", 26, 96, 300)
    GuiNum("DODGE_OFFSET", "Aim past the zone center (px, - = short)", 26, 126, 300)
    GuiNum("DODGE_BOTH_SIDES_MS", "Extra early when it closes in from both sides (ms)", 26, 156, 300)
    MainGui.Add("GroupBox", "x16 y202 w528 h120", "Thrust Combo (your ATTACK minigame — SPEAR class only)")
    GuiNum("ATTACK_LEAD_MS", "Press early (ms)", 26, 226, 300)
    GuiNum("ATTACK_TARGET_X", "Aim at x (0 = middle of the light part)", 26, 256, 300)
    GuiNum("ATTACK_HITS", "Presses if the squares can't be counted", 26, 286, 300)
    MainGui.Add("Text", "x20 y330 w520 h46 c777777"
        , "All attacks LATE or hit: raise Press early. All too soon: lower it. Each press is in the log"
        . " (Log tab) with the attack's distance, speed and width.")
    MainGui.Add("GroupBox", "x16 y380 w528 h228", "One attack's timing (the others stay as they are)")
    GC["lastAtk"] := MainGui.Add("Text", "x26 y400 w510 h20", "Last attack: none seen yet")
    MainGui.Add("Text", "x26 y427", "Name")
    GC["atkName"] := MainGui.Add("Edit", "x66 y423 w150 r1")
    MainGui.Add("Text", "x226 y427", "ms")
    GC["atkMs"] := MainGui.Add("Edit", "x248 y423 w52 r1", "0")
    b := MainGui.Add("Button", "x308 y422 w150 h26", "Save for last attack")
    b.OnEvent("Click", GuiSaveAttack)
    MainGui.Add("Text", "x466 y427 w74 c777777", "+ = later")
    GC["atkList"] := MainGui.Add("ListView", "x26 y456 w510 h112 -Multi NoSortHdr", ["Attack", "Title shape", "ms"])
    b := MainGui.Add("Button", "x26 y574 w130 h26", "Remove selected")
    b.OnEvent("Click", GuiRemoveAttack)
    MainGui.Add("Text", "x166 y580 w370 c777777", "BLOCK = pressed too early (use +), LATE = too late (use -)")
    GuiFillAttacks()

    ; ---------- Paths ----------
    tabs.UseTab(4)
    MainGui.Add("Text", "x20 y48", "Pick paths by")
    GuiChoice("PATH_PICK", ["best", "safest", "top"], "x120 y44 w90")
    MainGui.Add("Text", "x220 y48 w320 c777777", "best = most reward stars, then least danger")
    GuiCheck("PICK_BOSS", "Fight the boss (off = leave the boss to you)", "x20 y82")
    GuiCheck("AUTO_EVENTS", "Handle event screens (option + TO BATTLE!)", "x20 y108")
    MainGui.Add("Text", "x40 y136", "Event option")
    GuiChoice("EVENT_OPTION", ["last", "first"], "x120 y132 w90")
    GuiCheck("OPEN_CHEST", "Open the boss chest", "x20 y166")
    GuiCheck("SKIP_VICTORY", "Skip the VICTORY! screen", "x20 y192")
    GuiCheck("AUTO_REPLAY", "Replay the land after the boss", "x20 y218")
    GuiCheck("STOP_WHEN_BAG_FULL", "Pause when the gear bag is full (Resume to go on)", "x20 y244")
    GuiNum("STALL_SECONDS", "Unstick after nothing for (s)", 20, 276, 180)
    GuiCheck("ELITE_FIRST", "Go for MINI-BOSS / champion paths (none offered: pick as above)", "x20 y312")
    GuiCheck("TORMENT_FARM", "Torment farm: floor 1 for Valor, home before the boss, repeat", "x20 y338")
    MainGui.Add("Text", "x38 y358 w506 c777777", "Start it at the castle. Scout, then Blood Altar, else fewest danger stars."
        . " HP 25% or less on a path screen: home and start over.")

    ; ---------- Alerts ----------
    tabs.UseTab(5)
    GuiCheck("DISCORD", "Post to Discord", "x20 y44")
    GuiCheck("DISCORD_ACTIONS", "Post every action (batched)", "x160 y44")
    GuiNum("DISCORD_BATCH_SEC", "Send batches every (s)", 20, 74, 200)
    GuiNum("DISCORD_STATS_MIN", "Stats card every (min, 0 = off)", 20, 104, 200)
    MainGui.Add("Text", "x20 y138", "Ping")
    GuiText("DISCORD_PING", "x60 y134 w220")
    MainGui.Add("Text", "x290 y138 w250 c777777", "<@your user ID> to be pinged")
    GC["hooks"] := MainGui.Add("Text", "x20 y172 w520 h36 c555555", "")
    b := MainGui.Add("Button", "x20 y212 w160 h28", "Send test message")
    b.OnEvent("Click", (*) => DiscordTest())
    MainGui.Add("Text", "x190 y218 w350 c777777", "The webhook links stay in their .txt files.")
    GuiCheck("NOTIFICATIONS", "Windows notification when it needs you", "x20 y256")
    GuiCheck("SCREENSHOTS", "Save screenshots (stuck, handovers, bag full; newest 30)", "x20 y282")

    ; ---------- Keys ----------
    tabs.UseTab(6)
    MainGui.Add("GroupBox", "x16 y40 w528 h170", "Hotkeys (click a box, press the new key; Backspace = none)")
    for i, h in [["HK_TOGGLE", "Start / stop"], ["HK_PAUSE", "Pause / resume"], ["HK_TAKE", "Take this fight / give it back"]
        , ["HK_SHOW", "Show this window"]] {
        y := 62 + (i - 1) * 34
        MainGui.Add("Text", "x26 y" (y + 3) " w200", h[2])
        c := MainGui.Add("Hotkey", "x230 y" y " w160", GetSetting(h[1]))
        c.OnEvent("Change", GuiChanged.Bind(h[1]))
        GC["set_" h[1]] := c
    }
    MainGui.Add("Text", "x20 y222 w520 h80 c777777"
        , "Fixed keys: Ctrl+F7 = what it sees + stats · Ctrl+F8 = Discord test`n"
        . "Ctrl+F9 = Thrust Combo test on your turn · Shift+F9 = record your own timing (Spear only)")
    MainGui.Add("GroupBox", "x16 y300 w528 h100", "Setup")
    b := MainGui.Add("Button", "x26 y324 w200 h28", "First-start question again")
    b.OnEvent("Click", (*) => Welcome())
    b := MainGui.Add("Button", "x236 y324 w200 h28", "Reset all settings")
    b.OnEvent("Click", ResetSettings)
    MainGui.Add("Text", "x26 y360 w510 h34 c777777"
        , "Settings are saved in PathHelper.ini next to the script. Share that file to share your setup.")

    ; ---------- Log ----------
    tabs.UseTab(7)
    MainGui.SetFont("s8", "Consolas")
    GC["log"] := MainGui.Add("Edit", "x20 y44 w520 h524 ReadOnly -Wrap +HScroll")
    MainGui.SetFont("s9", "Segoe UI")
    b := MainGui.Add("Button", "x20 y578 w130 h28", "Open log file")
    b.OnEvent("Click", (*) => Run(LOG_FILE))
    b := MainGui.Add("Button", "x158 y578 w150 h28", "Open screenshots")
    b.OnEvent("Click", (*) => (DirCreate(A_ScriptDir "\screenshots"), Run(A_ScriptDir "\screenshots")))
    b := MainGui.Add("Button", "x316 y578 w110 h28", "Clear view")
    b.OnEvent("Click", (*) => (GC["log"].Value := ""))
    tabs.UseTab()

    ; ---------- compact strip (top-left corner, where the status tip shows) ----------
    StripGui := Gui("+AlwaysOnTop -Caption +ToolWindow +Border", "Path Helper strip")
    StripGui.SetFont("s9", "Segoe UI")
    StripGui.MarginX := 6, StripGui.MarginY := 4
    GC["s_text"] := StripGui.Add("Text", "x6 y6 w360 h32", "")
    GC["s_start"] := StripGui.Add("Button", "x370 y6 w60 h28", "Start")
    GC["s_start"].OnEvent("Click", (*) => (Toggle(), BackToGame()))
    GC["s_pause"] := StripGui.Add("Button", "x434 y6 w64 h28", "Pause")
    GC["s_pause"].OnEvent("Click", (*) => (Paused || !HumanTurn ? PauseHelper() : TakeOver(), BackToGame()))
    b := StripGui.Add("Button", "x502 y6 w56 h28", "Open")
    b.OnEvent("Click", (*) => ShowMain())

    if GUI_ONTOP
        MainGui.Opt("+AlwaysOnTop")
    A_TrayMenu.Insert("1&", "Show Path Helper", (*) => ShowMain())
    A_TrayMenu.Insert("2&")
    A_TrayMenu.Default := "Show Path Helper"
    GuiHooksText()
    GuiLoadRecentLog()
    MainGui.Show("w564 h628")
    SetTimer(RefreshGui, 500)
    RefreshGui(true)
}

; --- setting controls (each writes its setting + PathHelper.ini when changed) ---
GuiCheck(name, label, pos) {
    c := MainGui.Add("CheckBox", pos (GetSetting(name) ? " Checked" : ""), label)
    c.OnEvent("Click", GuiChanged.Bind(name))
    GC["set_" name] := c
}
GuiText(name, pos) {
    c := MainGui.Add("Edit", pos " r1", GetSetting(name))
    c.OnEvent("Change", GuiChanged.Bind(name))
    GC["set_" name] := c
}
GuiNum(name, label, x, y, labelW) {
    MainGui.Add("Text", "x" x " y" (y + 3) " w" labelW, label)
    c := MainGui.Add("Edit", "x" (x + labelW + 6) " y" y " w64 r1", GetSetting(name))
    c.OnEvent("Change", GuiChanged.Bind(name))
    GC["set_" name] := c
}
GuiChoice(name, items, pos) {
    c := MainGui.Add("DropDownList", pos, items)
    for i, it in items
        if it = GetSetting(name)
            c.Choose(i)
    c.OnEvent("Change", GuiChanged.Bind(name))
    GC["set_" name] := c
}

; --- per-attack timing (Dodge tab) ---
GuiFillAttacks() {
    lv := GC["atkList"]
    lv.Delete()
    for sig, e in AttackTable()
        lv.Add(, e.name != "" ? e.name : "(no name)", sig, (e.ms > 0 ? "+" : "") e.ms)
    lv.ModifyCol(1, 220), lv.ModifyCol(2, 160), lv.ModifyCol(3, 80)
}
GuiLastAttack() {
    if !IsObject(GC) || !IsObject(LastAttack)
        return
    a := LastAttack
    GC["lastAtk"].Value := "Last attack: " (a.sig = "" ? "title not readable" : (a.name != "" ? a.name : "not named yet")
        . "  [" a.sig "]  " (a.ms ? (a.ms > 0 ? "+" : "") a.ms " ms" : "normal timing"))
    if a.sig != "" {
        GC["atkName"].Value := a.name
        GC["atkMs"].Value := a.ms
    }
}
GuiSaveAttack(*) {
    if !IsObject(LastAttack) || LastAttack.sig = ""
        return Status("No attack seen yet — wait for one (its title has to be readable), then save", 3500)
    ms := Trim(GC["atkMs"].Value)
    if !IsNumber(ms)
        return Status("ms has to be a number, e.g. 20 or -30", 3000)
    SaveAttack(LastAttack.sig, Integer(Number(ms)), Trim(GC["atkName"].Value))
    LastAttack.ms := Integer(Number(ms)), LastAttack.name := Trim(GC["atkName"].Value)
    GuiFillAttacks(), GuiLastAttack()
    Log("attack timing saved: " (LastAttack.name != "" ? LastAttack.name " " : "") "[" LastAttack.sig "] " LastAttack.ms " ms")
}
GuiRemoveAttack(*) {
    lv := GC["atkList"]
    if !(row := lv.GetNext())
        return
    RemoveAttack(lv.GetText(row, 2))
    GuiFillAttacks()
}

; puts a setting's current value back into its control (after it was changed in code)
GuiSet(name) {
    if !IsObject(GC) || !GC.Has("set_" name)
        return
    c := GC["set_" name], v := GetSetting(name)
    if c.Type = "DDL" {
        for i, it in ControlGetItems(c)
            if it = v
                c.Choose(i)
    } else
        c.Value := c.Type = "CheckBox" ? (v ? 1 : 0) : v
}

GuiChanged(name, ctl, *) {
    kind := SettingDefs()[name]
    if ctl.Type = "Hotkey" {
        old := GetSetting(name)
        PutSetting(name, ctl.Value)
        if !SetHotkey(name, old) {                      ; key can't be used: back to the old one
            PutSetting(name, old)
            SetHotkey(name, "")
            ctl.Value := old
            return
        }
        SaveSetting(name)
        return RefreshGui(true)
    }
    if ctl.Type = "DDL"
        v := ctl.Text
    else if kind = "b"
        v := !!ctl.Value
    else if kind = "n" {
        v := Trim(ctl.Value)
        if !IsNumber(v)                                 ; half-typed ("-", "") — keep the old value
            return
        v := Integer(Number(v))
    } else
        v := Trim(ctl.Value)
    PutSetting(name, v)
    SaveSetting(name)
    if name = "GUI_ONTOP"
        MainGui.Opt(v ? "+AlwaysOnTop" : "-AlwaysOnTop")
    else if name = "DISCORD" || name = "DISCORD_BATCH_SEC" {
        SetTimer(DiscordFlush, DISCORD && (WEBHOOK != "" || LOOT_WEBHOOK != "") ? Max(DISCORD_BATCH_SEC, 2) * 1000 : 0)
        GuiHooksText()
    }
}

GuiHooksText() {
    GC["hooks"].Value := "Log channel: " (WEBHOOK = "" ? "no link (put it in discord_webhook.txt)" : "connected")
        . "`nLoot + stats channel: " (LOOT_WEBHOOK = "" ? "no link (put it in discord_loot_webhook.txt)" : "connected")
        . (DISCORD ? "" : "   (posting is off)")
}

; --- showing / hiding ---
ShowMain() {
    try StripGui.Hide()
    MainGui.Show()
    RefreshGui(true)
}
ShowStrip() {
    MainGui.Hide()
    ToolTip()
    StripGui.Show("x10 y130 w564 h44 NoActivate")
    RefreshGui(true)
    BackToGame()
}
GuiStripShown() {
    try return DllCall("IsWindowVisible", "ptr", StripGui.Hwnd)
    return false
}
; buttons take the focus off the game, and the helper only works while the game is in front
BackToGame() {
    if On && WinExist(WINDOW)
        try WinActivate(WINDOW)
}

BannerClick(*) {
    if Paused
        PauseHelper()
    else if HumanTurn
        TakeOver()
    RefreshGui(true)
    BackToGame()
}

; --- live parts ---
GuiStatus(msg) {
    if !IsObject(GC)
        return
    one := StrReplace(msg, "`n", "   ")
    try GC["now"].Value := msg
    try GC["s_text"].Value := one
}

GuiLog(line) {
    static n := 0
    try {
        for key in ["log", "recent"] {
            ctl := GC[key]
            SendMessage(0xB1, 0x7FFFFFFF, 0x7FFFFFFF, ctl)   ; EM_SETSEL: caret to the very end
            EditPaste(line "`r`n", ctl)
        }
        if ++n > 400 {                                  ; keep the views short
            n := 0
            GC["log"].Value := LastLines(GC["log"].Value, 300)
            GC["recent"].Value := LastLines(GC["recent"].Value, 60)
        }
    }
}
LastLines(text, count) {
    lines := StrSplit(RTrim(text, "`r`n"), "`n", "`r")
    out := ""
    loop Min(count, lines.Length)
        out .= lines[lines.Length - Min(count, lines.Length) + A_Index] "`r`n"
    return out
}
GuiLoadRecentLog() {                                    ; the last lines from before this start
    try {
        text := RegExReplace(FileRead(LOG_FILE, "UTF-8"), "m)^\d{4}-\d\d-\d\d ", "")   ; same look as new lines
        GC["log"].Value := LastLines(text, 200)
        GC["recent"].Value := LastLines(text, 30)
        for key in ["log", "recent"]
            SendMessage(0x115, 7, 0, GC[key])           ; WM_VSCROLL to the bottom
    }
}

RefreshGui(force := false) {
    if Busy && !force                                   ; mid-action: don't interrupt its timing
        return
    try {
        GC["start"].Text := (On ? "Stop" : "Start") HkText("HK_TOGGLE", " (", ")")
        GC["pause"].Text := (Paused ? "Resume" : "Pause") HkText("HK_PAUSE", " (", ")")
        GC["take"].Text := (HumanTurn ? "Give fight back" : "Take this fight") HkText("HK_TAKE", " (", ")")
        GC["s_start"].Text := On ? "Stop" : "Start"
        GC["s_pause"].Text := Paused ? "Resume" : HumanTurn ? "Give back" : "Pause"
        for key, stat in Map("wins", "Wins", "clears", "Clears", "bosses", "Bosses", "dodges", "Dodges"
            , "hand", "Handovers", "jumps", "Jumps", "attacks", "Attacks")
            if GC["t_" key].Value != String(Stats[stat])
                GC["t_" key].Value := Stats[stat]
        ms := OnTime + (On && !Paused ? A_TickCount - OnSince : 0)
        s := ms // 1000
        GC["t_time"].Value := Format("{:d}h {:02d}m", s // 3600, Mod(s // 60, 60))
        hours := ms / 3600000
        GC["rate"].Value := hours >= 0.05 ? Format("{:.1f} wins per hour · {:.2f} land clears per hour", Stats["Wins"] / hours, Stats["Clears"] / hours) : ""
        ; why it stopped, with the button that carries on
        show := On && (Paused || HumanTurn)
        if show {
            txt := Paused ? "Paused: " PauseWhy : "This fight is yours: " HandWhy
            if GC["banner"].Value != txt
                GC["banner"].Value := txt
            GC["bannerBtn"].Text := Paused ? "Resume" : "Give it back"
        }
        if GC["banner"].Visible != show
            for key in ["bannerBg", "banner", "bannerBtn"]
                GC[key].Visible := show
        if !On
            GC["now"].Value := "Off. Press Start" HkText("HK_TOGGLE", " (", ")") " with Roblox open."
    }
}
