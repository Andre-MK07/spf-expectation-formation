# Expectation Formation in Professional Forecasts

**Underreaction in the aggregate, rationality at the individual level? Evidence from forecasts of US residential investment**

Seminar paper for *Expectation Formation and Macroeconomics* (Prof. Mirko Wiederholt), LMU Munich, Winter Term 2026/27.

## Research question
Do professional forecasters under- or overreact to new information when forecasting US real residential fixed investment (RRESINV, 3 quarters ahead), and how can results at the consensus level be reconciled with results at the individual level?

## Data
- **Survey of Professional Forecasters (SPF)**, Federal Reserve Bank of Philadelphia, survey rounds 1981Q3–2026Q3
- Raw sample: 6,917 rows, 244 forecasters, unbalanced panel (9–51 forecasters per quarter)
- Cleaning following Bordalo et al. (2020): outliers more than 5 IQRs from the cross-sectional median removed, forecasters with fewer than 10 observations dropped
- Final panel: **4,052 observations from 105 forecasters**

The SPF is publicly available from the [Philadelphia Fed](https://www.philadelphiafed.org/surveys-and-data/real-time-data-research/survey-of-professional-forecasters). The merged file of forecasts and realizations used here (`spf_forecasts_realizations.csv`) was provided in the seminar and is not included in this repository.

## Methods
| Analysis | Specification | Inference |
|---|---|---|
| Consensus regression (Coibion & Gorodnichenko, 2015) | consensus error on consensus revision | Newey-West SEs (4 lags) |
| Individual regression (Bordalo et al., 2020) | individual error on individual revision, pooled OLS | SEs clustered by forecaster and quarter |
| Robustness | full sample, 1981–2016, excluding 2020 | Cook's distance for influential quarters |

## Main results
- **Consensus forecasts underreact:** β ≈ 1.1–1.2 (excluding 2020 / up to 2016), implying that forecasters update their information roughly every six to seven months, close to what Coibion and Gorodnichenko (2015) find for inflation.
- **Individual forecasts show no under- or overreaction:** β₁ close to zero and insignificant, in line with Bordalo et al. (2020) for this series.
- **COVID-19 matters:** 2020Q2 is by far the most influential quarter (Cook's distance 1.77 vs. 0.61 for the next one) and pushes both estimates toward overreaction.

![Cross-sectional distribution of RRESINV forecasts](figure1_distribution.png)
*Figure 1: Mean, median and 10th–90th percentile of RRESINV forecasts (h = 3) by survey quarter; shaded areas are NBER recessions.*

### Table 1: Consensus regression (Coibion & Gorodnichenko, 2015)
Dependent variable: consensus forecast error. Newey-West standard errors (4 lags) in parentheses.

| | Full sample | 1981–2016 | Excl. 2020 |
|---|---|---|---|
| β (consensus revision) | 0.67 (0.46) | 1.19 (0.31) | 1.08 (0.29) |

For comparison, Bordalo et al. (2020) report β = 1.22 for this series.

### Table 2: Individual regression (Bordalo et al., 2020)
Dependent variable: individual forecast error, pooled OLS. Standard errors clustered by forecaster and quarter in parentheses.

| | Full sample | 1981–2016 | Excl. 2020 |
|---|---|---|---|
| β₁ (individual revision) | −0.16 (0.15) | 0.01 (0.10) | −0.04 (0.09) |
| β₀ (constant) | −1.34 | −0.90 | −1.62 |

## Reproducing the results
1. Install R and the required packages:
   ```r
   install.packages(c("dplyr", "tidyr", "ggplot2", "sandwich", "lmtest", "fixest"))
   ```
2. Place `spf_forecasts_realizations.csv` in the working directory.
3. Run `analysis.R`. It reproduces the sample sizes (Section 2), Figure 1, Tables 1 and 2, the Cook's distance analysis (Section 4.3) and Table A1.

## Author
André Martins Kirschke, B.Sc. Economics, LMU Munich
