# Little Later — Design guide (v3.0 "Sky")

Save it now. Get back to it later.

Little Later is an Android app (plus a Chrome extension and a website) for saving links, reminders and to-dos, and getting them back at the right time. Links come first; reminders and to-dos support them. A small orange buddy, **Lil**, grows as you finish things.

This is the design system for version 3.0, "Sky". It is built from the real app code. If something here disagrees with the app, the app wins: tell the owner, then fix this file.

## How to use this file

This one file is self-contained: rules, every token, and every component spec. Attach it to any AI tool or hand it to a designer or developer.

Building a screen, a web page, a store graphic or a social post for Little Later:

1. Use the colour tokens by name (`ink`, `ink-3`, `surface`, `solid`…), never new hex values.
2. Use Geist (400 / 500 / 600) and Geist Mono 500 only. The files are in `fonts/`.
3. Follow the five rules below. They are what make it look like Little Later and not like a template.
4. Copy Lil and the logo from `assets/`. Never redraw them.

## The five rules

1. **Three text levels, no more.** `ink` for the thing you read first, `ink-2` (66%) for supporting text, `ink-3` (46%) for placeholders, times, counts and "See all". If everything is loud, nothing is.
2. **One solid button per screen.** The `solid` fill (navy in light, off-white in dark) goes on the single most important action. Everything else is a ghost button (`chip` fill) or plain text.
3. **Calm surfaces.** White cards on Sky paper, 1px `line` border, big rounded corners. No gradients on text or buttons, no heavy shadows, no coloured left borders, no emoji in the UI.
4. **Colour means something.** Sky blue (`accent`) for small accents. Orange belongs to Lil and the streak flame only. The four pastel tiles (mint, peach, lavender, sky) are for to-do and reminder tiles on Home.
5. **Short words.** Sentence case. Say what happens: "Bring it back", "No reminder", "3 things waiting". No explanations of what the user can already see.

## Colour

Two themes. **Light (Sky)** is the default. **Dark** is soft black (#0E0E10), never navy, and is switched in Profile.

| Role | Light | Dark | Use |
|---|---|---|---|
| `bg` | #F1F5FB | #0E0E10 | Screen background |
| `surface` | #FFFFFF | #1A1A1D | Cards, sheets, dock |
| `ink` | #14203A | #F2F2F3 | Main text |
| `ink-2` | ink at 66% | ink at 66% | Supporting text, section headings |
| `ink-3` | ink at 46% | ink at 46% | Placeholders, meta, "See all" |
| `line` | ink at 8% | white at 7% | 1px borders |
| `chip` | ink at 5% | white at 6.5% | Soft fills: chips, ghost buttons, inputs |
| `solid` / `on-solid` | #14203A / #FFF | #F2F2F3 / #0E0E10 | The one primary action |
| `accent` | #2463AE | #9CCAFF | Small blue accents: a time, Undo |
| `lil` | #FF8A4E | same | Lil and the logo only |
| `flame` | #FF7A3D | same | The streak only |

Light-mode screens get one soft radial `glow` (#D6E5FB) in the top-left corner. That is the only "effect".

Contrast: `ink` and `ink-2` pass 4.5:1 in both themes. `ink-3` is about 3:1 on purpose: it is for text you can skip (placeholders, timestamps). Never put an instruction or a button label in `ink-3`.

## Type

Geist for everything, Geist Mono only for the small uppercase time label on link cards.

| Style | Size / weight | Where |
|---|---|---|
| display | 36 / 600, -0.04em | Home headline: "3 things **waiting**" (second part in `ink-3`) |
| title-1 | 32 / 600, -0.035em | Screen titles: Saved, Folders, Profile |
| title-2 | 23 / 600 | Focus card title |
| title-3 | 20 / 600 | Sheet titles |
| body | 15 / 400 | Reading text, greeting (`ink-2`) |
| label | 15 / 500 | Row titles, ghost buttons |
| button | 15 / 600 | The solid button |
| section | 13.5 / 500, `ink-2` | Section headings. Sentence case, never uppercase |
| meta | 13 / 400, `ink-3` | Times, sources, counts |

Weights: 400 to read, 500 for labels and buttons, 600 for titles. Never 700+.

## Space and shape

- Screen side margin 16px; text blocks inset 20–24px. Gaps step 4, 8, 12, 16, 24, 32.
- Corners are generous and get bigger as things get bigger: inputs 16, bento tiles 26, the focus card 30, sheets 34, buttons and chips fully round.
- Tap targets are at least 44px. Buttons 52px (56 on the card and in sheets), chips 38px, round icon buttons 46px, dock buttons 62px.

## Motion

Motion is soft and physical, never flashy.

- **Press:** everything tappable scales to .96 for 160ms.
- **Sheets** rise from the bottom in 460ms (`ease-smooth`) while the background tints; they go down in 340ms.
- **Menu:** the dock morphs into a panel in 550ms with a small overshoot (`ease-spring`). The background blur (10px) and tint grow together, never pop.
- **Done:** the focus card flies up and tilts away in 300ms (`ease-exit`), the next card rises from .92 to full size with a spring. A toast pill with **Undo** appears above the dock.
- Respect reduced motion: swap movement for a fade.

## Layout of the app

- **Home:** logo top-left (opens Lil's journey), streak chip top-right, greeting in `ink-2`, the headline "N things waiting", the save bar ("Paste a link or type a reminder"), then the focus card (Later / Open / Done), then bento tiles for to-dos and reminders, then "Saved for later".
- **Navigation:** a floating dock with two buttons: the mic, and a 4-square menu that opens Saved, Folders, Profile and Notifications. Inner screens have a round back button that returns Home.
- **Saving:** one sheet for Link, Reminder and To-do, always the same height. Sections: the field, "Bring it back" (In 1 hour / Tonight / Tomorrow / Weekend / Pick / None), Repeat, Folder (Work, Hobby, Random; Random is the default), Note. Cancel and Save.
- **Views:** Saved and folders switch between list, grid and big cards.

## Voice

Warm, short, plain. Like a friend holding something for you.

| Do | Don't |
|---|---|
| Bring it back | Schedule a reminder notification |
| No reminder | Just save (optional) |
| 3 things waiting | You have 3 pending items in your queue |
| Done | Task marked as completed successfully! |
| The mic is busy. Tap it to try again | Error: speech recognizer unavailable |

No exclamation marks in the UI except Lil's speech. No emoji in the UI.

## Lil

Lil is a flat, round orange buddy who sits **on** a line, with two dark eyes. He is the logo and the mascot.

- Use the SVG files in `assets/Lil` and `assets/Logo`. Never redraw, never make him 3D, never add a gradient other than his own.
- Lil always sits on the line; the line never cuts through him.
- Poses: idle, happy, listen (the mic), wow, sleep, plus outfits (scarf, headphones, crown) bought with hearts.
- Lil is for moments: onboarding, empty states, the journey, the mic. Not on every screen.
- No festival outfits or themes unless the owner asks for them.

## Icons

Thin rounded line icons, 1.8px stroke at 24px, `ink-2` in rows and `ink` when active. One family only. No filled icon sets, no emoji.

## Website

The website uses the same tokens and Geist. Links are the hero: lead with saving links, then reminders and to-dos. The download buttons (APK and Chrome extension) are the one solid action per section. Screenshots sit in a navy phone frame on Sky paper.

## All tokens (copy-paste CSS)

Geist is free on Google Fonts (`Geist`, `Geist Mono`), weights 400, 500, 600.

```css
:root, [data-theme="light"] {
  --bg: #f1f5fb; /* Page / screen background. Light: cool Sky paper. Dark: soft black, never navy. */
  --surface: #ffffff; /* Cards, sheets, the dock, list groups. Sits on bg with a 1px line border. */
  --surface-2: #e8eef7; /* Sunken areas and the selected-tab track; rarely needed. */
  --ink: #14203a; /* Text level 1: titles, item names, the main words. 15.6:1 on bg (light), 17:1 (dark). */
  --ink-2: rgba(20,32,58,.66); /* Text level 2: secondary text, section headings, greeting, icons in rows. ~5.6:1 on bg. */
  --ink-3: rgba(20,32,58,.46); /* Text level 3: placeholders, times and meta, 'See all', inactive tabs. ~3:1 on bg: below 4.5:1 by choice, so never use it for anything you must read to act. */
  --line: rgba(20,32,58,.08); /* 1px borders on surface cards, row dividers, outline chips. */
  --chip: rgba(20,32,58,.05); /* Soft fill: unselected chips, ghost buttons, inputs, round icon buttons. */
  --solid: #14203a; /* THE one solid thing on a screen: primary button, selected chip, menu button, toast. Light: navy. Dark: off-white. */
  --on-solid: #ffffff; /* Text and icons on solid. */
  --accent: #2463ae; /* Sky blue for small accents only: a time, a link, Undo in the toast (dark: on navy use #9ccaff). Never a big fill. */
  --accent-soft: rgba(36,99,174,.12); /* Tint behind an accent word or a highlighted range in typed text. */
  --glow: #d6e5fb; /* The single soft radial glow top-left of a screen. Light only really shows. */
  --scrim: rgba(20,32,58,.16); /* Behind the open menu (with a 10px blur) and behind sheets. */
  --lil: #ff8a4e; /* Lil's body, Juicy orange. Brand colour: the logo, the mascot, the pulse when the mic listens. Not for buttons or text. */
  --lil-light: #ffdcc0; /* Top of Lil's body gradient and his cheeks. */
  --lil-deep: #ff8547; /* Bottom of Lil's body gradient. */
  --lil-ink: #1c1a33; /* Lil's eyes and mouth. */
  --flame: #ff7a3d; /* Streak flame (outer). Only the streak uses it. */
  --flame-core: #ffd36b; /* Streak flame (inner). */
  --heart: #ff6b5b; /* Hearts in Lil's journey. */
  --danger: #d64545; /* Delete confirmations and real errors only. */
  --tile-mint: #d7f1e6; /* To-do list tile #1 background (Home bento). */
  --tile-mint-ink: #11392f; /* Text on tile-mint. */
  --tile-peach: #fde6d8; /* To-do tile #2, hearts card. */
  --tile-peach-ink: #5e2a12; /* Text on tile-peach. */
  --tile-lavender: #e3e5ff; /* Tile #3. */
  --tile-lavender-ink: #252b70; /* Text on tile-lavender. */
  --tile-sky: #dceafb; /* Tile #4, reminder icon squares. */
  --tile-sky-ink: #143a62; /* Text on tile-sky. */
  --sky-50: #f2f8ff; /* Sky scale, for illustrations and the website. UI uses the named tokens above. */
  --sky-100: #e4f0ff; /* Sky scale. */
  --sky-200: #cfe3ff; /* Sky scale. */
  --sky-300: #a9ceff; /* Sky scale. */
  --sky-400: #7db4f5; /* Sky scale. */
  --sky-500: #4f95e6; /* Sky scale. */
  --sky-600: #2f78d0; /* Sky scale. */
  --sky-700: #2463ae; /* Sky scale = accent (light). */
  --sky-800: #1e4e89; /* Sky scale. */
  --sky-900: #16233d; /* Sky scale, close to ink. */
}
[data-theme="dark"] {
  --bg: #0e0e10;
  --surface: #1a1a1d;
  --surface-2: #222226;
  --ink: #f2f2f3;
  --ink-2: rgba(242,242,243,.66);
  --ink-3: rgba(242,242,243,.46);
  --line: rgba(255,255,255,.07);
  --chip: rgba(255,255,255,.065);
  --solid: #f2f2f3;
  --on-solid: #0e0e10;
  --accent: #9ccaff;
  --accent-soft: rgba(156,202,255,.14);
  --glow: rgba(255,255,255,.035);
  --scrim: rgba(0,0,0,.45);
  --lil: #ff8a4e;
  --lil-light: #ffdcc0;
  --lil-deep: #ff8547;
  --lil-ink: #1c1a33;
  --flame: #ff7a3d;
  --flame-core: #ffd36b;
  --heart: #ff6b5b;
  --danger: #ff6b6b;
  --tile-mint: #142a24;
  --tile-mint-ink: #c4efdf;
  --tile-peach: #2b1d15;
  --tile-peach-ink: #ffd5bd;
  --tile-lavender: #1d1f38;
  --tile-lavender-ink: #d3d6ff;
  --tile-sky: #15212f;
  --tile-sky-ink: #cfe3ff;
  --shadow-card: 0 12px 28px -20px rgba(0,0,0,.9);
  --shadow-photo: 0 26px 46px -26px rgba(0,0,0,.9);
  --shadow-float: 0 18px 40px -16px rgba(0,0,0,.6);
}
:root {
  --space-1: 4px; /* Icon to tiny text, chip inner gaps. */
  --space-2: 8px; /* Gap between buttons, chips, bento tiles (10px for tiles is fine). */
  --space-3: 12px; /* Section heading to its content; padding inside small tiles. */
  --space-4: 16px; /* Screen side margin (16) and card padding. */
  --space-5: 20px; /* Larger card padding, text inset from screen edge (20–24). */
  --space-6: 24px; /* Between header blocks; sheet padding. */
  --space-8: 32px; /* Between Home sections (28–32). */
  --radius-sm: 10px; /* Selected tab inside a segmented control, small icon squares. */
  --radius-md: 14px; /* Segmented track, step rows, avatars-in-squares. */
  --radius-lg: 16px; /* Inputs, time tiles, toast-free fields, note box. */
  --radius-xl: 20px; /* Save bar, list thumbnails group, stat tiles. */
  --radius-2xl: 22px; /* Grouped list (settings), menu tiles. */
  --radius-3xl: 26px; /* Bento tiles on Home (to-do, reminder). */
  --radius-card: 30px; /* The focus card on Home. */
  --radius-sheet: 34px; /* Bottom sheets and the open menu panel (32–36). */
  --radius-pill: 999px; /* Buttons, chips, the dock, the toast, the streak chip. */
  --touch-min: 44px; /* Smallest tap target, always. */
  --chip-h: 38px; /* Pill chips. */
  --button-h: 52px; /* Primary and ghost buttons (56px on the focus card and sheets). */
  --round-btn: 46px; /* Round icon buttons (44 for back). */
  --dock-btn: 62px; /* Mic and menu buttons in the dock. */
  --dur-press: 160ms; /* Press scale (to .96) on any tappable. */
  --dur-fast: 200ms; /* Chip and toggle colour changes, fades. */
  --dur-scrim: 320ms; /* Menu blur + tint growing in. */
  --dur-sheet: 460ms; /* Sheet rising (340ms going down). */
  --dur-morph: 550ms; /* Dock morphing into the menu panel. */
  --ease-spring: cubic-bezier(.3,1.25,.4,1); /* Morphs, toast arriving, next card rising: a small overshoot. */
  --ease-smooth: cubic-bezier(.2,.9,.25,1); /* Sheets and screens sliding in. */
  --ease-exit: cubic-bezier(.55,0,.85,.35); /* Things leaving: a card flying off on Done, sheets going down. */
  --shadow-card: inset 0 1px 0 rgba(255,255,255,.9), 0 12px 28px -20px rgba(30,60,120,.35);
  --shadow-photo: 0 26px 46px -26px rgba(30,30,60,.6);
  --shadow-float: 0 18px 40px -16px rgba(20,32,58,.18);
  --font-sans: Geist, system-ui, sans-serif;
  --font-mono: "Geist Mono", ui-monospace, monospace;
}
```

### Type scale

| Style | Size | Line | Weight | Tracking | Use |
|---|---|---|---|---|---|
| display | 36px | 39px | 600 | -0.04em | Home headline. Second half in ink-3: '3 things' ink, 'waiting' ink-3. |
| title-1 | 32px | 34px | 600 | -0.035em | Screen titles: Saved, Folders, Profile. Onboarding (second line ink-3). |
| title-2 | 23px | 28px | 600 | -0.025em | Focus card title, detail title. |
| title-3 | 20px | 25px | 600 | -0.02em | Sheet titles: Bring it back, Move to folder. |
| body-lg | 16px | 24px | 400 | 0 | Text you type: inputs, the save bar field. |
| body | 15px | 22px | 400 | 0 | Reading text, greeting (ink-2), row titles (500). |
| label | 15px | 20px | 500 | 0 | Ghost buttons, row titles, chips at 14px. |
| button | 15px | 20px | 600 | 0 | Primary (solid) button only. |
| section | 13.5px | 18px | 500 | 0 | Section headings, sentence case, ink-2. Never uppercase, never bold. |
| meta | 13px | 18px | 400 | 0 | Times, counts, sources, 'See all': ink-3. |
| small | 12px | 16px | 400 | 0 | Tile footers, helper lines under a row. |
| mono-label | 11px | 14px | 500 | 0.12em | Uppercase time label on a link card only (on photos). |

## Components

### Button

Buttons are pills; there is only ONE solid button on a screen.

- **solid**: `solid` fill, `on-solid` text, 15/600. The single main action (Done, Save, Download).
- **ghost**: `chip` fill, `ink` text, 15/500. Everything else (Later, Cancel in sheets).
- **text**: no fill, `ink-2`. Lowest priority.
- **round**: 46px circle, `chip` fill, one icon. Open, back, close.
- Height 52 (56 on the focus card and in sheets). Press scales to .96 in 160ms. Disabled is 40% opacity.
- Labels are one or two words, sentence case, no icons inside text buttons.

### Chip

Pill chips filter a list or pick one option (folders, repeat).

- 38px tall, 13/500. Unselected: 1px `line` border, `ink-2` text. Selected: `solid` fill, `on-solid` text.
- One row, scrolls sideways when it overflows; never wraps to two lines on mobile.
- Folder chips end with a "+ New" chip.

### SegTabs

Segmented tabs switch the mode of one thing (Link / Reminder / To-do, Light / Dark, Reminders / To-do list in the mic).

- Track: `chip` fill, radius 14, 4px padding. Selected segment: `surface` with a hairline shadow, `ink`. Others: `ink-3`.
- Two or three segments, one word each.

### SaveBar

The save bar on Home: the fastest way in. Tapping it opens the save sheet from the bottom.

- `surface`, 1px `line`, radius 20, 58px tall. Placeholder in `ink-3` (low opacity on purpose), icons in `ink-3`.
- The placeholder says what you can do, nothing else.

### TimeTiles

The "Bring it back" row in the save sheet. Same in Link, Reminder and To-do.

- 94×74 tiles, radius 16, `chip` fill. Selected: `surface` with a 1.5px `ink` border.
- Name in 14/500 `ink`, the actual time in 12 `ink-3`.
- Order never changes: In 1 hour, Tonight, Tomorrow, Weekend, Pick, None. Typed times ("25 aug 5pm") select Pick and fill it in.

### FocusCard

The one thing waiting right now, on Home. The heart of the app.

- `surface`, radius 30, 20px padding. Time label in Geist Mono 11, uppercase, `ink-3`. Title `title-2`. Source and age in `meta`.
- Actions: **Later** (ghost), **Open** (round), **Done** (solid, fills the rest).
- Done: the card flies up and tilts away (300ms, `ease-exit`), the next card rises from .92 (spring), and a toast with Undo appears.
- A link with a photo shows the photo full-bleed with the text on a dark scrim; it uses `shadow-photo`.

### BentoTile

Pastel tiles for to-do lists and reminders on Home.

- Radius 26, 16px padding. Colours rotate mint, peach, lavender, sky; text uses the matching `-ink` token (never plain `ink`).
- Title 17/600, one line of detail, a footer in 12px (count left, or repeat).
- Pastels are only for these tiles and the hearts card. Never for buttons.

### ListRow

Grouped rows for settings and lists (Profile, folder contents).

- `surface` group, radius 22, rows divided by 1px `line`. Icon in `ink-2`, title 15/500 `ink`, current value in `meta` (`ink-3`), chevron when it opens something.
- No subtitle unless it says something the title cannot.

### Sheet

Bottom sheets hold every create and edit flow.

- `surface`, top corners 34, a 38×5 grabber. Rises in 460ms (`ease-smooth`) with the `scrim`; drops in 340ms.
- The save sheet is the same height for Link, Reminder and To-do; the middle scrolls.
- Sections: field, Bring it back, Repeat, Folder, Note. Section labels use `section` style.
- Ends with Cancel (ghost) and Save (solid). A folder is always selected; Random by default.

### MenuDock

The floating navigation: two buttons, bottom centre.

- **Mic** (`chip`) opens voice capture. **Menu** (`solid`, 4 squares) morphs the dock into a panel with Saved, Folders, Profile and Notifications.
- Morph: 550ms, `ease-spring`. Background blur (10px) and `scrim` tint grow together.
- 62px buttons, dock is a `surface` pill with `shadow-float`. Hidden while the keyboard is open and inside a shared-folder chat.

### Toast

Short feedback after an action, with Undo instead of "Are you sure?".

- A `solid` pill above the dock, 48px. Text 14/500 `on-solid`; Undo in Sky.
- Arrives with a spring, leaves after 3 seconds. Two to four words: "Done", "Tomorrow, 9:00 am", "Saved to Work".

### Streak

The streak chip, top-right on Home.

- `surface` pill, 1px `line`, the two-tone flame (`flame`, `flame-core`) and the number in 15/600.
- The only orange outside Lil. Tapping it opens Lil's journey.

### Reference CSS

A working implementation of every component above, using only the tokens:

```css
/* Little Later components. Uses tokens.css variables only. */
.ll{font-family:var(--font-sans);color:var(--ink);-webkit-font-smoothing:antialiased}
.ll *{box-sizing:border-box}
.ll-row{display:flex;gap:var(--space-2);align-items:center;flex-wrap:wrap}
.ll-btn{height:var(--button-h);padding:0 22px;border-radius:var(--radius-pill);border:0;font:500 15px/1 var(--font-sans);display:inline-flex;align-items:center;justify-content:center;gap:8px;cursor:pointer;transition:transform var(--dur-press) var(--ease-smooth)}
.ll-btn:active{transform:scale(.96)}
.ll-btn:focus-visible,.ll-chip:focus-visible,.ll-round:focus-visible{outline:2px solid var(--accent);outline-offset:2px}
.ll-btn.solid{background:var(--solid);color:var(--on-solid);font-weight:600}
.ll-btn.ghost{background:var(--chip);color:var(--ink)}
.ll-btn.text{background:none;color:var(--ink-2)}
.ll-btn[disabled]{opacity:.4;pointer-events:none}
.ll-round{width:var(--round-btn);height:var(--round-btn);border-radius:50%;border:0;background:var(--chip);color:var(--ink);display:inline-grid;place-items:center;cursor:pointer}
.ll-chip{height:var(--chip-h);padding:0 14px;border-radius:var(--radius-pill);font:500 13px/1 var(--font-sans);display:inline-flex;align-items:center;gap:6px;border:1px solid var(--line);background:none;color:var(--ink-2);cursor:pointer}
.ll-chip.on{background:var(--solid);color:var(--on-solid);border-color:transparent}
.ll-seg{display:inline-flex;padding:4px;border-radius:var(--radius-md);background:var(--chip);gap:2px}
.ll-seg button{height:32px;padding:0 16px;border:0;border-radius:var(--radius-sm);background:none;font:500 14px/1 var(--font-sans);color:var(--ink-3);cursor:pointer}
.ll-seg button.on{background:var(--surface);color:var(--ink);box-shadow:0 1px 2px rgba(0,0,0,.06)}
.ll-card{background:var(--surface);border:1px solid var(--line);border-radius:var(--radius-card);padding:var(--space-5)}
.ll-savebar{display:flex;align-items:center;gap:12px;height:58px;padding:0 18px;background:var(--surface);border:1px solid var(--line);border-radius:var(--radius-xl);color:var(--ink-3);font:400 15px/1 var(--font-sans)}
.ll-savebar .grow{flex:1}
.ll-meta{font:400 13px/18px var(--font-sans);color:var(--ink-3)}
.ll-sec{font:500 13.5px/18px var(--font-sans);color:var(--ink-2)}
.ll-tile{border-radius:var(--radius-3xl);padding:16px;min-height:150px;display:flex;flex-direction:column;gap:6px}
.ll-tile .t{font:600 17px/22px var(--font-sans)}
.ll-tile .s{font:400 12px/16px var(--font-sans);opacity:.72;margin-top:auto}
.ll-tile.mint{background:var(--tile-mint);color:var(--tile-mint-ink)}
.ll-tile.peach{background:var(--tile-peach);color:var(--tile-peach-ink)}
.ll-tile.lavender{background:var(--tile-lavender);color:var(--tile-lavender-ink)}
.ll-tile.sky{background:var(--tile-sky);color:var(--tile-sky-ink)}
.ll-dock{display:inline-flex;gap:8px;padding:7px;border-radius:var(--radius-pill);background:var(--surface);border:1px solid var(--line);box-shadow:var(--shadow-float)}
.ll-dock button{width:var(--dock-btn);height:var(--dock-btn);border-radius:50%;border:0;display:grid;place-items:center;cursor:pointer}
.ll-dock .mic{background:var(--chip);color:var(--ink)}
.ll-dock .menu{background:var(--solid);color:var(--on-solid)}
.ll-toast{display:inline-flex;align-items:center;gap:18px;height:48px;padding:0 8px 0 20px;border-radius:var(--radius-pill);background:var(--solid);color:var(--on-solid);font:500 14px/1 var(--font-sans);box-shadow:var(--shadow-float)}
.ll-toast b{color:var(--accent);font-weight:600;padding:0 12px}
[data-theme="light"] .ll-toast b{color:#9ccaff}
[data-theme="dark"] .ll-toast b{color:#2463ae}
.ll-sheet{background:var(--surface);border-radius:var(--radius-sheet) var(--radius-sheet) 0 0;padding:10px 16px 20px;border:1px solid var(--line);border-bottom:0}
.ll-grab{width:38px;height:5px;border-radius:9px;background:var(--line);margin:0 auto 14px}
.ll-timetile{width:94px;height:74px;border-radius:var(--radius-lg);background:var(--chip);padding:10px 12px;display:flex;flex-direction:column;justify-content:space-between;border:1.5px solid transparent;cursor:pointer}
.ll-timetile .a{font:500 14px/18px var(--font-sans);color:var(--ink)}
.ll-timetile .b{font:400 12px/16px var(--font-sans);color:var(--ink-3)}
.ll-timetile.on{border-color:var(--ink);background:var(--surface)}
.ll-list{background:var(--surface);border:1px solid var(--line);border-radius:var(--radius-2xl);overflow:hidden}
.ll-list .r{display:flex;align-items:center;gap:12px;padding:14px 16px;border-top:1px solid var(--line);color:var(--ink);font:500 15px/20px var(--font-sans)}
.ll-list .r:first-child{border-top:0}
.ll-list .r .grow{flex:1}
.ll-list .r svg{color:var(--ink-2)}
.ll-streak{display:inline-flex;align-items:center;gap:6px;height:38px;padding:0 14px 0 10px;border-radius:var(--radius-pill);background:var(--surface);border:1px solid var(--line);font:600 15px/1 var(--font-sans)}
.ll-ico{width:22px;height:22px;fill:none;stroke:currentColor;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round}
```

## Checklist before you ship anything

- Only token colours; light and dark both checked.
- One solid button on the screen.
- Text uses ink / ink-2 / ink-3 and nothing in ink-3 is needed to act.
- Geist 400/500/600 only; sentence case; no emoji, no exclamation marks.
- Corners from the radius scale; tap targets 44px or more.
- Lil and the logo copied from the files, never redrawn; sitting on the line.
- Links lead; reminders and to-dos support.
