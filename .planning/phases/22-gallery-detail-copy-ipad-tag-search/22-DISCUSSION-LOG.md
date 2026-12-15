# Phase 22: Gallery Detail Copy & iPad Tag Search - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md; this log preserves the alternatives considered.

**Date:** 2026-12-15
**Phase:** 22-gallery-detail-copy-ipad-tag-search
**Areas discussed:** Which link the search-link item copies, What the original-name item copies, When the translation item is available

Most of the phase was decided on the GitHub issues #466, #341 and #434 (`.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md`). Only these three points were open; they were settled as product decisions on 2026-12-15.

---

## Which link the search-link item copies

| Option | Description | Selected |
|--------|-------------|----------|
| The site's tag page on the current host | `https://e-hentai.org/tag/female:big+breasts` (or `exhentai.org`); short, readable when shared, the link the site's gallery page itself uses for a tag | ✓ |
| The search link | `https://e-hentai.org/?f_search=f:"big breasts$"`, the exact search the app runs on tap; longer and harder to read | |

**Choice:** The site's tag page on the current host.
**Notes:** It opens that tag's results, which is what "the URL that starts that tag's search" asks for. Recorded as D-04.

---

## What the original-name item copies

| Option | Description | Selected |
|--------|-------------|----------|
| `namespace:name` | `female:big breasts`, the form the site's search and My Tags understand; temporary tags copy the name alone | ✓ |
| The name alone | `big breasts`, exactly as written on the chip | |

**Choice:** `namespace:name`, with the name alone for temporary tags.
**Notes:** Covers the issue's "full search expression" request. Recorded as D-02.

---

## When the translation item is available

| Option | Description | Selected |
|--------|-------------|----------|
| Only when the chip shows a translation | Disabled when the tag has none, when tag translation is off in Settings, or in a language without a tag database | ✓ |
| Whenever the database has one | Usable even with translation switched off, which means loading translations the person chose not to use | |

**Choice:** Only when a translation is shown on screen, disabled otherwise.
**Notes:** Same rule as Copy Japanese Title. Recorded as D-03.

---

## Planner's Discretion

- Position and symbol of the Copy submenu among the existing tag menu items (settled in the UI spec).
- The URL builder's location, the reducer action shape, and how the sheet bridge detects the end of the Back transition.

## Deferred Ideas

None.
