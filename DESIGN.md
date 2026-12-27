---
name: Mobile Assistant
description: Plain words become checked, filed labels kept on the phone.
colors:
  archival-board: "#F4F5F0"
  label-white: "#FFFFFF"
  green-black-ink: "#1F2A24"
  muted-ink: "#545E57"
  pressed-leaf: "#2E4A25"
  leaf-container: "#D3DDC8"
  hairline: "#D6DBD1"
  dashed-pending: "#8A948C"
  filing-red: "#B0352A"
  kind-event-slate: "#3F6383"
  kind-task-leaf: "#4A6B35"
  kind-expense-sepia: "#8A6238"
  kind-memory-plum: "#7A4A6C"
  kind-document-teal: "#34706A"
  kind-note-olive: "#66664A"
  night-board: "#121614"
  night-label: "#1C211E"
  night-ink: "#E2E7E0"
  night-leaf: "#B2CF9C"
typography:
  headline:
    fontFamily: "Atkinson, sans-serif"
    fontSize: "28sp"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "-0.4px"
  title:
    fontFamily: "Atkinson, sans-serif"
    fontSize: "22sp"
    fontWeight: 700
    lineHeight: 1.3
  body:
    fontFamily: "Atkinson, sans-serif"
    fontSize: "16sp"
    fontWeight: 400
    lineHeight: 1.5
  label:
    fontFamily: "Atkinson, sans-serif"
    fontSize: "14sp"
    fontWeight: 700
    lineHeight: 1.3
  typed-key:
    fontFamily: "CourierPrime, monospace"
    fontSize: "11.5sp"
    fontWeight: 700
    lineHeight: 1.6
    letterSpacing: "0.9px"
  figures:
    fontFamily: "Atkinson, sans-serif"
    fontSize: "16sp"
    fontWeight: 700
    fontFeature: "tnum"
rounded:
  stamp: "3px"
  sm: "6px"
  md: "12px"
  lg: "16px"
  sheet: "28px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "16px"
  lg: "24px"
  xl: "32px"
components:
  specimen-label:
    backgroundColor: "{colors.label-white}"
    textColor: "{colors.green-black-ink}"
    rounded: "{rounded.md}"
    padding: "12px 12px 8px 16px"
  button-primary:
    backgroundColor: "{colors.pressed-leaf}"
    textColor: "{colors.label-white}"
    typography: "{typography.label}"
    height: "48px"
    padding: "12px 20px"
  button-outlined:
    textColor: "{colors.green-black-ink}"
    typography: "{typography.label}"
    height: "48px"
    padding: "12px 20px"
  nav-indicator:
    backgroundColor: "{colors.leaf-container}"
    textColor: "{colors.green-black-ink}"
  row-card:
    backgroundColor: "{colors.label-white}"
    rounded: "{rounded.md}"
---

# Design System: Mobile Assistant

## Overview

**Creative North Star: "The Specimen Label"**

A herbarium files every pressed plant with a small typed label: what it is, when and where it was collected, and a number once it is accessioned. Mobile Assistant does the same with whatever you say. A request comes back as a label you can read in one glance and correct before anything is saved; once you confirm it, it is filed. The world lends only type, palette, density and that one move. Structure, navigation and controls stay standard Material 3, so an Android user knows where everything is before they notice the world.

The app rejects the category default (near-black with a glowing teal "AI" accent) and the white chatbot clone. Light is the default because the app is used on the go in daylight; dark is a full second scheme, not an inversion.

**Key Characteristics:**
- Pale archival board, white labels, green-black ink.
- Typewriter capitals for field keys only; everything else uses one humanist sans.
- Each kind of item owns a colour, which appears only on its small swatch.
- Waiting is drawn as a dashed outline and filed as a solid one, so state never depends on colour alone.

## Colors

A restrained ground with six kind colours and one stamp red that each do a single job.

### Primary
- **Pressed Leaf** (#2E4A25): filled buttons, the FAB, focus rings and switches. In the night scheme it becomes #B2CF9C.
- **Leaf Container** (#D3DDC8): the navigation indicator, selected segments and the avatar.

### Tertiary
- **Filing Red** (#B0352A): the FILED stamp and the step-row FILED mark. Never used for errors, which take Material `error`.

### Kind colours (swatches only)
- **Slate** (#3F6383) for events, **Leaf** (#4A6B35) for tasks, **Sepia** (#8A6238) for expenses, **Plum** (#7A4A6C) for memories, **Grey-teal** (#34706A) for documents, and **Olive** (#66664A) for notes. Each has a lighter night counterpart in `Specimen` (lib/core/theme/app_theme.dart).

### Neutral
- **Archival Board** (#F4F5F0): the screen ground. **Label White** (#FFFFFF): labels, row cards and the input pill.
- **Green-black Ink** (#1F2A24) for text, **Muted Ink** (#545E57) for secondary text (6:1 on the board), **Hairline** (#D6DBD1) for dividers and card borders, and **Dashed Pending** (#8A948C) for the outline of a label that is waiting.

### Named Rules
**The Swatch Rule.** A kind colour appears only on its 24–28 dp swatch. It never tints a card, a border or text.
**The One Red Rule.** Red means filed; errors use Material `error` and `errorContainer`.

## Typography

**Sans:** Atkinson Hyperlegible Next (bundled in assets/fonts; 400, 600, 700). It is built for legibility, and its slashed zero keeps times and amounts unambiguous.
**Typed:** Courier Prime Bold, used only for label field keys (WHAT, WHEN, WHERE, NOTE, FROM), section headers and stamps. It is never used for sentences.

### Hierarchy
- **Headline** (700, 28/24sp): screen-level statements such as the empty chat and the lock screen.
- **Title** (700, 22sp): app bar titles. **Title Medium** (700, 16sp): label WHAT values and row titles.
- **Body** (400, 16sp, line height 1.5): messages and list rows. **Body Medium** (14sp, muted): supporting text.
- **Label** (700, 14sp): buttons. **Typed key** (Courier Prime 700, 11.5sp, +0.9 tracking): keys and section headers, always in capitals.
- **Figures:** times and amounts use `FontFeature.tabularFigures()` and are right-aligned wherever they sit in a row.

## Layout

- An 8 dp grid with 16 dp screen gutters. A section header has 24 dp above it and 8 dp below.
- Lists are dense rows inside one white card per group, separated by inset dividers, not a stack of separate cards.
- Every touch target is at least 48 dp. Type is set in sp and follows the system font scale; label actions wrap to the right at large scales.

## Elevation & Depth

Flat, with two layers only: the board and the label. No shadows (the FAB and the nav bar are at elevation 0). Depth comes from the tonal step between board and label plus a 1 dp hairline border.

**The Two-Ply Rule.** Nothing sits above a label except system sheets and dialogs.

## Shapes

- Labels and row cards: 12 dp. Sheets and dialogs: 28 dp top corners. Buttons: stadium. Swatches: a quarter of their size. Task marks: 3 dp squares. Stamps: 3 dp with a −2° tilt.
- Outlines are 1.5 dp: dashed (6 on, 4 off) while waiting, solid once filed.

## Components

- **Specimen label** (lib/shared/widgets/specimen.dart, action_confirmation_card.dart). The signature component. The header holds the swatch and the typed kind on the left, with NOT FILED (or PLEASE CHECK, in amber, when confidence is below 0.6) on the right. Below a hairline are the typed key/value rows. Actions sit at the foot, right-aligned: Discard (text), Edit (outlined) and the kind's verb (filled: Add to calendar, Add task, Log expense, Remember, Save).
- **Filing motion.** On confirm, over 900 ms: the dashes close over the first 45%, the outline darkens to ink, and the red FILED hh:mm stamp scales from 1.35 to 1 with easeOutBack. The label is then handed off, and the slot collapses with a size, fade and 8% slide. With "remove animations" on, it switches instantly.
- **Step row** (agent_action_card.dart): a one-line white row with a swatch, a spinner while running, and FILED (red) or DONE (muted) once finished.
- **Task row.** A 20 dp square mark (hollow when open; filled ink with a check when done, plus a struck-through, muted title). Due time is right-aligned in tabular figures, in critical red when overdue. HIGH and URGENT appear as typed marks, and swiping removes the task with an Undo.
- **Navigation:** a Material 3 NavigationBar (Chat, Tasks, Vault, Settings) with a leaf-container indicator. Conversations live in a NavigationDrawer.
- **Input pill:** a white pill with a hairline border holding attach, the text field and mic or send (filled). While listening, the border turns red and the button becomes Stop.

## Do's and Don'ts

- **Do** use the swatch and the typed kind once each; don't also write the kind in the title.
- **Do** keep typed capitals to keys, headers and stamps.
- **Don't** add gradients, glows or coloured shadows, or put a side stripe on a card.
- **Don't** introduce a second display face, or emoji standing in for icons.
- **Don't** pick the theme by category; light stays the default.
