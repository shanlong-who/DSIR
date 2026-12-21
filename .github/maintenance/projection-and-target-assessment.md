# Projection, target assessment and a future forecasting workflow

## Decision for 1.1.0

A country team asks whether the current pace would be sufficient in 2030.
An analyst also needs to explain why the answer changed between two data
releases. DSIR 1.1.0 provides a reproducible calculation for both questions.
The user specifies a scenario. The result is conditional on that scenario.
A probability of attainment would require a validated distribution of future
values. Statistical forecasting is a separate proposal for 1.2.0.

The [worked example](../../vignettes/projections.Rmd) runs offline. The
[maintenance notes](design-notes.md) record the scope of the existing package.
The analysis layer leaves the 15 core observation columns, retrieval
backends, `aarr()` and snapshot identity rules intact. It adds no mandatory
modelling dependency.

## How the components fit together

| Question | Entry point | Decision to record |
| --- | --- | --- |
| How fast has the series changed? | `dsir_trend()` | Series keys, window, scale, bounds and fitting method |
| What if that pace continues? | `dsir_project()` | Anchor, signed slope, treatment of deterioration and horizon |
| What exactly counts as meeting the goal? | `dsir_target()` | Source, version, comparator, unit, population, scope, baseline and year |
| Is that pace sufficient? | `dsir_assess()` | Current and deadline decisions, signed gap, required pace and unresolved groups |
| What changed across editions? | `dsir_compare()` | Edition order, common support, extended window, paired denominator and flows |
| What annual decline is needed? | `required_aarr()` | Positive levels and years remaining, inclusive ceiling |

Keep the full analysis object for audit. `as.data.frame()` extracts the
series results. `summary()` and `plot()` provide views of those results.
Save diagnostics and metadata alongside tables. A published classification
can be retained separately. It must never be reconstructed from a rounded
chart or silently replaced with the scenario label.

### Choose the measurement basis first

Use one observation per group and calendar year. Preserve source identifiers,
release dates, data years and dimensions. Inspect missing years, duplicates,
stale series, mixed populations and changes in definitions before fitting.
The release date determines what an analyst could have known. The latest
observed year determines the projection horizon. A complete annual series
of modelled estimates may rely on very few underlying surveys.

| Indicator family | Candidate scale | Review before use |
| --- | --- | --- |
| Under-five and neonatal mortality | Log | Age group, live-birth denominator, national coverage and positive rates |
| Maternal mortality ratio | Log | Denominator per 100,000 live births and geographic scope of the policy |
| TB incidence | Log | Rate versus number of cases, population denominator and baseline edition |
| DTP3 and MCV2 coverage | Logit with bounds 0 and 100 | Exact boundaries, vaccine dose and eligible age group |
| UHC service coverage index | Bounded scenario after reviewing the index definition | Comparability of index versions and interpretation of a one-point change |
| Life expectancy | Identity | Years gained per year, sex, age and plausibility of a long linear extension |

These are starting points for review. The user chooses the scale. A bounded
index need not have the sampling properties of a proportion. Investigate
exact zeros and upper limits before fitting a logit trend. Do not silently
add an offset or clip a trajectory. A constant scenario can retain a valid
boundary value. Separate country projections do not enforce coherent
regional totals or relationships between indicators.

### Specify the calculation

For the transformed series `g(y)`, use the regression slope in calendar years
or the change between two observed endpoints divided by elapsed years.
The default extension starts at the last observed level. A fitted anchor
is an explicit regression option. A future value after `h` years is
`inverse_g(g(anchor) + h * applied_slope)`. Record a custom rate or a
decision to hold a worsening trend flat. Compare that scenario with the
signed continuation. Holding a worsening trend can change the conclusion.

On the log scale a historical slope `b` gives `AARR = 1 - exp(b)`.
A positive AARR means decline. A scenario with a 3% annual reduction uses
`log(0.97)`. When the current value exceeds a positive inclusive ceiling,
the required annual reduction is `1 - (ceiling / current)^(1 / h)`.
Report fractions as percentages only for display. A historical slope
interval uses regression assumptions. It gives no measure of future
uncertainty or the joint uncertainty in published estimates.

### Resolve the policy rule independently

The two national [UN SDG 3.2](https://sdgs.un.org/goals/goal3) definitions
use ceilings of 25 and 12 deaths per 1,000 live births by 2030 for under-five
and neonatal mortality respectively. The global maternal mortality ratio
in target 3.1 requires separate consideration of scope. Avoid assigning a
global threshold automatically to every country. `sdg_targets()` remains
a directory. Expand the offline definitions only after checking source,
version, geography, denominator, inequality and reference period.

Use keyed targets for different country commitments. From 80% coverage,
a 10% relative increase implies 88%. Ten additional percentage points imply
90%. A revised baseline can move the goal even if its wording stays the
same. A fixed baseline needs the original value and edition. For sensitivity
analysis repeat both policies and show the three resolved thresholds.

| Met now | Met at a future deadline | Detailed status |
| --- | --- | --- |
| Yes | Yes | `achieved` |
| Yes | No | `at_risk` |
| No | Yes | `on_track` |
| No | No | `acceleration_needed` |

Display `at_risk` separately whenever loss of attainment matters. The
three-category summary combines it with `achieved`. Use unrounded values,
respect strict inequalities and keep unknown cases visible. For a past
deadline use the observation in that exact year. A positive gap denotes
a shortfall. A group that already meets the target needs zero improvement
but can still lose attainment. The signed boundary pace describes how
much change would put it exactly at the threshold.

## What a release comparison can establish

Freeze source files or snapshots and record checksums. Check identity,
unit, scale multiplier, population, geography and group keys. For plain
tables, verify comparability independently. Hold method, start, anchor,
target rule and treatment of worsening trends fixed across all three runs.

| Run | Edition | Fitting window | Illustrative 2030 value |
| --- | --- | --- | ---: |
| A | Earlier | 2018 to 2024 | 22.5 |
| B | Later | 2018 to 2024 | 25.6 |
| C | Later | 2018 to 2025 | 24.4 |

For a synthetic series starting at 40, the old 2024 value is 30. Its revision
to 32 changes the log endpoint projection to 25.6. Adding a 2025 value of
30 brings the projection below 25 again. A comparison of A with C alone
misses both crossings.

1. A to B measures sensitivity to replacing historical values over common
   support. Regression needs the same usable years. Endpoint fits need both
   designated endpoints. Inspect any change in a baseline-derived threshold.
2. B to C measures sensitivity to extending the later edition. The anchor,
   fitted slope and remaining horizon can all change.
3. A to C gives the combined change. For each comparison report the valid
   paired denominator, entries into projected non-attainment, exits, gross
   and net movements and exclusions. Changes in opposite directions can
   cancel. Check series-level reversals separately.
4. Compare independently published labels only when definitions permit.
   Matching directions show agreement. They cannot identify why an agency
   changed its assessment or establish a policy effect.

Keep research-specific extraction, balanced panels, published workbooks
and manuscript tables outside the package. Use synthetic fixtures in the
public suite and frozen editions for independent replication.

## Proposed work for 1.2.0

The following work is conditional on evidence. No forecasting API or release
date is committed. Preserve deterministic scenarios as reproducible benchmarks.

### 1. Define a prediction task before choosing an engine

- Specify the estimand, release available at origin, last observed year,
  publication lag, horizon and evaluation edition. Distinguish prediction
  of the first published estimate from prediction of a later revised estimate.
- Start with annual national series. Predefine treatment of sparse observations,
  structural breaks, boundary values and recent shocks. Record excluded cases.
- Compare last observation, drift and the 1.1.0 continuation with a small set
  of candidate models such as damped trends or state-space models. Require
  a documented fallback and report its frequency. Evaluate optional engines
  separately before adding dependencies.

### 2. Validate with information actually available at each origin

Use rolling origins and archived editions. At each origin fit transformations,
select windows and tune candidates using only information available then.
Score held-out years at horizons such as 1, 3 and 5 years and at the policy
deadline when observable. Reserve later editions for independent confirmation.
When archives are unavailable, label a retrospective split of today's edition
explicitly. It cannot measure the effect of later revisions on training data.

Report bias, MAE and a scaled error with a defined zero-denominator rule.
Stratify by series family, region, data density, horizon and distance from
the threshold. Compare models on matched cases and show coverage of all
eligible series. Account for repeated observations within countries when
quantifying uncertainty about performance differences.

### 3. Validate uncertainty before reporting probabilities

Separate observation uncertainty, parameter uncertainty, future variation
and revision risk. Marginal lower and upper bounds cannot reconstruct a joint
time series. Preserve coherent draws when available. Check feasible ranges,
dependence among related indicators and consistency of aggregates. Defer
hierarchical reconciliation until suitable population weights, definitions
and joint draws are available.

Check empirical coverage and width of 80% and 95% prediction intervals and
use an interval score. Evaluate deadline probabilities with Brier scores
and calibration plots. A probability for the deadline differs from the
probability of crossing at any time or remaining below a ceiling. Use joint
paths for those latter questions. Evaluate uncertainty in a revised baseline
jointly with the projected value when the goal depends on that baseline.

### 4. Decide whether to ship

Before evaluation, agree on acceptable errors, coverage tolerances, minimum
sample sizes and materially harmful subgroup performance. Publish benchmark
comparisons, failure rates, reproducible seeds and a description of contexts
where the method is unsuitable. Retain a simple benchmark when additional
complexity has no demonstrated benefit. Withhold probabilities or forecast
features if calibration or data support is inadequate.

Consider separate forecast and backtest objects with explicit origin,
horizon, model, data edition, diagnostics and uncertainty fields. Reuse
target definitions and point assessment through the existing external
table interface. Keep probabilistic summaries distinct. Require reproducible
offline tests, package checks, a worked example and English, Chinese and
French documentation before any release decision.

## Further reading

- [United Nations Goal 3 definitions](https://sdgs.un.org/goals/goal3)
- [UN SDG database archives](https://unstats.un.org/sdgs/indicators/database/archive/)
- [UN Inter-agency Group for Child Mortality Estimation](https://childmortality.org/)
- [Forecasting principles and practice, the forecaster's toolbox](https://otexts.com/fpp3/toolbox.html)
