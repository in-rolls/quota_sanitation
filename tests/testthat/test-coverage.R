library(testthat)

test_that("slower additions can coexist with rising coverage", {
  withr::local_dir(file.path("..", ".."))
  source("scripts/02_table3_robustness.R", local = TRUE)
  sample_gp <- data.frame(
    coverage16_17 = c(12, 0), coverage15_16 = c(20, 1), hhtotal = c(200, 0),
    hhcoverage_16 = c(50, NA), hhcoverage_17 = c(56, NA)
  )
  result <- coverage_measures(sample_gp)
  expect_equal(result$annual_pct, c(6, NA_real_))
  expect_equal(result$coverage16_17 - result$coverage15_16, c(-8, -1))
  expect_equal(result$hhcoverage_17 - result$hhcoverage_16, result$annual_pct)
})

test_that("saved contrasts distinguish annual rates from cumulative coverage", {
  rates <- read.csv("../../output/replication/coverage_rates.csv")
  expect_equal(rates$outcome, c("annual_pct", "hhcoverage_17"))
  expect_equal(rates$n, c(7259, 7259))
  expect_equal(round(rates$points_per_ten_point_share, 2), c(2.83, 1.96))
  expect_equal(round(rates$p, 3), c(0.008, 0.310))
  survey <- read.csv("../../output/replication/table2_control_sensitivity.csv")
  slopes <- subset(survey, specification == "1b_both_slopes")
  expect_equal(slopes$interaction_coef, c(0.1362, 0.357, 0.3564, 0.238))
})
