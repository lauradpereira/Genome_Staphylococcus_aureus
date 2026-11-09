THREADS = 2
MIN_QUAL = 20
MIN_LENGTH = 100

.PHONY: all bootstrap

all: bootstrap

bootstrap:
	mkdir -p data/raw_data data/cleaned_data
	mkdir -p data/reference
	mkdir -p analysis/qc_reports
	mkdir -p analysis/assemblies
	mkdir -p analysis/evaluation
	mkdir -p analysis/annotation
	mkdir -p results scripts deliverables
