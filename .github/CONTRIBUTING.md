# Contributing to DSIR

Check the [guides and reference](https://shanlong-who.github.io/DSIR/) and
[existing issues](https://github.com/shanlong-who/DSIR/issues) first.

- [Ask a question](https://github.com/shanlong-who/DSIR/issues/new?template=question.yml) about a task or an example.
- [Report a bug](https://github.com/shanlong-who/DSIR/issues/new?template=bug.yml) with steps to reproduce it.
- [Suggest a change](https://github.com/shanlong-who/DSIR/issues/new?template=feature.yml) to the package or documentation.
- [Share a use case](https://github.com/shanlong-who/DSIR/issues/new?template=use-case.yml) if you would like to describe your work.

**Issues and pull requests are public.** Use public or synthetic examples.
Remove personal details, patient records, credentials, private links, local
paths and confidential material from code, screenshots and logs.

For [citations](https://shanlong-who.github.io/DSIR/authors.html#citation),
use `citation("DSIR")` for the package and `dsir_citation(x)` for a supported
data result. Check the original source and fill in any missing details.

## Code and documentation

Discuss substantial changes in an issue first. Keep each pull request focused
and explain how you tested it. Edit function help in the roxygen comments in
`R/` and run `devtools::document()` after changing them. Edit tutorials in
`vignettes/`. Flag changes that affect translations.

For code changes, add an offline regression test under `tests/testthat/`.
Run `devtools::test()` and `devtools::check()` from the package root.
Include any failures or skipped checks in the pull request. Live API tests
require explicit opt-in with `DSIR_RUN_LIVE_TESTS=true`.

## How we review use cases

Sharing is voluntary. The issue is public even if you leave the permission
box empty. We require explicit permission before including a case in the
register or featuring it elsewhere. To change that permission, comment on
the issue. An account or affiliation alone cannot establish endorsement.

For each permitted project, keep one row in the adoption register. Record a
stable `case_id`, issue URL, application area, type of use, evidence URL,
review date and `level`. Record `permission` and `verified` as TRUE or FALSE.
Check the source for an explicit link to DSIR. Mark unsupported claims as
unverified. Recheck permission and evidence before sharing any summary.

| Level | Evidence for the highest level supported |
| --- | --- |
| L0 | Training or a demonstration introduced DSIR. |
| L1 | An individual used DSIR for a task. |
| L2 | A public report, repository or lesson documents the use of DSIR. |
| L3 | Dated outputs show repeated use in an operational workflow. |
| L4 | An institution formally documents its adoption of DSIR. |

Count each project once per review. Keep training exposure separate from
use. Describe endorsement only when an authorized public statement says so.
For a register data frame named `cases`, this gives the verified counts.

```r
stopifnot(!anyNA(cases$case_id), !anyDuplicated(cases$case_id))
reviewed <- subset(cases, permission & verified)
table(factor(reviewed$level, levels = paste0("L", 0:4)))
```

Each month, record the source and date for CRAN downloads, GitHub stars
and forks. Review public citations, teaching materials and use cases
quarterly. Report downloads separately from projects. Neither count
estimates unique users. These forms collect no background usage data.
