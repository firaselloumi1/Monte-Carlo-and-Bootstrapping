# Monte Carlo vs Bootstrapping in R

Two simulation methods that both rely on repeated random sampling, but answer different questions about uncertainty. This repository contains the reproducible R code, charts and numbers behind my LinkedIn carousel *"Monte Carlo vs Bootstrapping"*, built as part of my Statistical Learning studies.

| | **Monte Carlo simulation** | **Bootstrapping** |
|---|---|---|
| Approach | Model-driven | Data-driven |
| Randomness comes from | Specified probability distributions | Resampling the observed data (with replacement) |
| Question answered | *What could happen?* | *How reliable is my estimate?* |
| Typical output | Distribution of outcomes, risk probabilities, percentiles | Standard errors, confidence intervals, estimator variability |
| Main caveat | Results depend on the assumptions built into the model | Assumes a reasonably representative sample; cannot fix bias |

> All data and assumptions are **illustrative**. The sales history is synthetic and the project durations are assumed, not taken from a real project.

## Example 1: Monte Carlo, a project deadline

**Setup.** A project has three parallel workstreams. Each duration is drawn from a Gamma distribution (mean 10 weeks, standard deviation 2 weeks, so shape = 25 and rate = 2.5), and the workstreams are assumed independent. The project finishes when the slowest one finishes, so `T = max(X1, X2, X3)`. I simulate 10,000 projects and estimate `P(T > 10 weeks)`.

![Distribution of simulated project completion times](outputs/chart1_monte_carlo.png)

| Quantity | Value |
|---|---|
| Simulated projects exceeding the 10-week plan (10,000 trials) | **86.1%** |
| Exact probability, `1 - F(10)^3` | 85.4% |
| 95th percentile of completion time | **14.7 weeks** |
| Mean project duration | 11.8 weeks |

The exact value is available here only because the workstreams are independent and Gamma-distributed. It serves as a check: the 10,000-trial estimate (86.1%) lies within its own 95% Monte Carlo error of about ±0.7 percentage points.

### Brute force converges

The Monte Carlo error shrinks like `1/√N`, so 100x more trials buys 10x more precision.

![Convergence of the Monte Carlo estimate](outputs/chart2_convergence.png)

## Example 2: Bootstrapping, inventory planning

**Setup.** 104 weeks of synthetic weekly unit sales (negative binomial, mean 480). The sample mean is only an estimate, so I resample the 104 weeks with replacement 10,000 times, recompute the mean each time, and read the uncertainty from the resulting empirical sampling distribution.

![Bootstrap distribution of the mean weekly demand](outputs/chart3_bootstrap.png)

| Quantity | Value |
|---|---|
| Sample mean weekly demand | **490 units** (489.6) |
| 95% bootstrap confidence interval (percentile method) | **464 to 516 units** |
| Bootstrap standard error | 13.4 units |
| Classical t-interval (sanity check) | 463 to 516 units |

For a sample mean the classical formula works too, which is why the two intervals agree. The bootstrap becomes most valuable for statistics without a simple formula, such as medians, ratios and quantiles.

## Quick start

```bash
git clone https://github.com/<your-username>/monte-carlo-vs-bootstrapping-r.git
cd monte-carlo-vs-bootstrapping-r
Rscript -e 'install.packages(c("ggplot2", "ragg"))'   # once
Rscript R/monte_carlo_vs_bootstrapping.R
```

Run it from the repository root. The script writes three PNG charts and `numbers.csv` (every figure quoted above) to `outputs/`.

**Reproducibility.** The script uses `set.seed(2026)` and the order of random draws matters, so keep the sections in their current order. Tested with R 4.3.3, ggplot2 3.4.4 and ragg 1.2.7. Results may differ slightly across R versions that use a different random-number generator.

To use your own data for the bootstrap, replace the synthetic line in section 3 with `demand <- read.csv("sales.csv")$units_sold`.

## Assumptions and limitations

- **Monte Carlo** is only as good as its assumptions. The three workstream durations are assumed independent, whereas real project activities are often correlated.
- **Bootstrapping** assumes the observed sample is reasonably representative of the population. It measures sampling uncertainty but cannot correct a biased sample. For seasonal or dependent time-series data, such as weekly sales with seasonality, a block bootstrap is more appropriate than the plain resampling used here.
- Technically, bootstrapping is itself a Monte Carlo technique: the difference is that the randomness comes from your data rather than from an assumed model.

## Repository structure

```
.
├── R/
│   └── monte_carlo_vs_bootstrapping.R   # simulation, bootstrap and charts
├── outputs/
│   ├── chart1_monte_carlo.png
│   ├── chart2_convergence.png
│   ├── chart3_bootstrap.png
│   └── numbers.csv                      # every number quoted in the post
├── carousel/
│   └── Monte_Carlo_vs_Bootstrapping_Carousel.pdf   # LinkedIn carousel (13 slides)
├── LICENSE
└── README.md
```

## Carousel

The LinkedIn carousel that accompanies this code is in [`carousel/`](carousel/Monte_Carlo_vs_Bootstrapping_Carousel.pdf).

## Author

**Firas Elloumi**, MSc student in Economics and Data Science.

## License

Released under the [MIT License](LICENSE).
