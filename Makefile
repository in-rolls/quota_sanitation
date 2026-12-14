.PHONY: run validation lint test check

run:
	Rscript --vanilla scripts/99_run_all.R

validation:
	Rscript --vanilla scripts/06_data_density.R
	Rscript --vanilla scripts/07_sensitivity_analysis.R
	Rscript --vanilla scripts/08_calibration_check.R
	Rscript --vanilla scripts/09_figure_c2_extended.R

lint:
	Rscript --vanilla -e 'l <- unlist(lapply(c("R", "scripts", "tests/testthat"), lintr::lint_dir), recursive = FALSE); print(l); stopifnot(length(l) == 0L)'

test:
	Rscript --vanilla -e 'testthat::test_dir("tests/testthat", stop_on_failure = TRUE)'

check: lint test
