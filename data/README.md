# Data provenance

- **Archived input:** `raw/smoking.dta` (38,124 bytes), downloaded November 10, 2026.
- **Source:** the original authors' Stata software repository, [j-hai/synth-stata](https://github.com/j-hai/synth-stata), [`s/smoking.dta`](https://raw.githubusercontent.com/j-hai/synth-stata/main/s/smoking.dta).
- **Integrity:** `raw/SHA256SUMS` records the SHA-256 of the exact downloaded file. All fitting uses this local archive, so future upstream changes cannot silently change a rerun.
- **Study:** Abadie, Diamond, and Hainmueller (2010), JASA 105(490), 493–505, [DOI](https://doi.org/10.1198/jasa.2009.ap08746).
- **Processed copy:** `processed/smoking.csv` preserves the supplied numeric state code, adds its decoded state name, and sorts by state and year. No observations or donor states are added.

The panel contains 39 states, 31 years (1970–2000), and 1,209 observations. California is state code 3; the other 38 states are the paper's donor pool. The outcome is complete. Covariates have missing observations outside the selected windows. The analysis checks completeness within every selected window and does not impute.

| Variable | Meaning | Window used for fitting |
|---|---|---|
| `state` | Original numeric identifier; labels decoded as `state_name` | All 39 states |
| `year` | Calendar year | 1970–2000 |
| `cigsale` | Tax-paid cigarette packs sold per resident per year | Outcome: 1970–2000; outcome loss: 1970–1988; lag predictors: 1975, 1980, 1988 |
| `lnincome` | Log per-capita state income, in 1997 dollars | Mean, 1980–1988 |
| `age15to24` | Population share aged 15–24, stored as a fraction | Mean, 1980–1988 |
| `retprice` | Average cigarette pack retail price, including applicable state sales tax, in cents | Mean, 1980–1988 |
| `beer` | Per-capita malt beverage consumption, in gallons | Mean, 1984–1988 |

ADH Table 1 labels the income variable as log GDP per capita; Appendix A describes it as personal income. We preserve the supplied `lnincome` without redefining it. The displayed age share is multiplied by 100 to match the paper's percentage units.

Original underlying sources, from the supplied paper's Appendix A: Orzechowski and Walker (2005), *The Tax Burden on Tobacco*, for sales and prices; the Census/Statistical Abstract and CPI conversion for income; the U.S. Census Bureau for age composition; and the Beer Institute's *Brewer's Almanac* for beer consumption.

The distributed file has no population-count variable. Published population-weighted control predictor means are retained only as clearly labeled reference values. The analysis does not claim to recompute that column or the paper's national Figure 1. `original_paper.txt` is a convenience extraction of the PDF supplied in this workspace, not an additional data source.
