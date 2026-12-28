# =====================================================================
# Seminar "Expectation Formation and Macroeconomics" (Prof. Wiederholt)
# Winter Term 2026/27 - Term paper code
# Author: André Martins Kirschke
# Topic 17: RRESINV (real residential fixed investment), horizon h = 3
#
# This script reproduces all results reported in the paper:
#   Section 2  - data selection and cleaning (sample sizes)
#   Figure 1   - cross-sectional distribution of forecasts
#   Table 1    - consensus regression (Coibion and Gorodnichenko 2015)
#   Table 2    - individual regression (Bordalo et al. 2020)
#   Section 4.3 - Cook's distance of 2020Q2
#   Table A1   - consensus forecasts around the COVID-19 recession
#
# Required packages (install once):
# install.packages(c("dplyr", "tidyr", "ggplot2", "sandwich", "lmtest", "fixest"))
# =====================================================================

library(dplyr)
library(tidyr)
library(ggplot2)
library(sandwich)   # Newey-West standard errors
library(lmtest)     # coeftest()
library(fixest)     # OLS with two-way clustered standard errors

# Set the working directory to the folder containing the data, e.g.:
# setwd("~/Desktop/R expectation formation")


# ---------------------------------------------------------------------
# 1. Load data and select variable and horizon
# ---------------------------------------------------------------------
data <- read.csv("spf_forecasts_realizations.csv")

my_data <- data |>
  filter(variable == "RRESINV", horizon == 3) |>
  mutate(date = year + (quarter - 1) / 4)   # survey quarter, e.g. 1990.25 = 1990Q2

# Raw data (Section 2.1)
nrow(my_data)                      # 6,917 rows
range(my_data$date)                # forecasts from 1981Q3 to 2026Q3
length(unique(my_data$id))         # 244 forecasters
sum(!is.na(my_data$forecast))      # 5,841 forecasts

# Forecasters per quarter: mean ~32, min 9, max 51 (unbalanced panel)
per_quarter <- my_data |>
  group_by(date) |>
  summarise(n = sum(!is.na(forecast)))
summary(per_quarter$n)


# ---------------------------------------------------------------------
# 2. Data cleaning (following Bordalo et al. 2020)
#    (i)   in each quarter, drop forecasts more than 5 interquartile
#          ranges (IQR) away from the cross-sectional median
#    (ii)  compute errors and revisions only after step (i)
#    (iii) keep forecasters with at least 10 observations
# ---------------------------------------------------------------------
remove_outliers <- function(x) {
  med <- median(x, na.rm = TRUE)
  iqr <- IQR(x, na.rm = TRUE)
  ifelse(abs(x - med) > 5 * iqr, NA, x)
}

# (i) quarter by quarter, separately for current and previous forecasts
clean_data <- my_data |>
  group_by(date) |>
  mutate(
    forecast      = remove_outliers(forecast),
    forecast_prev = remove_outliers(forecast_prev)
  ) |>
  ungroup()

sum(!is.na(my_data$forecast))      - sum(!is.na(clean_data$forecast))       # 6 removed
sum(!is.na(my_data$forecast_prev)) - sum(!is.na(clean_data$forecast_prev))  # 6 removed

# (ii) individual forecast errors and revisions
clean_data <- clean_data |>
  mutate(
    error    = actual - forecast,          # ex-post forecast error
    revision = forecast - forecast_prev    # ex-ante forecast revision
  )

# (iii) at least 10 observations with both an error and a revision
clean_data <- clean_data |>
  group_by(id) |>
  mutate(n_obs = sum(!is.na(error) & !is.na(revision))) |>
  ungroup() |>
  filter(n_obs >= 10)

length(unique(clean_data$id))                                 # 105 forecasters
sum(!is.na(clean_data$error) & !is.na(clean_data$revision))   # 4,052 observations


# ---------------------------------------------------------------------
# 3. Figure 1: cross-sectional distribution of forecasts
# ---------------------------------------------------------------------
moments <- clean_data |>
  filter(!is.na(forecast)) |>
  group_by(date) |>
  summarise(
    Mean   = mean(forecast),
    Median = median(forecast),
    P10    = quantile(forecast, 0.10),
    P90    = quantile(forecast, 0.90),
    n      = n()
  )

# Number of forecasters in the cleaned panel in the early 1980s (fewer than 20)
range(moments$n[moments$date < 1986])

# NBER recessions, approximated in quarters
recessions <- data.frame(
  start = c(1981.50, 1990.50, 2001.00, 2007.75, 2020.00),
  end   = c(1982.75, 1991.00, 2001.75, 2009.25, 2020.25)
)

lines_long <- moments |>
  pivot_longer(c(Mean, Median), names_to = "moment", values_to = "value")

fig1 <- ggplot() +
  geom_rect(data = recessions,
            aes(xmin = start, xmax = end, ymin = -Inf, ymax = Inf),
            fill = "grey85", alpha = 0.8) +
  geom_hline(yintercept = 0, colour = "grey50", linewidth = 0.3) +
  geom_ribbon(data = moments,
              aes(x = date, ymin = P10, ymax = P90, fill = "10th-90th percentile"),
              colour = "steelblue", linewidth = 0.3, alpha = 0.35) +
  geom_line(data = lines_long,
            aes(x = date, y = value, colour = moment, linetype = moment),
            linewidth = 0.7) +
  scale_fill_manual(values = c("10th-90th percentile" = "steelblue")) +
  scale_colour_manual(values = c(Mean = "firebrick", Median = "black")) +
  scale_linetype_manual(values = c(Mean = "solid", Median = "dashed")) +
  labs(x = "Survey quarter", y = "Forecast (%)",
       fill = NULL, colour = NULL, linetype = NULL) +
  theme_minimal(base_size = 11) +
  theme(legend.position = "bottom")

fig1
ggsave("figure1_distribution.png", fig1, width = 16, height = 9, units = "cm", dpi = 300)


# ---------------------------------------------------------------------
# 4. Table 1: consensus regression (Coibion and Gorodnichenko 2015)
#    consensus error_t = c + beta * consensus revision_t + u_t
#    Newey-West standard errors with 4 lags (overlapping horizons, h = 3)
# ---------------------------------------------------------------------
consensus <- clean_data |>
  group_by(date) |>
  summarise(
    actual        = first(actual),
    forecast      = mean(forecast,      na.rm = TRUE),
    forecast_prev = mean(forecast_prev, na.rm = TRUE)
  ) |>
  mutate(
    error_c    = actual - forecast,
    revision_c = forecast - forecast_prev
  ) |>
  filter(!is.na(error_c), !is.na(revision_c))

nrow(consensus)        # 173 quarters
max(consensus$date)    # last survey: 2025Q3

nw <- function(model) NeweyWest(model, lag = 4, prewhite = FALSE)

cg_full   <- lm(error_c ~ revision_c, data = consensus)
cg_2016   <- lm(error_c ~ revision_c, data = filter(consensus, date < 2017))
cg_no2020 <- lm(error_c ~ revision_c, data = filter(consensus, !(date >= 2020 & date < 2021)))

coeftest(cg_full,   vcov = nw(cg_full))     # beta = 0.67 (0.46)
coeftest(cg_2016,   vcov = nw(cg_2016))     # beta = 1.19 (0.31), Bordalo et al.: 1.22
coeftest(cg_no2020, vcov = nw(cg_no2020))   # beta = 1.08 (0.29)
sapply(list(cg_full, cg_2016, cg_no2020), function(m) c(N = nobs(m), R2 = summary(m)$r.squared))

# Section 4.1: implied information rigidity
beta  <- c(full = coef(cg_full)[2], y2016 = coef(cg_2016)[2], no2020 = coef(cg_no2020)[2])
lambda <- beta / (1 + beta)          # sticky information: share not updating
G      <- 1 / (1 + beta)             # noisy information: Kalman gain
duration_quarters <- 1 / (1 - lambda)
round(rbind(beta, lambda, G, duration_quarters), 2)

# Section 4.3: influence of 2020Q2 (Cook's distance)
consensus$cooks_d <- cooks.distance(cg_full)
consensus |> arrange(desc(cooks_d)) |> select(date, revision_c, error_c, cooks_d) |> head(3)
# 2020Q2: 1.77; next most influential quarter: 0.61


# ---------------------------------------------------------------------
# 5. Table 2: individual regression (Bordalo et al. 2020)
#    error_it = beta0 + beta1 * revision_it + u_it, pooled OLS
#    Standard errors clustered by forecaster and by quarter
# ---------------------------------------------------------------------
panel <- clean_data |> filter(!is.na(error), !is.na(revision))

bgms_full   <- feols(error ~ revision, data = panel, cluster = ~ id + date)
bgms_2016   <- feols(error ~ revision, data = filter(panel, date < 2017), cluster = ~ id + date)
bgms_no2020 <- feols(error ~ revision, data = filter(panel, !(date >= 2020 & date < 2021)),
                     cluster = ~ id + date)

etable(bgms_full, bgms_2016, bgms_no2020,
       headers = c("Full sample", "1981-2016", "Excl. 2020"),
       signif.code = c("***" = 0.01, "**" = 0.05, "*" = 0.10))
# beta1: -0.16 (0.15), 0.01 (0.10), -0.04 (0.09); beta0: -1.34, -0.90, -1.62


# ---------------------------------------------------------------------
# 6. Table A1: consensus forecasts around the COVID-19 recession
# ---------------------------------------------------------------------
consensus |>
  filter(date >= 2019.75, date <= 2020.75) |>
  transmute(date, previous_forecast = forecast_prev, forecast,
            revision = revision_c, realized = actual, error = error_c) |>
  mutate(across(-date, ~ round(.x, 1)))
