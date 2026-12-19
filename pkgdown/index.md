<div class="dsi-landing">

<section class="dsi-hero" aria-labelledby="dsi-title">
<div class="dsi-hero-copy">
<div class="dsi-brand-lockup">
<img class="dsi-logo" src="man/figures/logo.png" alt="DSIR logo" width="88" height="88">
<div>
<p class="dsi-brand">DSIR</p>
<p class="dsi-brand-name">Data Science Infrastructure for Global Health</p>
</div>
</div>
<h1 id="dsi-title">From Global Health Data to Clear Insights</h1>
<p class="dsi-lead">DSIR is an open-source R package for working with WHO GHO, WHO GHE and UN SDG data. Check which countries and years have data, compare trends and cite the sources behind your charts.</p>
<div class="dsi-status-badges" role="group" aria-label="Package status">
<a href="https://CRAN.R-project.org/package=DSIR"><img src="https://www.r-pkg.org/badges/version/DSIR" alt="CRAN version" height="20"></a>
<a href="https://cran.r-project.org/package=DSIR"><img src="https://cranlogs.r-pkg.org/badges/grand-total/DSIR" alt="Total CRAN downloads" height="20"></a>
<a href="https://github.com/shanlong-who/DSIR/actions/workflows/R-CMD-check.yaml"><img src="https://github.com/shanlong-who/DSIR/actions/workflows/R-CMD-check.yaml/badge.svg?branch=main" alt="R CMD check status" height="20"></a>
<a href="https://lifecycle.r-lib.org/articles/stages.html#stable"><img src="https://img.shields.io/badge/lifecycle-stable-brightgreen.svg" alt="Lifecycle: stable" height="20"></a>
</div>
<div class="dsi-actions">
<a class="dsi-button dsi-button-primary" href="#getting-started">Get Started</a>
<a class="dsi-button dsi-button-secondary" href="articles/index.html">Explore Tutorials</a>
</div>
<div class="dsi-hero-links">
<a href="articles/technical-overview.html">Technical Overview <span aria-hidden="true">&rarr;</span></a>
<a href="https://github.com/shanlong-who/DSIR">GitHub <span aria-hidden="true">&rarr;</span></a>
<a href="authors.html#citation">Cite DSIR →</a>
</div>
<p class="dsi-project-note">Use the GitHub revision below for the chart. The offline lookup also works with CRAN 0.15.0.</p>
</div>

<figure class="dsi-workflow" aria-labelledby="workflow-title">
<figcaption id="workflow-title">A consistent R workflow</figcaption>
<ol>
<li><span class="dsi-step" aria-hidden="true">01</span><div><strong>Access</strong><span>WHO GHO &middot; WHO GHE &middot; UN SDG</span></div></li>
<li><span class="dsi-step" aria-hidden="true">02</span><div><strong>Prepare</strong><span>Clean tables, country codes and data context</span></div></li>
<li><span class="dsi-step" aria-hidden="true">03</span><div><strong>Analyse</strong><span>Health indicators, mortality and progress</span></div></li>
<li><span class="dsi-step" aria-hidden="true">04</span><div><strong>Present</strong><span>Consistent charts and analytical tables</span></div></li>
</ol>
<p>Reusable tools for each stage of your analysis.</p>
</figure>
</section>

<section class="dsi-section dsi-getting-started" aria-labelledby="getting-started">
<div class="dsi-install">
<p class="dsi-eyebrow">01 / Installation</p>
<h2 id="getting-started">Install DSIR</h2>
<p>For the WHO chart, install this revision of DSIR 1.0.0 once using R 4.1 or later. It includes fixes made after the v1.0.0 tag.</p>

```r
install.packages("remotes")
remotes::install_github(
  "shanlong-who/DSIR", ref = "247109b7211bb7cf01d816dec76665fb616e98b1",
  upgrade = "never"
)
```

<details>
<summary>Prefer CRAN for the offline example?</summary>
<p>Choose one installation. DSIR 0.15.0 supports the lookup but lacks the coverage check used in step 3.</p>

```r
install.packages("DSIR")
```

</details>
</div>
<div class="dsi-install">
<p class="dsi-eyebrow">02 / Offline</p>
<h2>Your first result in R</h2>
<p>Restart R after installation. Look up the WHO region for Lao PDR, the Philippines and Viet Nam.</p>

```r
library(DSIR)
packageVersion("DSIR")
iso3_to_region(c("LAO", "PHL", "VNM"))
# [1] "WPR" "WPR" "WPR"
```

<p>All three return WPR, the Western Pacific Region.</p>
<a href="articles/function-guide.html">Practise with an offline chart →</a>
</div>
</section>

<section class="dsi-section dsi-example" aria-labelledby="chart-example">
<div>
<p class="dsi-eyebrow">03 / WHO data · Online</p>
<h2 id="chart-example">Second-dose measles vaccination coverage</h2>
<p>Compare Lao PDR, the Philippines and Viet Nam from 2022 to 2024. Check the years and breakdowns before plotting.</p>

```r
library(DSIR)
areas <- c("LAO", "PHL", "VNM")
x <- gho_data(
  "MCV2", area = areas, backend = "xmart",
  year_from = 2022, year_to = 2024,
  keep_dimensions = TRUE, keep_metadata = TRUE
)
coverage <- dsir_check_coverage(x, areas, 2022:2024)
print(coverage[, c("iso3", "year", "status")])
if (nrow(coverage) != 9L ||
    !all(coverage$status %in% "observed")) {
  stop("Review the coverage table before plotting.")
}
plot(x, type = "trend", label_last = TRUE,
     title = "MCV2", ylab = "Coverage (%)")
dsir_citation(x)
```

<p class="dsi-context-note">Check all nine country-years before plotting. If the check stops, inspect the warnings and population groups. Never replace a missing value with zero.</p>
<p class="dsi-small">WHO GHO, xMart · 2026-12-12. Live values may change.</p>
</div>
<figure><img src="man/figures/mcv2-preview.png" width="975" height="600" alt="MCV2, 2024 (%) — LAO 66, PHL 71, VNM 95"></figure>
</section>

<nav class="dsi-tasks">
<a href="reference/gho_info.html">Compare data sources</a>
<a href="reference/gho_download.html">Download a list of indicators</a>
<a href="reference/dsir_profile.html">Check usable years</a>
<a href="articles/country-trend-matrix.html">Country trend matrix</a>
</nav>

<section class="dsi-section dsi-why" aria-labelledby="why-dsir">
<div>
<p class="dsi-eyebrow">The everyday challenge</p>
<h2 id="why-dsir">Why DSIR?</h2>
<p>Health data are spread across platforms, with different table structures and geographical identifiers. Analysts repeatedly retrieve, clean and format data, while keeping their work reproducible and their reports consistent.</p>
</div>
<div class="dsi-why-answer">
<p>DSIR brings commonly used global health data sources and analytical utilities into a consistent R workflow, reducing repetitive data preparation and supporting reproducible analyses.</p>
<p class="dsi-small">For technical teams preparing country comparisons, monitoring indicators and producing public health reports.</p>
</div>
</section>

<section class="dsi-section" aria-labelledby="core-capabilities">
<div class="dsi-section-heading">
<p class="dsi-eyebrow">What you can do</p>
<h2 id="core-capabilities">Core capabilities</h2>
</div>
<div class="dsi-capability-grid">
<article class="dsi-capability">
<p class="dsi-card-number" aria-hidden="true">01 / ACCESS</p>
<h3>Access Global Health Data</h3>
<p>Retrieve observations from WHO Global Health Observatory (GHO), WHO Global Health Estimates (GHE), and UN Sustainable Development Goals (SDG) services. Select countries, years and population breakdowns.</p>
<a href="articles/ghe-xmart.html">Explore WHO data access <span aria-hidden="true">&rarr;</span></a>
</article>
<article class="dsi-capability">
<p class="dsi-card-number" aria-hidden="true">02 / PREPARE</p>
<h3>Harmonize Data</h3>
<p>Work with a consistent cleaned table structure, WHO Member State metadata and country identifiers. Keep additional dimensions and source information when needed.</p>
<a href="reference/bind_indicators.html">See data preparation tools <span aria-hidden="true">&rarr;</span></a>
</article>
<article class="dsi-capability">
<p class="dsi-card-number" aria-hidden="true">03 / ANALYSE</p>
<h3>Analyse Health Indicators</h3>
<p>Use life tables, direct age standardization and measures of annual progress to support mortality analysis and indicator monitoring.</p>
<a href="reference/age_standardize.html">Explore analytical methods <span aria-hidden="true">&rarr;</span></a>
</article>
<article class="dsi-capability">
<p class="dsi-card-number" aria-hidden="true">04 / PRESENT</p>
<h3>Visualize and Present Results</h3>
<p>Draw trends and same-year country comparisons with plot(). Use DSIR themes and flextable formatting in reports, or explore country patterns with experimental maps.</p>
<a href="articles/visualizing-indicators.html">View visualization examples <span aria-hidden="true">&rarr;</span></a>
</article>
</div>
<p class="dsi-context-note">A common table structure does not make indicator definitions or estimation methods comparable. Check source methods, population breakdowns and units before comparing results.</p>
</section>

<section class="dsi-section dsi-applications" aria-labelledby="practical-applications">
<div class="dsi-section-heading">
<p class="dsi-eyebrow">From tools to tasks</p>
<h2 id="practical-applications">Practical applications</h2>
<p>For WHO technical teams and public health researchers working with international health data.</p>
</div>
<ul class="dsi-application-grid">
<li><h3>Monitor health indicators</h3><p>Explore observations across countries and years, keeping population groups and data sources visible.</p></li>
<li><h3>Explore mortality and disease burden</h3><p>Examine WHO estimates by cause, age, sex, country and year.</p></li>
<li><h3>Assess progress towards SDG targets</h3><p>Retrieve health-related SDG series and analyse changes over time.</p></li>
<li><h3>Prepare reproducible reports</h3><p>Reuse data preparation steps, charts and table styles across analytical outputs.</p></li>
</ul>
<p class="dsi-small">These are potential uses of the package, not claims of official adoption by WHO.</p>
</section>

<div class="dsi-section dsi-about-grid">
<section class="dsi-roadmap" aria-labelledby="development-roadmap">
<p class="dsi-eyebrow">Package updates</p>
<h2 id="development-roadmap">New in DSIR 1.0.0</h2>
<p>Save GHO observations locally, work offline and resume interrupted batches.</p>
<p class="dsi-small">Check a supported release and cite the original source, even when you read a cached copy.</p>
<a href="articles/data-snapshots.html#offline-gho">Try the offline workflow <span aria-hidden="true">&rarr;</span></a>
</section>
<section class="dsi-developer" aria-labelledby="developer">
<p class="dsi-eyebrow">The person behind the project</p>
<h2 id="developer">Developed and maintained by Shanlong Ding</h2>
<p>Technical Officer (Data Analyst)<br>WHO Regional Office for the Western Pacific</p>
<a href="https://github.com/shanlong-who">View GitHub profile <span aria-hidden="true">&rarr;</span></a>
<p class="dsi-small dsi-independence">DSIR is a personally maintained open-source project. It is not an official WHO software product and is not endorsed or published by WHO.</p>
</section>
</div>

<section class="dsi-section dsi-getting-started" aria-labelledby="support">
<div>
<p class="dsi-eyebrow">Community</p>
<h2 id="support">Support and citation</h2>
<p>Ask a question, report a problem or suggest a feature on GitHub. Include your DSIR version and a small example using public or simulated data.</p>
<p>Using DSIR in research, teaching or reporting? You can voluntarily share a link to public work. GitHub issues are public.</p>
<p class="dsi-small">Cite the software with citation("DSIR") and the data with dsir_citation(x).</p>
</div>
<nav class="dsi-resource-links" aria-label="Documentation and package resources">
<a href="authors.html#citation">Cite DSIR →</a>
<a href="reference/dsir_citation.html">Cite the data →</a>
<a href="https://github.com/shanlong-who/DSIR/issues">GitHub Issues →</a>
<a href="articles/technical-overview.html">Technical overview →</a>
<a href="news/index.html">Updates →</a>
<a href="https://cran.r-project.org/package=DSIR">CRAN →</a>
<a href="https://github.com/shanlong-who/DSIR/blob/main/.github/CONTRIBUTING.md">How to contribute →</a>
</nav>
</section>

</div>
