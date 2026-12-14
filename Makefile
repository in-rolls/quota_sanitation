.PHONY: replication validation lint test check

replication:
	Rscript --vanilla code/replication/01_table2.R
	Rscript --vanilla code/replication/02_table3_robustness.R
	Rscript --vanilla code/replication/03_table3_dose_response.R
	Rscript --vanilla code/replication/04_power_sensitivity.R
	Rscript --vanilla code/replication/05_mnrega.R

validation:
	Rscript --vanilla code/validation/01_data_density.R
	Rscript --vanilla code/validation/02_sensitivity_analysis.R
	Rscript --vanilla code/validation/03_calibration_check.R
	Rscript --vanilla code/validation/04_figure_c2_extended.R

lint:
	Rscript --vanilla -e 'l <- unlist(lapply(c("code/replication", "code/validation", "tests/testthat"), lintr::lint_dir), recursive = FALSE); print(l); stopifnot(length(l) == 0L)'

test:
	Rscript --vanilla -e 'testthat::test_dir("tests/testthat", stop_on_failure = TRUE)'

check: lint test
