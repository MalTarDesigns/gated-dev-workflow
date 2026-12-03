---
name: design-critique
description: Audit an already-built page or component against the ways AI-generated design reads as generic, then fix what the audit finds. Use when a built UI looks plain, flat, templated, or "fine but boring", when the user says it looks AI-generated or asks to make it more beautiful or exciting, or as a self-check before showing a client generated UI. Works from live screenshots, not source.
---

# Design critique

Judge a page the way a client does: by looking at it. This skill is a repeatable audit for UI that
already exists and does not land, plus the loop for fixing it.

Use the `frontend-design:frontend-design` skill, if available, when choosing a direction before writing code. Use this when code exists and
the result reads as templated. They compose: an audit here often ends in a direction change there.

## Why generated UI reads as generic

Models reproduce the statistical centre of their training data, so an unguided design converges on
the average of every site the model has seen. The result is never *wrong*. It is competent, safe,
and forgettable, which is worse than wrong when the page has to win someone over.

Generic is a diagnosis with named causes. Find the cause, fix the cause.

## Step 1: look at it

Capture the real rendering before reading any source. Source tells you what was intended; the
screenshot tells you what shipped.

- Full-page at 390px and at 1440px, per direction or theme if the project has more than one.
- Viewport-height crops of the hero and of two mid-page sections.
- Use Playwright MCP or headless Chrome if available, otherwise the built-in `run` skill to
  launch the app and capture it. Save captures to `<project-root>/tmp/`.

Then look at the full-page capture zoomed out until sections are just blocks. Most rhythm problems
are only visible at that zoom, and they are invisible in code.

## Step 2: score against the failure modes

Work the table. Name every mode that fires, with the section it fires on. A page that trips three
or more is generic for structural reasons, not because of colour.

| # | Failure mode | How to spot it | The fix |
|---|---|---|---|
| 1 | **Uniform section rhythm** | Every section is heading, subhead, then a row of 3 cards. Zoomed out, the page is one repeating block. | Vary the shape. Alternate full-bleed, split, asymmetric, list, quote, single-focus. A page needs 3–4 distinct section shapes, not one repeated eight times. |
| 2 | **No signature element** | Nothing on the page would be recognisable in isolation. Remove the logo and it could be any org in the sector. | Choose one memorable device drawn from the subject's own world, and commit real space to it. One, not five. |
| 3 | **Type as delivery vehicle** | Type is legible and characterless. One weight, one width, predictable scale steps. | Widen the scale. Let the display face carry personality at large sizes and get out of the way at small ones. Vary weight and width, not just size. |
| 4 | **Default palette cluster** | Matches one of the three clusters below. | Re-derive the palette from the subject's real materials. |
| 5 | **Everything at one depth** | No layering. Every element sits flat on its background, nothing overlaps, no element crosses a section boundary. | Introduce deliberate overlap: a card breaking a band edge, an image bleeding past its column, a heading crossing a rule. |
| 6 | **Even, timid spacing** | Section padding is near-identical everywhere; the page breathes at one rate. | Make spacing dynamic. Tight groupings inside a section, generous air between sections. Contrast is what reads as designed. |
| 7 | **Decoration that encodes nothing** | Numbered markers on things that are not a sequence, icons that repeat the label, dividers with no structural meaning. | Delete it, or make it carry information that is actually true about the content. |
| 8 | **Copy written by a committee** | "Welcome to our site." "We are committed to excellence." Headings that name the section rather than say something. | Rewrite in the subject's real voice using their real words. Generic copy makes a good layout feel templated. |
| 9 | **Image-starved layout** | Long runs of text-on-flat-colour because real imagery is thin. | Treat the shortage as the constraint it is: let type, colour fields, texture, and scale carry those sections deliberately, rather than leaving them as unstyled prose. Do not paper over it with stock. |
| 10 | **Motionless or over-motioned** | Nothing moves at all, or everything fades up on scroll. | One orchestrated moment beats scattered effects. Scroll-triggered fades on every section is itself an AI tell. |

### The three default clusters, for calibration

Current AI design converges on these. Each is legitimate for some brief and a default for all others.
If a design landed on one without the brief asking for it, that is mode 4.

1. Warm cream ground near `#F4F1EA`, high-contrast serif display, terracotta accent.
2. Near-black ground, single acid-green or vermilion accent.
3. Broadsheet: hairline rules, zero radius, dense newspaper columns.

Fonts that read as AI defaults: Inter, Roboto, Arial, Space Grotesk. Purple-to-blue gradients on
white. None are forbidden when the brief asks for them; all are tells when nothing did.

When the brief pins an axis down, the brief wins, including when it asks for one of these looks.
Spend freedom only on the axes the brief left open.

## Step 3: fix one named flaw at a time

Precise iteration beats regeneration. Do not rebuild the page.

1. Name the section and the failure mode.
2. State the change in one sentence before making it.
3. Make that change only.
4. Re-screenshot the same crop.
5. Compare against the previous capture and say whether it actually improved.

Rebuilding wholesale re-rolls the dice and usually lands on the same average. Changing a named flaw
compounds.

## Step 4: hold the quality floor

A polish pass must not spend accessibility for looks. These survive every change:

- Body text at 4.5:1 minimum, large display text at 3:1. **Recompute after any colour change**, and
  when text sits over an image, measure against the brightest region of the actual image rather
  than an average.
- Visible keyboard focus on every interactive element.
- `prefers-reduced-motion` respected by anything added.
- Touch targets at least 44px, and larger for an older or low-vision audience.
- No horizontal scroll at 360px. A grid item will not shrink below its longest unbreakable token,
  so `overflow-wrap` alone does not fix it; `min-w-0` on the grid item does.

If a fix would break one of these, it is the wrong fix.

## Step 5: report what changed

Give the before-and-after screenshots plus a short list: the mode, the section, the change. If a
mode was found and deliberately not fixed, say so and why. An audit that reports only wins is not
an audit.

## Scope notes

- One real aesthetic risk, justified, beats five safe adjustments. Not taking a risk is itself a risk.
- Spend boldness in one place and keep everything around it disciplined.
- Match execution to ambition: maximalist directions need elaborate detail, minimal directions need
  precision in spacing and type. Half-committed is what plain looks like.
- Before finishing, remove one thing.
