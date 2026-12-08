# FIGURES.md: rules for every figure (static first)

## 1. Principles

1. **Honesty first.** A figure shows either (a) estimates or data read from the `_targets` store, or (b) a **schematic** labelled as such.
   - Schematic values (toy p, φ̃, Spread, coh) are computed in a chunk from the formulas in DOCUMENT.md §3, never typed.
   - Never draw a surface, contour, curve or predicted value that no model produced.
   - Never add effects that come from separate models.
   - Never present "base rate ± effect" as a predicted probability.
2. **One message per figure.** If a figure needs two messages, make two figures.
   - The title says *what is shown*, not what it proves. Example: "Exit probability across Spread quintiles, by density tercile."
   - Until the headline is settled, titles state no conclusion.
3. **Show uncertainty.** Every estimate carries a 95% interval from the stored clustered covariance. Draw a reference line at the null (0, or 1 for ratios).
4. **Units on every axis, in words.** For example "Exit probability, difference from quintile 1 (pp)" or "Change as % of the base rate".
   - Pooled-SD units appear only in tables.
   - Figures use realistic moves (IQR or within-SD), and the caption says which.
5. **Same encoding throughout the document.** A colour or shape means one thing everywhere (§2).
6. **Little text.** Use direct labels instead of legends where possible.
   - At most about 25 words of annotation inside a figure.
   - No badges, compasses, stat boxes or icons.
   - The reading guide sits below the figure, not inside it.
7. **Static first.** Every figure exists as a static `ggplot2` figure. An interactive version is optional (§6) and never replaces the static one.

## 2. Palette and encoding (fixed)

| Role | Colour | Used for |
|---|---|---|
| ink | `#1F2328` | text, focal technology, reference lines |
| spread | `#2F5D8A` (blue) | anything about Spread / N_eff |
| coh | `#B0642A` (ochre) | anything about cohesion |
| grey | `#8C959F` | density ω, controls, "other" |
| light | `#D0D7DE` | absent technologies, background structure |
| faint | `#EAEEF2` | grid lines, bands |

- **Keep vs. gain:** filled marker = keeping (`lose`, sign-flipped; `exit`); hollow marker = gaining (`enter`). Never use colour for this.
- **Stored vs. refit, or two moves (IQR vs. within-SD):** shape or line type, never a new colour.
- **No red/green for good/bad.** Direction is read from the axis and the zero line.
- **Greyscale.** Every figure must still read in greyscale: check with `colorspace::desaturate()` once.

## 3. Type and layout

- Sans-serif in figures (`base_family = "sans"`); base size 11. Two sizes only: titles and everything else.
- No rotated text except the y-axis title.
- Default size 7 × 4.2 in. Facet grids: 7 × 5.5 in.
- Facets that are compared share their y-axis.
- Order categories by meaning (low → high density; column order of the tables), never alphabetically.

```r
pacman::p_load(tidyverse)

pal <- c(
  ink = "#1F2328", spread = "#2F5D8A", coh = "#B0642A",
  grey = "#8C959F", light = "#D0D7DE", faint = "#EAEEF2"
)

theme_paper <- function(base_size = 11) {
  theme_minimal(base_size = base_size, base_family = "sans") +
    theme(
      text = element_text(colour = pal[["ink"]]),
      plot.title = element_text(face = "bold"),
      plot.title.position = "plot",
      plot.subtitle = element_text(colour = "#57606A"),
      plot.caption = element_text(colour = "#6E7781", hjust = 0),
      plot.caption.position = "plot",
      axis.title = element_text(colour = "#57606A"),
      axis.text = element_text(colour = "#57606A"),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(colour = pal[["faint"]], linewidth = 0.3),
      strip.text = element_text(face = "bold", hjust = 0),
      legend.position = "bottom"
    )
}
```

- Draw schematics with plain `ggplot2`: a tibble of node coordinates plus `geom_segment()` and `geom_point()`. Use `theme_void()` with the same palette.

## 4. Captions

Every figure has:
- `fig-cap`: one sentence on what is shown, plus the sample (e.g. "present risk set, K ≥ 2").
- A caption line (`labs(caption = …)`) giving the source: target name(s), and for schematics the words "Schematic, toy values computed from the formulas in §3".
- The reading-guide callout below it (DOCUMENT.md §4).

## 5. Figures for this project

| ID | Purpose | Message | Data | Encoding | Watch out for |
|---|---|---|---|---|---|
| **F-M1** | Measurement | Same density, different arrangement | Schematic | 3 panels. **(a)** region's technology space: present techs in ink, absent in light, focal as a diamond, strong links (φ̃ ≥ τ) drawn, weak links faint. **(b)** focal's supporters with weights p as line width → K, N_eff, Spread. **(c)** four toy configurations (few vs. many supporters × even vs. uneven, plus high vs. low cohesion), each labelled with the computed K, N_eff, Spread, coh | Compute every label in code. Hold ω equal across (c), or print ω on each panel. No shocks, no arrows suggesting spread of damage |
| **F-M2** | Measurement | What the outcomes are | `risk_present`, `risk_absent` (transition shares) | State ladder in the style of O'Clery et al.: four horizontal bands on an RCA axis (log scale; thresholds 0.1 and 1), with the count floor marked. Curved arrows present → intermediate / undefined / absent and absent → present, each labelled with its share from the data. Brackets show which arrows count as `exit`, `exit_bound`, `lose`, `enter` | Shares computed with `count()`, never typed |
| **F-M3** | Model | Who is compared with whom | none | **A table, not a figure (simpler):** a "comparison card" with two specialisations A and B. Rows: same window; same region-wide conditions (region × window); same technology trend (tech × window); same density decile; depth and history held fixed; **differs only in Spread**. One line: "β_S is the average difference in exit between such pairs." | — |
| **F-M4** | Section 7 | Spread = how many + how evenly | `risk_present`, K ≥ 2 | `geom_bin2d` of Spread on log K, with the 45° line (perfectly even support). Light-to-blue fill | Log-scale the fill counts |
| **F-R1** | Results | Is the Spread estimate stable? | `models_A` (exit cols 2, 3, 5, 6, 7, 5b) plus the density checks (a)–(d) | Dot and interval per specification, vertical list in table order. x = effect of a within-SD move, as % of the base rate, **same step for every row** (column-5 within-SD, stated in the caption). Zero line | Group the rows: "Table 1" / "Density checks (exploratory)" |
| **F-R2** | Results | How large are the effects? | `effects` table (notebook §6) | Dot and interval. Rows = outcome (`exit`, `exit_bound`, `lose`, `enter`); colour = measure (spread blue, coh ochre); shape = move (IQR, within-SD). x = % of base rate | Note in the caption that `enter` comes from the absent set |
| **F-R3** | H2 | Keeping vs. gaining | `h2$joint$fit`, steps from §6 | Mirrored bars (butterfly). Left = gain, right = keep, each as % change relative to its own mean for a within-SD move: keep uses the present-sample within-SD, gain the absent-sample within-SD. Intervals from `hypotheses()` with the scaled equation. Rows: Spread, cohesion. The caption gives the joint Wald χ², df and p from `h2$wald` | Units identical on both sides; no value beyond what the data imply; no "×-times stronger" labels |
| **F-R4** | Exploratory | Do slopes differ by density? | `fig1` (stored) and the refit | Facets: rows = measure, columns = tercile (strips show the ω range). x = bin mean of the raw measure; y = pp difference from quintile 1. Stored = hollow, refit = filled. "Exploratory" in the subtitle | Compare shapes, not heights. No joint surface; no corner archetypes |

## 6. Interactive figures (optional, second priority)

- **Only when interaction adds understanding.** Allowed cases:
  - F-M1(c): step through the toy configurations;
  - F-R4: switch between terciles or measures;
  - hovering to read exact values.

  Never animate a mechanism the data does not contain (shocks, cascades).
- **Tool:** Quarto OJS cells with **Observable Plot** (built on D3). Use raw `d3` only when Plot cannot draw the figure.
- **Data flow:**
  1. R computes a tidy table from the store.
  2. `ojs_define(name = df)` passes it to OJS.
  3. OJS only draws; it never computes estimates.
- **Same rules apply:** §2 palette, §3 type, §4 caption and reading guide.
- **Static twin:** each interactive figure sits under a `::: {.panel-tabset}` with tabs "Static" (the default, shown first) and "Interactive".
- **Offline viewing:** OJS libraries may load from the web when the page opens. Say so in the document's status box.

## 7. Before finishing, check each figure

- [ ] Every number traces to a target or to a computed toy value.
- [ ] One message; the title states what is shown, not a conclusion.
- [ ] Intervals and a zero line are present; units appear on both axes.
- [ ] Colours follow §2; it reads in greyscale.
- [ ] Annotations total ≤ 25 words; no legend where direct labels work.
- [ ] Caption, source line and reading guide are present.
- [ ] Exploratory figures say so in the subtitle.
