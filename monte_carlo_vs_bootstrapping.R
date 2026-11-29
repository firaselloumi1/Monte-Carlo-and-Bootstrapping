# ==============================================================================
# Monte Carlo vs Bootstrapping in R
# Author  : Firas Elloumi
# Purpose : Reproduce every chart and number used in the accompanying LinkedIn
#           carousel (illustrative data and assumptions only).
# Requires: R >= 4.0, ggplot2, ragg   ->  install.packages(c("ggplot2", "ragg"))
# Run from the repository root:  Rscript R/monte_carlo_vs_bootstrapping.R
# Output  : outputs/chart1_monte_carlo.png, chart2_convergence.png,
#           chart3_bootstrap.png and outputs/numbers.csv
# Note    : the order of the random draws below matters for reproducibility
#           (set.seed(2026)); do not reorder the sections.
# ==============================================================================
library(ggplot2)
set.seed(2026)
dir.create("outputs", showWarnings = FALSE)

navy  <- "#021B42"
coral <- "#EC5F48"
soft  <- "#D5DBE8"
ink   <- navy

theme_li <- theme_minimal(base_size = 17) +
  theme(plot.title.position = "plot",
        axis.title    = element_text(colour = ink, size = 14),
        axis.text     = element_text(colour = "grey30", size = 12),
        panel.grid.minor   = element_blank(),
        panel.grid.major.x = element_blank(),
        panel.grid.major.y = element_line(colour = "grey90"),
        plot.background = element_rect(fill = "white", colour = NA),
        plot.margin = margin(14, 18, 10, 10))

# ---------------------------------------------------------------
# 1) MONTE CARLO - project plan with 3 parallel workstreams
#    each ~ Gamma(mean 10 wk, sd 2 wk); project ends with the SLOWEST.
# ---------------------------------------------------------------
n    <- 10000
draw <- function(n, mean = 10, sd = 2) rgamma(n, shape = (mean/sd)^2, rate = mean/sd^2)
project <- pmax(draw(n), draw(n), draw(n))

p_miss <- mean(project > 10)                          # Monte Carlo estimate
q95    <- unname(quantile(project, 0.95))
p_mean <- mean(project)

# exact answer (possible here because the tasks are independent):
# P(max <= 10) = F(10)^3
p_exact <- 1 - pgamma(10, shape = 25, rate = 2.5)^3
q95_ex  <- uniroot(function(q) pgamma(q, 25, 2.5)^3 - 0.95, c(8, 25))$root
mc_se   <- sqrt(p_miss * (1 - p_miss) / n)            # Monte Carlo standard error

g1 <- ggplot(data.frame(weeks = project), aes(weeks)) +
  geom_histogram(aes(fill = weeks > 10), bins = 60, colour = "white", show.legend = FALSE) +
  scale_fill_manual(values = c("FALSE" = soft, "TRUE" = coral)) +
  geom_vline(xintercept = 10,  linewidth = 1.4, colour = navy) +
  geom_vline(xintercept = q95, linewidth = 1.1, colour = navy, linetype = "dashed") +
  annotate("text", x = 10,  y = Inf, label = "Plan:\n10 weeks",
           hjust = 1.1, vjust = 1.5, fontface = "bold", colour = navy, size = 5.6) +
  annotate("text", x = q95, y = Inf, label = sprintf("95th percentile:\n%.1f weeks", q95),
           hjust = -0.08, vjust = 1.5, fontface = "bold", colour = navy, size = 5.6) +
  labs(x = "Project completion time (weeks)", y = "Simulated outcomes (of 10,000)") +
  theme_li

# ---------------------------------------------------------------
# 2) BRUTE FORCE in action: the estimate converges as trials grow
#    error shrinks like 1/sqrt(N)  ->  100x more trials = 10x precision
# ---------------------------------------------------------------
N      <- 100000
sim    <- pmax(draw(N), draw(N), draw(N)) > 10
run_p  <- cumsum(sim) / seq_len(N)
p_1M   <- mean(pmax(draw(1e6), draw(1e6), draw(1e6)) > 10)  # kept: preserves the RNG stream
k      <- seq_len(N)
conv   <- data.frame(n = k, est = run_p,
                     lo = pmax(0, p_exact - 1.96 * sqrt(p_exact * (1 - p_exact) / k)),
                     hi = pmin(1, p_exact + 1.96 * sqrt(p_exact * (1 - p_exact) / k)))
conv   <- conv[conv$n >= 10, ]

g2 <- ggplot(conv, aes(n)) +
  geom_ribbon(aes(ymin = lo, ymax = hi), fill = soft, alpha = 0.85) +
  geom_line(aes(y = est), colour = coral, linewidth = 1.1) +
  geom_hline(yintercept = p_exact, colour = navy, linetype = "dashed", linewidth = 1) +
  scale_x_log10(labels = function(x) format(x, big.mark = ",", scientific = FALSE)) +
  scale_y_continuous(labels = function(x) paste0(round(100 * x), "%")) +
  coord_cartesian(ylim = c(0.55, 1)) +
  annotate("text", x = 1e5, y = p_exact, label = sprintf("exact value: %.1f%%", 100 * p_exact),
           vjust = 2.4, hjust = 1, fontface = "bold", colour = navy, size = 5.4) +
  annotate("text", x = 12, y = 0.6, label = "grey band = 95% sampling error",
           hjust = 0, fontface = "bold", colour = "grey35", size = 4.8) +
  labs(x = "Number of simulated trials (log scale)",
       y = "Estimated P(project misses plan)") +
  theme_li + theme(panel.grid.major.x = element_line(colour = "grey92"))

# ---------------------------------------------------------------
# 3) BOOTSTRAPPING - how stable is the estimated average demand?
#    Synthetic sales history for illustration.
#    Real data: demand <- read.csv("sales.csv")$units_sold
# ---------------------------------------------------------------
demand <- rnbinom(104, mu = 480, size = 12)    # 104 weeks of unit sales
B      <- 10000
boot   <- replicate(B, mean(sample(demand, replace = TRUE)))   # resampling WITH replacement
ci     <- unname(quantile(boot, c(0.025, 0.975)))              # percentile interval
xbar   <- mean(demand)
boot_se <- sd(boot)
t_ci   <- xbar + c(-1, 1) * qt(0.975, length(demand) - 1) * sd(demand) / sqrt(length(demand))

g3 <- ggplot(data.frame(m = boot), aes(m)) +
  geom_histogram(aes(fill = m >= ci[1] & m <= ci[2]), bins = 60, colour = "white", show.legend = FALSE) +
  scale_fill_manual(values = c("FALSE" = soft, "TRUE" = coral)) +
  geom_vline(xintercept = xbar, linewidth = 1.4, colour = navy) +
  geom_vline(xintercept = ci,   linewidth = 1.1, colour = navy, linetype = "dashed") +
  annotate("label", x = xbar, y = Inf, label = sprintf("Sample mean: %.0f units", xbar),
           vjust = 1.3, fontface = "bold", colour = navy, fill = "white", label.size = 0, size = 5.6) +
  scale_x_continuous(labels = function(x) format(x, big.mark = ",", scientific = FALSE)) +
  scale_y_continuous(expand = expansion(mult = c(0.02, 0.12))) +
  labs(x = "Mean weekly demand in each resample (units)", y = "Resamples (of 10,000)") +
  theme_li

# ---------------------------------------------------------------
# export
# ---------------------------------------------------------------
ggsave("outputs/chart1_monte_carlo.png",   g1, width = 8.6, height = 6, dpi = 200, device = ragg::agg_png)
ggsave("outputs/chart2_convergence.png",   g2, width = 8.6, height = 6, dpi = 200, device = ragg::agg_png)
ggsave("outputs/chart3_bootstrap.png",     g3, width = 8.6, height = 6, dpi = 200, device = ragg::agg_png)

nums <- data.frame(
  quantity = c("MC estimate P(miss plan), 10k trials", "MC standard error (10k trials)",
               "Exact P(miss plan)", "MC estimate, 1M trials",
               "95th percentile, 10k trials", "95th percentile, exact",
               "Mean project duration (weeks)",
               "Sample mean demand", "Bootstrap SE", "Bootstrap 95% CI low", "Bootstrap 95% CI high",
               "t-interval low", "t-interval high"),
  value = c(p_miss, mc_se, p_exact, p_1M, q95, q95_ex, p_mean,
            xbar, boot_se, ci[1], ci[2], t_ci[1], t_ci[2]))
write.csv(nums, "outputs/numbers.csv", row.names = FALSE)
print(nums, digits = 5)
