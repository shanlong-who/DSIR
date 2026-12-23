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
<p class="dsi-project-note">DSIR 1.0.0 is available on CRAN. <a href="news/index.html">Release notes →</a><br><a href="articles/DSIR.html#select-years">DSIR 1.1.2 on GitHub · Exact years and batch downloads →</a><br><a href="articles/projections.html">Projections and targets tutorial →</a></p>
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

<nav class="dsi-kit" aria-label="DSIR resources">
<a href="https://shanlong-who.github.io/kit/"><strong>DSIR Field Kit <span aria-hidden="true">→</span></strong><small>Explore examples and download the kit.</small></a>
<a href="https://shanlong-who.github.io/atlas/"><strong>194-country atlas <span aria-hidden="true">→</span></strong><small>Choose a country to view its health indicators.</small></a>
<a href="https://shanlong-who.github.io/teach/"><strong>Teaching materials <span aria-hidden="true">→</span></strong><small>Get the slides, workbook and teaching guide.</small></a>
<a href="https://shanlong-who.github.io/ai/"><strong>AI guide <span aria-hidden="true">→</span></strong><small>Check AI answers against the original data.</small></a>
</nav>

<section class="dsi-section dsi-getting-started" aria-labelledby="getting-started">
<div class="dsi-install">
<p class="dsi-eyebrow">01 / Installation</p>
<h2 id="getting-started">Install DSIR</h2>
<p>Use R 4.1 or later to install or update DSIR from CRAN.</p>

```r
install.packages("DSIR")
```

<details>
<summary>GitHub · DSIR 1.1.2 for exact years and batch downloads</summary>
<p>Use 1.1.2 for <code>year</code> in GHO and SDG, <code>ghe_download()</code> and <code>sdg_download()</code>. Projections and targets arrived in 1.1.0 and scenario comparisons in 1.1.1. CRAN 1.0.0 lacks these features. Replace <code>@main</code> below with <code>@v1.1.2</code> to install this release.</p>

```r
if (!requireNamespace("remotes", quietly = TRUE)) {
  install.packages("remotes")
}
remotes::install_github(
  "shanlong-who/DSIR@main",
  upgrade = "never"
)
```

</details>
<p>Check your version in step 2. The chart in step 3 requires DSIR 1.0.0 or later.</p>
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
<p class="dsi-small">The code queries WHO GHO via xMart. The illustration uses a separate UNICEF extract, so your results may differ.</p>
</div>
<figure>
<img src="man/figures/mcv2-preview.png" width="975" height="600" alt="MCV2, 2024 (%) — LAO 54, PHL 71, VNM 95">
<figcaption class="dsi-small">Chart adapted from WHO/UNICEF WUENIC, 2025 revision · <a href="https://data.unicef.org/resources/dataset/immunization/">UNICEF Data Warehouse</a> · 2026-12-19 · <a href="https://creativecommons.org/licenses/by/3.0/igo/">CC BY 3.0 IGO</a></figcaption>
</figure>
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
<li><h3>Assess progress towards SDG targets</h3><p>Retrieve health-related SDG series and analyse changes over time. <a href="articles/projections.html">Try the SDG 3.2 example in DSIR 1.1.2.</a></p></li>
<li><h3>Prepare reproducible reports</h3><p>Reuse data preparation steps, charts and table styles across analytical outputs.</p></li>
</ul>
<p class="dsi-small">These are potential uses of the package, not claims of official adoption by WHO.</p>
</section>

<section class="dsi-section dsi-example dsi-profile" aria-labelledby="country-health-profile">
<div>
<p class="dsi-eyebrow">Featured project · Quarto</p>
<h2 id="country-health-profile">Create a country health profile</h2>
<p>Change the country code to explore vaccination, child survival and tuberculosis in one HTML report. Start with four offline examples or use DSIR to retrieve data from WHO.</p>
<p class="dsi-small">The examples use UNICEF and World Bank data. Live reports use the WHO GHO legacy API. <a href="https://shanlong-who.github.io/dsir-country-profile/data.html">Data sources and licences ↗</a></p>
<div class="dsi-actions">
<a class="dsi-button dsi-button-primary" href="https://shanlong-who.github.io/dsir-country-profile/">Preview reports</a>
<a class="dsi-button dsi-button-secondary" href="https://github.com/shanlong-who/dsir-country-profile/releases/latest/download/dsir-country-profile.zip">Download template</a>
</div>
<div class="dsi-hero-links">
<a href="articles/country-profile.html">Follow the tutorial →</a>
<a href="https://github.com/shanlong-who/dsir-country-profile">Project on GitHub ↗</a>
</div>
</div>
<figure>
<a href="https://shanlong-who.github.io/dsir-country-profile/reports/PHL.html"><img src="man/figures/profile-preview.png" width="1280" height="1070" loading="lazy" alt="Open the Philippines report in English"></a>
<figcaption class="dsi-small">Philippines report adapted from UNICEF Data Warehouse (WHO/UNICEF WUENIC, UN IGME) · <a href="https://creativecommons.org/licenses/by/3.0/igo/">CC BY 3.0 IGO</a><br>The World Bank: World Development Indicators: Global Tuberculosis Report, World Health Organization (WHO) · <a href="https://creativecommons.org/licenses/by/4.0/">CC BY 4.0</a> · <a href="https://www.worldbank.org/ext/en/legal/terms-conditions/datasets">World Bank dataset terms</a></figcaption>
</figure>
</section>

<div class="dsi-section dsi-about-grid">
<section class="dsi-roadmap" aria-labelledby="development-roadmap">
<p class="dsi-eyebrow">Package updates</p>
<h2 id="development-roadmap">New in DSIR 1.1.2</h2>
<p>Need only 2015 and 2024? Use <code>year = c(2015, 2024)</code> in a GHO or SDG query. For a single year, write <code>year = 2024</code>.</p>
<p class="dsi-small">Track each cause with <code>ghe_download()</code> or each indicator with <code>sdg_download()</code>. Check the status and retry failed requests.</p>
<a href="articles/DSIR.html#select-years">Choose years and download a batch <span aria-hidden="true">&rarr;</span></a>
<p class="dsi-small"><a href="articles/data-snapshots.html#offline-gho">Try the offline workflow <span aria-hidden="true">&rarr;</span></a></p>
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
<p>Using DSIR in research, teaching or reporting? <a href="https://github.com/shanlong-who/DSIR/issues/new?template=use-case.yml">Share your experience</a></p>
<p class="dsi-small">Sharing is voluntary. Your GitHub issue and username are public. We ask for separate permission to list a case.</p>
<p class="dsi-small">Cite the software with citation("DSIR") and the data with dsir_citation(x).</p>
</div>
<nav class="dsi-resource-links" aria-label="Documentation and package resources">
<a href="authors.html#citation">Cite DSIR →</a>
<a href="reference/dsir_citation.html">Cite the data →</a>
<a href="https://github.com/shanlong-who/DSIR/issues">GitHub Issues →</a>
<a href="articles/technical-overview.html">Technical overview →</a>
<a href="news/index.html">Updates →</a>
<a href="https://cran.r-project.org/package=DSIR">CRAN →</a>
<a href="https://github.com/shanlong-who/DSIR/tree/56c33c0da9ec1071dcef3878b9ca82a78fa785c1/R">DSIR 1.1.2 source code →</a>
<a href="https://github.com/shanlong-who/DSIR/blob/main/.github/CONTRIBUTING.md">How to contribute →</a>
</nav>
</section>

</div>
