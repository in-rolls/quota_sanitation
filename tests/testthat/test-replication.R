library(testthat)

root <- normalizePath(file.path("..", ".."), winslash = "/", mustWork = TRUE)
source(file.path(root, "code", "replication", "00_utils.R"))

test_that("iv_formula constructs valid 2SLS formula strings", {
  fml <- iv_formula("coverage16_17")
  expect_match(fml, "^coverage16_17 ~ femalereservation")
  expect_match(fml, "\\| .*femaleinstrument \\+ inst_x_muslim$")
})

test_that("all expected replication CSV outputs exist and are non-empty", {
  expected <- c(
    "table2_by_state.csv",
    "table2_control_sensitivity.csv",
    "dose_response_preferences.csv",
    "gam_table2.csv",
    "pretrends.csv",
    "specification_curve.csv",
    "leave_one_out.csv",
    "did_robustness.csv",
    "dose_response_coverage.csv",
    "power_analysis.csv",
    "sensitivity_analysis.csv",
    "mnrega_main.csv",
    "mnrega_heterogeneous.csv"
  )
  for (f in expected) {
    p <- file.path(root, "output", "replication", f)
    expect_true(file.exists(p), info = paste("Missing:", f))
    d <- read.csv(p)
    expect_gt(nrow(d), 0L, label = f)
  }
})

test_that("key headline replication estimates match documented values", {
  spec <- read.csv(file.path(root, "output", "replication", "specification_curve.csv"))
  expect_equal(nrow(spec), 50L)
  expect_equal(sum(spec$pval < 0.05), 23L)
  expect_equal(sum(spec$pval < 0.10), 50L)
})
