# Changelog

## 1.13.0

### Triggers

- **Wait for It:** a new **When Met** choice beside Jump Ahead and Stay in Place, for big spells you save up for.
  While its trigger is met and it's short only on runes or power, the lines that would spend them hold off so it can
  cast. The Rotation Button shows gray while it saves up.
- **When Met:** the line under it wraps and grows instead of being cut off.

### Settings

- **Macro Flags Found:** a green status on the Settings title's line shows when your game client supports macro
  flags. Hover it to see what they change. It replaces the chat message.
- **Tooltips:** tooltips have a white title over their text, and many read more clearly.

### Smart Picks

- **Notes in the Editor:** a block now says that Smart Picks stops at it, and a spell off the global cooldown with no
  trigger says it goes on every press it can, which suits trinkets.

## 1.12.0

### Smart Picks

- **Macro Flags:** on a game client that supports macro flags (`[flag:n]` macro conditions), Smart Picks now skips
  lines with them instead of clearing your target. Presses no longer flicker your target or restart your auto attack,
  and the macro is shorter, so long rotations fit without extra buttons. Without that support, the macro works as
  before.

## 1.11.5

### Smart Picks

- **Triggers With Heroic Strike Queued:** while Heroic Strike, Cleave, Maul or Raptor Strike waits for your next
  swing, a spell whose trigger isn't met no longer casts. Before, those presses ignored triggers, so a spell at the
  top of your list, like a shout with `[nobuff:X]`, could cast again with its buff already up.

## 1.11.4

### Triggers

- **High Ping:** pressing the rotation key quickly no longer casts a spell again before the server has answered the
  last cast. A spell you just cast now counts as up for a moment based on your ping, so a trigger like
  `[nobuff:X]` or `[nodebuff:X]` waits for the buff or debuff to show instead of casting it twice.

## 1.11.3

### Triggers

- **Forms and Stances:** the tooltip on a trigger's **Edit as Text** box now says that forms, stances and presences go
  in the line's Conditions, like `[form:2]` or `[noform:2]`, since triggers can't check them.

## 1.11.2

### Smart Picks

- **Fewer Target Changes:** with Hold Presses During the Global Cooldown off, a press during the global cooldown, or
  one with nothing ready to cast, no longer drops and retakes your target for every spell in your list. Pressing fast,
  that could send you back to the login screen, most often as a Warrior low on rage with Heroic Strike or Cleave in the
  rotation.

## 1.11.1

### Smart Picks

- **Heroic Strike and Cleave:** while Heroic Strike, Cleave, Maul or Raptor Strike waits for your next swing, presses
  no longer drop and retake your target, which could send you back to the login screen after a few presses. Until
  the swing lands, a press casts the first ready spell in your list.

## 1.11.0

### Next Enemy

- **Next Enemy:** a new kind of action for keeping debuffs on several enemies. Give each debuff a trigger for when it's
  missing and add **Next Enemy** at the end of the list: once they're all on your target, the next press targets
  another enemy and starts over. It needs Smart Picks.
- **When It Switches:** it stays while a missing debuff only waits for mana, runes or you to stand still. A ready spell
  with no trigger above it goes first, so leave out a filler.
- **Choosing Enemies:** it targets like Tab, so it can pick an enemy you haven't pulled. Give it the trigger
  `[enemies>=2]` to switch only while you're fighting more than one.

### Smart Picks

- **On in New Rotations:** new rotations start with Smart Picks on, so triggers decide what a press casts. Turn it off
  on the **Modes** tab for healing. Rotations you already have, and ones you import, keep their own setting.
- **Ignored Triggers:** with Smart Picks off, the Actions tab says "Smart Picks Is Off, So Presses Ignore This" under a
  spell's trigger, with a **Turn On** button.

## 1.10.1

### Themes

- **Classic:** Tabs sit side by side with sharp edges, and the open one runs into the page below it.
- **DragonUI:** Dropdowns are as big as the buttons beside them, and titles sit in the middle of the title band.

## 1.10.0

### Themes

- **DragonUI:** With DragonUI installed, the **Theme** menu in the title bar offers a DragonUI theme: metal-framed
  windows on rock, red buttons, and DragonUI's own dropdowns, checkboxes and scroll bars.
- **Cognac:** Scroll bars have a gold capsule for their thumb, and button labels sit centered on their plates.
- **A Missing Theme Stays Picked:** If a theme you picked comes from another addon, such as DragonUI, and that addon
  is off for a session, Rotation Assist draws its default theme meanwhile and goes back to yours once it's back.
  Hovering the **Theme** menu says so.
- **Themes from Other Addons:** Theme pack addons can add their own themes to the **Theme** menu.

### Menus

- **When Met:** The action editor's **When Met** menu lists **Jump Ahead** and **Stay in Place** under a When Met
  heading; the closed dropdown still reads "When Met: ...".
- **Menus Fit Their Choices:** Dropdown menus grow to fit their longest choice instead of cutting it off.
- **Dropdown Tooltips:** Hovering a dropdown shows its choice in a tooltip only when the choice is cut off.

## 1.9.0

### Triggers and Conditions

- **Build Them from Rows:** **Add** (or **Edit**) beside **Trigger** or **Conditions** opens a sheet where each
  condition is a row of choices instead of typed syntax. A box holds conditions that must all hold, **+ And** adds
  one, and **+ Or** adds a box that will do instead. **Edit as Text** still takes the old syntax.
- **Picking Names:** the name box searches your spellbook and the auras on you and your target, or takes any name you
  type.
- **Plain-English Readback:** the Actions tab says what each trigger and condition means, such as "When your health is
  50% or less and you have Berserker Rage." Names use the game's spelling, and names the game knows are colored, so a
  typo stands out. Hover a readback to see all of it.
- **When Met:** Keep Its Place is now a **When Met** choice beside the trigger: **Jump Ahead** (as before) or **Stay in
  Place**. Under it, the pane names the spells a met trigger goes ahead of.
- **Grouped Menus:** the kinds of trigger and condition are sorted under headings (On You, On the Target, The Fight;
  The Unit, You, and so on). A menu too tall for your screen opens in columns.
- **Ground Spells:** conditions understand `@ploc`, `@cur` and `@tloc` and list Ground at Your Target.

### Actions Tab

- **Spell Name Suggestions:** typing a spell in the Add box or a Sequence's spell list shows matching spells from your
  spellbook. **Tab** or **Enter** takes the highlighted one.
- **Clearer Layout:** each action's details are in Conditions, Trigger and Options sections, with the Add or Edit
  button on the section's heading.
- **Lists:** the action list and the rotation list use the scroll bar's space when there's nothing to scroll.
- **Shorter Tooltips:** tooltips and hints throughout are shorter, and their examples no longer belong to one class.

## 1.8.1

### Fixes

- **UI Scale Addons:** With an addon that sets its own UI scale, such as DragonUI, Rotation Assist's windows came up
  at the wrong size after a login or reload until Snap to Pixels was toggled. They now follow the UI scale whenever it
  changes.
