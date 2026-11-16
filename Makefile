THREADS = 2
MIN_QUAL = 20
MIN_LENGTH = 100
GENOME_SIZE = 2.7m

.PHONY: all bootstrap download_data download_reference qc clean_illumina assemble_nanopore assemble_illumina assemble_hybrid evaluate_quast evaluate_busco

all: bootstrap download_data download_reference qc clean_illumina assemble_nanopore assemble_illumina assemble_hybrid evaluate_quast evaluate_busco

bootstrap:
	mkdir -p data/raw_data data/cleaned_data
	mkdir -p data/reference
	mkdir -p analysis/qc_reports
	mkdir -p analysis/assemblies
	mkdir -p analysis/evaluation
	mkdir -p analysis/annotation
	mkdir -p results scripts deliverables

# Download dos dados
download_data: \
	data/raw_data/SRR13745244_1.fastq.gz \
	data/raw_data/SRR13745244_2.fastq.gz \
	data/raw_data/SRR13745250_1.fastq.gz

# Illumina - read 1
data/raw_data/SRR13745244_1.fastq.gz:
	mkdir -p $(dir $@)
	curl -fL --retry 5 -C - -o $@.tmp https://ftp.sra.ebi.ac.uk/vol1/fastq/SRR137/044/SRR13745244/SRR13745244_1.fastq.gz
	echo "2c8b27b96569e4fa8fb9f5b2b72e9a81  $@.tmp" | md5sum -c -
	mv $@.tmp $@

# Illumina - read 2
data/raw_data/SRR13745244_2.fastq.gz:
	mkdir -p $(dir $@)
	curl -fL --retry 5 -C - -o $@.tmp https://ftp.sra.ebi.ac.uk/vol1/fastq/SRR137/044/SRR13745244/SRR13745244_2.fastq.gz
	echo "abefeee763c99f696302b6aae32e2de0  $@.tmp" | md5sum -c -
	mv $@.tmp $@

# Nanopore
data/raw_data/SRR13745250_1.fastq.gz:
	mkdir -p $(dir $@)
	curl -fL --retry 5 -C - -o $@.tmp https://ftp.sra.ebi.ac.uk/vol1/fastq/SRR137/050/SRR13745250/SRR13745250_1.fastq.gz
	echo "1696954a62e8311fc88a07e8236e3fe8  $@.tmp" | md5sum -c -
	mv $@.tmp $@

# Download do genoma de referencia

download_reference: data/reference/GCA_018093205.1.fna

data/reference/GCA_018093205.1.fna:
	mkdir -p $(dir $@)
	wget -O $@.tmp "https://www.ebi.ac.uk/ena/browser/api/fasta/GCA_018093205.1?download=true" && mv $@.tmp $@

# Controlo de qualidade (QC)

qc: analysis/qc_reports/qc.html

# FastQC
analysis/qc_reports/%_fastqc.html: data/raw_data/%.fastq.gz
	mkdir -p $(dir $@)
	fastqc -t $(THREADS) --outdir $(dir $@) $<

# MultiQC
analysis/qc_reports/qc.html: \
	analysis/qc_reports/SRR13745244_1_fastqc.html \
	analysis/qc_reports/SRR13745244_2_fastqc.html \
	analysis/qc_reports/SRR13745250_1_fastqc.html
	multiqc --force -o $(dir $@) -n qc.html $(dir $@)

# Limpeza dos dados Illumina

clean_illumina: data/cleaned_data/SRR13745244_1.clean.fastq.gz data/cleaned_data/SRR13745244_2.clean.fastq.gz

data/cleaned_data/SRR13745244_1.clean.fastq.gz data/cleaned_data/SRR13745244_2.clean.fastq.gz &: data/raw_data/SRR13745244_1.fastq.gz data/raw_data/SRR13745244_2.fastq.gz
	mkdir -p data/cleaned_data analysis/qc_reports
	fastp \
		-i data/raw_data/SRR13745244_1.fastq.gz \
		-I data/raw_data/SRR13745244_2.fastq.gz \
		-o data/cleaned_data/SRR13745244_1.clean.fastq.gz \
		-O data/cleaned_data/SRR13745244_2.clean.fastq.gz \
		-h analysis/qc_reports/illumina_fastp.html \
		-j analysis/qc_reports/illumina_fastp.json \
		-q $(MIN_QUAL) -l $(MIN_LENGTH) \
		--detect_adapter_for_pe \
		-w $(THREADS)

# Montagem Nanopore-only com Flye
assemble_nanopore: analysis/assemblies/flye_assembly/assembly.fasta

analysis/assemblies/flye_assembly/assembly.fasta: data/raw_data/SRR13745250_1.fastq.gz
	mkdir -p analysis/assemblies
	flye --nano-raw $< \
	    --out-dir analysis/assemblies/flye_assembly \
	    --genome-size $(GENOME_SIZE) \
	    --threads $(THREADS)

# Montagem Illumina-only com SPAdes

assemble_illumina: analysis/assemblies/spades_illumina_only/scaffolds.fasta

analysis/assemblies/spades_illumina_only/scaffolds.fasta: data/cleaned_data/SRR13745244_1.clean.fastq.gz data/cleaned_data/SRR13745244_2.clean.fastq.gz
	mkdir -p analysis/assemblies
	rm -rf analysis/assemblies/spades_illumina_only
	spades.py \
		--pe1-1 data/cleaned_data/SRR13745244_1.clean.fastq.gz \
		--pe1-2 data/cleaned_data/SRR13745244_2.clean.fastq.gz \
		-o analysis/assemblies/spades_illumina_only \
		-t $(THREADS)

# Montagem hibrida - Illumina + Nanopore

assemble_hybrid: analysis/assemblies/spades_hybrid/scaffolds.fasta

analysis/assemblies/spades_hybrid/scaffolds.fasta: data/cleaned_data/SRR13745244_1.clean.fastq.gz data/cleaned_data/SRR13745244_2.clean.fastq.gz data/raw_data/SRR13745250_1.fastq.gz
	mkdir -p analysis/assemblies
	rm -rf analysis/assemblies/spades_hybrid
	spades.py \
		--pe1-1 data/cleaned_data/SRR13745244_1.clean.fastq.gz \
		--pe1-2 data/cleaned_data/SRR13745244_2.clean.fastq.gz \
		--nanopore data/raw_data/SRR13745250_1.fastq.gz \
		-o analysis/assemblies/spades_hybrid \
		-t $(THREADS)

# Avaliação comparativa das montagens com QUAST

evaluate_quast: analysis/evaluation/quast/report.tsv

analysis/evaluation/quast/report.tsv: \
    analysis/assemblies/flye_assembly/assembly.fasta \
    analysis/assemblies/spades_illumina_only/scaffolds.fasta \
    analysis/assemblies/spades_hybrid/scaffolds.fasta \
    data/reference/GCA_018093205.1.fna
	mkdir -p analysis/evaluation
	quast.py \
	    -t $(THREADS) \
	    -r data/reference/GCA_018093205.1.fna \
	    --labels "Nanopore-only,Illumina-only,Hybrid" \
	    -o analysis/evaluation/quast \
	    analysis/assemblies/flye_assembly/assembly.fasta \
	    analysis/assemblies/spades_illumina_only/scaffolds.fasta \
	    analysis/assemblies/spades_hybrid/scaffolds.fasta


# Avaliação comparativa das montagens com BUSCO

BUSCO_LINEAGE = bacteria_odb10
BUSCO_DIR = analysis/evaluation/busco
BUSCO_DB = data/reference/busco_downloads

evaluate_busco: \
    $(BUSCO_DIR)/illumina_only/short_summary.specific.$(BUSCO_LINEAGE).illumina_only.txt \
    $(BUSCO_DIR)/nanopore_only/short_summary.specific.$(BUSCO_LINEAGE).nanopore_only.txt \
    $(BUSCO_DIR)/hybrid/short_summary.specific.$(BUSCO_LINEAGE).hybrid.txt \
    $(BUSCO_DIR)/reference/short_summary.specific.$(BUSCO_LINEAGE).reference.txt

# BUSCO - Illumina-only
$(BUSCO_DIR)/illumina_only/short_summary.specific.$(BUSCO_LINEAGE).illumina_only.txt: analysis/assemblies/spades_illumina_only/scaffolds.fasta
	mkdir -p $(BUSCO_DIR) $(BUSCO_DB)
	busco -i $< \
	    -o illumina_only \
	    -l $(BUSCO_LINEAGE) \
	    -m genome \
	    -c $(THREADS) \
	    --out_path $(BUSCO_DIR) \
	    --download_path $(BUSCO_DB) \
	    -f

# BUSCO - Nanopore-only
$(BUSCO_DIR)/nanopore_only/short_summary.specific.$(BUSCO_LINEAGE).nanopore_only.txt: analysis/assemblies/flye_assembly/assembly.fasta
	mkdir -p $(BUSCO_DIR) $(BUSCO_DB)
	busco -i $< \
	    -o nanopore_only \
	    -l $(BUSCO_LINEAGE) \
	    -m genome \
	    -c $(THREADS) \
	    --out_path $(BUSCO_DIR) \
	    --download_path $(BUSCO_DB) \
	    -f

# BUSCO - Hibrida
$(BUSCO_DIR)/hybrid/short_summary.specific.$(BUSCO_LINEAGE).hybrid.txt: analysis/assemblies/spades_hybrid/scaffolds.fasta
	mkdir -p $(BUSCO_DIR) $(BUSCO_DB)
	busco -i $< \
	    -o hybrid \
	    -l $(BUSCO_LINEAGE) \
	    -m genome \
	    -c $(THREADS) \
	    --out_path $(BUSCO_DIR) \
	    --download_path $(BUSCO_DB) \
	    -f

# BUSCO - Genoma de referencia
$(BUSCO_DIR)/reference/short_summary.specific.$(BUSCO_LINEAGE).reference.txt: data/reference/GCA_018093205.1.fna
	mkdir -p $(BUSCO_DIR) $(BUSCO_DB)
	busco -i $< \
	    -o reference \
	    -l $(BUSCO_LINEAGE) \
	    -m genome \
	    -c $(THREADS) \
	    --out_path $(BUSCO_DIR) \
	    --download_path $(BUSCO_DB) \
	    -f
