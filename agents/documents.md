# DOCUMENT.md: how the summary document reads and looks

## 0. Scope

- **Which document.** `summary.qmd`, rendered to HTML. It is built on the exploration notebook (sections 1–10); all of its code chunks are kept.
- **Reader.** An economist who knows regression but has never seen this pipeline. Every term, symbol and choice must make sense to that reader without the plan.
- **Goal.** Read like a short working paper:
  - the idea, the measurement, the models, the checks and the results;
  - a reading guide for every table and figure.
- **Results headline.** Leave it open until the Spread-vs-density check (section 7 below) has been read by the author.

## 1. Hard rules

1. **Numbers come from the store, every one of them.** Each number in text, tables or figures is computed from the `_targets` store, either in a chunk or as inline R. Never type a result. The only typed numbers allowed are fixed parameters from `make_params()`, and those are also read from `params`.
2. **No causal language.** Describe associations: "is associated with", "predicts", "goes with".
   - Banned words: causes, drives, leads to, effect of a policy, shield, lock-in, contagion, firebreak, trap, safe harbour.
   - "Effect" is allowed only in its statistical sense ("the estimated effect of a one-SD move").
3. **Verdicts use three words only:** *consistent with*, *not consistent with*, *inconclusive*. Never "proves", "confirms" or "rejects the theory".
4. **Name significance in full.** Never write "significant" alone. Write "different from zero at the 5% level", and give the size next to it.
5. **Label exploratory material.** Anything not in the locked plan starts with *Exploratory (not in the plan)*. That includes Figure 1 by tercile and the density checks.
6. **Tools.** `fixest` for estimation; `modelsummary` for every regression table; `marginaleffects::hypotheses()` for every test and every effect size.
7. **R style:**
   - load packages with `pacman::p_load()`;
   - tidyverse style;
   - comments on their own line, never at the end of a code line;
   - code folded by default.
8. **Fixed names.** One name per concept, used everywhere: Spread, cohesion, density (ω), supporters (K), effective supporters (N_eff), same-section share (σ). Never switch to synonyms such as "breadth", "diversity", "clustering" or "redundancy".

## 2. Structure (in this order)

| § | Section | Contents | Figures and tables |
|---|---|---|---|
| — | Box "What this document is" | 3–4 sentences: purpose, status (exploration, not final), what is still open | — |
| 1 | The idea | Why density misses arrangement: two regions, same density, different supporters. Q1, Q2. Hypotheses table (H1, H1′, mixed, H2) with predicted signs | F-M1 panel (c) as a teaser |
| 2 | Data | Source, unit (NUTS2 × IPC4), windows, fractional counts, cleaning; sample sizes read from the store | Tbl: samples |
| 3 | Measurement | 3.1 States and outcomes · 3.2 Technology space and density · 3.3 Support structure: K, Spread, N_eff, cohesion, σ | F-M2, F-M1, F-M4 |
| 4 | Models | The model, what the fixed effects compare, units, Table 1/2 columns, the H2 stacked model, Figure 1's model | Tbl: comparison card; formulas |
| 5 | Checks | Dropped rows, H2 Wald test three ways, fixtures | small tables |
| 6 | Results | Tables 1a, 1b and 2 in full; column 5 against H1; effect sizes; H2 | Tables; F-R1, F-R2, F-R3 |
| 7 | Is Spread just finer density? *(exploratory)* | Decomposition, density checks | F-M4 (repeat or reference), density-check table |
| 8 | Figure 1 by density tercile *(exploratory)* | Profiles; stored model vs. refit | F-R4 |
| 9 | Limitations | See §6 below | — |
| 10 | Open calls | Numbered list of the decisions still pending | — |
| A | Appendix: notation | One table of every symbol (see §5) | — |

## 3. Template for every measurement or model block

Use this order. It teaches the idea before it formalises it.

1. **In one sentence.** What the quantity is, in plain words.
2. **Formula.** Display maths with every symbol defined directly underneath, in a bullet list.
3. **What it measures.** Its range, what a high value means, what a low value means.
4. **Toy example.** Small numbers computed in a chunk, never typed.
5. **Why this choice.** One or two sentences: the alternative, and why it was not used.
6. **Link to the hypotheses.** Which hypothesis this quantity serves.

### Formulas to use exactly

Notation: r = region, i = technology, t = window.

```latex
% States
s_{rit} = \text{present if } \mathrm{RCA}>1,\ n\ge3;\ \text{undefined if } \mathrm{RCA}>1,\ n<3;\ \text{intermediate if } 0.1\le \mathrm{RCA}\le1;\ \text{absent if } \mathrm{RCA}<0.1

% Fractional counts and RCA
w_p = 1/(|R_p||I_p|), \qquad \mathrm{RCA}_{rit} = \frac{n_{rit}/N_{rt}}{N_{it}/N_t}

% Proximity (region r left out), threshold, pruning
\phi^{-}_{ij} = \frac{C^{-}_{ij}}{\max(u^{-}_i,u^{-}_j)}, \quad C^{-}=C-m_r m_r^\top, \quad u^{-}=u-m_r
\tau_t = Q_{0.75}\{\Phi_{ij}: i<j,\ \Phi_{ij}>0\}, \qquad \tilde\phi_{ij} = \phi^{-}_{ij}\,\mathbb 1[\phi^{-}_{ij}\ge\tau_t]

% Density
\omega_{ri} = \frac{\sum_j \tilde\phi_{ij} m_{rj}}{\sum_j \tilde\phi_{ij}}

% Supporters, weights, Spread
K = |\{j\ne i: m_{rj}=1,\ \tilde\phi_{ij}>0\}|, \qquad p_{ij} = \frac{\tilde\phi_{ij} m_{rj}}{\sum_k \tilde\phi_{ik} m_{rk}}
\mathrm{Spread} = -\log\sum_j p_{ij}^2 = \log N^{\text{eff}}, \qquad 1\le N^{\text{eff}}\le K

% Decomposition (Section 7)
\mathrm{Spread} = \log K + \log(N^{\text{eff}}/K)

% Cohesion and same-section share
\mathrm{coh} = \frac{\sum_{j\ne k} p_{ij}p_{ik}\tilde\phi_{jk}}{\sum_{j\ne k} p_{ij}p_{ik}} \in [0,1], \qquad \sigma = \sum_j p_{ij}\mathbb 1[\mathrm{sec}(j)=\mathrm{sec}(i)]

% Main model (Tables 1 and 2)
y_{ri,t+1} = \beta_S \mathrm{Spread}^z_{rit} + \beta_C \mathrm{coh}^z_{rit} + \gamma_1 \ell_{rit} + \gamma_2 h_{rit} + f(\omega_{rit}) + \alpha_{rt} + \delta_{it} + \varepsilon_{rit}

% H2 stacked model
\tilde y = x^\top\beta + (Dx)^\top\theta + \text{controls}\times D + \text{FE}\times D + \varepsilon, \quad \tilde y = -y^{lose}/\bar y^{lose} \ (D=1),\ \ y^{enter}/\bar y^{enter} \ (D=0)
```

Each formula must come with the plain-words line from the plan:
- density = "the share of i's strong neighbourhood the region already holds";
- Spread = "combines how many supporters and how evenly they weigh";
- cohesion = "how related the supporters are to each other: high = one tight cluster, low = bridges between separate domains".

## 4. Reading guides

Every table and figure gets a callout directly below it:

```markdown
::: {.callout-tip title="How to read <name>"}
**The idea.** One or two sentences on what is shown and what is compared with what.
**Units.** The unit of every axis or coefficient, said in words.
**Example.** One concrete reading using a real number (inline R).
**Up or down.** What a higher or lower value means for the specialisation.
**Link to the hypotheses.** Which pattern would be consistent with H1, H1′ or H2.
**Guiding question.** One question the reader should be able to answer after reading.
:::
```

Rules:
- At most about 150 words per guide.
- Always state the unit.
- Always compare a probability effect with its base rate.
- Never repeat a number already in the table unless the example uses it.

## 5. Notation appendix

A single table with columns *Symbol*, *Name in text*, *Definition (one line)*, *Range*, *Where used*. It lists:

r, i, t, n, RCA, s, M (m_r), C, u, φ⁻, τ, φ̃, ω, ω_full, K, p, HHI, N_eff, Spread, coh, σ, ℓ, h, D, θ, and the outcome names `exit`, `exit_bound`, `lose`, `enter`.

## 6. Limitations section (fixed list; one short paragraph each)

1. **Association, not causation.** Fixed effects remove region-wide and technology-wide shocks, not everything.
2. **Spread and density overlap.** Within the fixed effects Spread keeps little variation, and its correlation with ω is high (numbers from the store). Section 7 addresses this.
3. **Fractional counts are computed after the European filter.** A patent co-invented with a non-European region counts fully.
4. **Count floor.** The difference between `exit` and `exit_bound`, and cohesion's sign change between them.
5. **Linear probability model with rare outcomes.** Effects per pooled SD can exceed the base rate; report realistic moves instead.
6. **Figure 1 by tercile is exploratory,** and its refit corrects a fault in the stored model (one reference shared across terciles).
7. **The null in H2 is a choice:** equal proportional effects on keeping and gaining.

## 7. Number formatting

| Quantity | Format |
|---|---|
| Coefficients | 3 decimals |
| Probabilities in text | percentage points, 1 decimal ("2.3 pp") |
| Shares of a base rate | whole percent ("40% of the base rate") |
| Counts | thousands separator (`format(x, big.mark = ",")`) |
| p-values | 3 decimals; "< 0.001" below that |
| Standard errors | "clustered by region and technology", stated once per table in a note |

## 8. Regression tables (`modelsummary`)

- Columns: `(1)…(7)`, `(5b)`.
- Rows added under the coefficients: *Outcome*, *Sample*, *Density bins*, *Mean of outcome*.
- Every coefficient is shown, controls included, with readable labels.
- Keep the fixed-effect rows and the standard-error row. Drop AIC, BIC, RMSE and adjusted R².
- The title says what is modelled; a note below says the unit ("z = one pooled SD") and the clustering.

## 9. Look (HTML)

YAML:

```yaml
format:
  html:
    theme: [cosmo, paper.scss]
    toc: true
    toc-depth: 2
    number-sections: true
    code-fold: true
    embed-resources: true
    fig-width: 7
    fig-height: 4.2
    fig-dpi: 200
    html-math-method: katex
execute:
  warning: false
  message: false
```

`paper.scss`:

```scss
/*-- scss:defaults --*/
$font-family-sans-serif: "Helvetica Neue", Arial, sans-serif;
$font-family-serif: Georgia, "Times New Roman", serif;
$body-color: #1F2328;
$link-color: #2F5D8A;
$headings-color: #1F2328;

/*-- scss:rules --*/
body { font-family: $font-family-serif; font-size: 1.02rem; line-height: 1.6; }
h1, h2, h3, .title { font-family: $font-family-sans-serif; font-weight: 600; }
main { max-width: 46rem; }
table { font-size: 0.85rem; }
.callout { font-size: 0.92rem; }
figcaption { font-family: $font-family-sans-serif; font-size: 0.85rem; color: #57606A; }
```

Further rules:
- Callouts: use only `tip` (reading guides) and `note` (status, exploratory label).
- Cross-reference every figure and table (`@fig-…`, `@tbl-…`) and mention each in the text before it appears.

## 10. Before finishing, check

- [ ] No result is typed; `grep` the `.qmd` for digits in prose and justify each one.
- [ ] Every table and figure has a reading guide.
- [ ] Every symbol is defined at first use and appears in the notation appendix.
- [ ] No banned word is used (§1.2).
- [ ] Exploratory sections are labelled.
- [ ] The document renders with no warnings shown and no errors.
