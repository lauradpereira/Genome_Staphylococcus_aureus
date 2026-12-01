SHELL := /bin/bash
.SHELLFLAGS := -e -o pipefail -c
.DELETE_ON_ERROR:

THREADS = 2
MIN_QUAL = 20
MIN_LENGTH = 100
GENOME_SIZE = 2.7m

# Ferramentas de polimento
POLISH_BIN = /opt/polishenv/bin

# Criar o PDF a partir do notebook e dos resultados do workflow
deliverables/relatorio.pdf: relatorio.ipynb resultados.tsv \
    analysis/qc_reports/qc.html \
    analysis/evaluation/quast_polishing/report.tsv Makefile
	mkdir -p deliverables
	/opt/bioenv/bin/jupyter nbconvert --to html --template basic \
	    --execute --ExecutePreprocessor.kernel_name=python3 \
	    --ExecutePreprocessor.timeout=300 --no-input --stdout \
	    relatorio.ipynb > "$@.html.tmp"
	/opt/bioenv/bin/weasyprint --encoding utf-8 "$@.html.tmp" "$@.tmp"
	test -s "$@.tmp"
	mv "$@.tmp" "$@"
	rm -f "$@.html.tmp"# Montagem Flye original
FLYE_FASTA = analysis/assemblies/flye_assembly/assembly.fasta

# Reads Illumina limpos
ILLUMINA_R1 = data/cleaned_data/SRR13745244_1.clean.fastq.gz
ILLUMINA_R2 = data/cleaned_data/SRR13745244_2.clean.fastq.gz

# Alinhamento Illumina
FLYE_BAM = analysis/assemblies/flye_assembly/illumina_alignment.sorted.bam

# Montagem polida
POLISHED_FASTA = analysis/assemblies/flye_polished/flye_polished.fasta


.PHONY: all bootstrap download_data download_reference qc clean_illumina assemble_nanopore assemble_illumina assemble_hybrid evaluate_quast evaluate_busco polish_nanopore evaluate_polishing evaluate_busco_polished prokka_illumina prokka_nanopore prokka_hybrid prokka_reference annotate gerar_resultados entregar_genoma prokka_polished

all: bootstrap download_data download_reference qc clean_illumina assemble_nanopore assemble_illumina assemble_hybrid evaluate_quast evaluate_busco polish_nanopore evaluate_polishing evaluate_busco_polished annotate gerar_resultados entregar_genoma deliverables/relatorio.pdf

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
    $(POLISHED_FASTA) data/reference/GCA_018093205.1.fna Makefile
	mkdir -p analysis/evaluation
	quast.py \
	    -t $(THREADS) \
	    -r data/reference/GCA_018093205.1.fna \
	    --labels "Nanopore-only,Illumina-only,SPAdes-hybrid,Flye-polished" \
	    -o analysis/evaluation/quast \
	    analysis/assemblies/flye_assembly/assembly.fasta \
	    analysis/assemblies/spades_illumina_only/scaffolds.fasta \
	    analysis/assemblies/spades_hybrid/scaffolds.fasta \
	    $(POLISHED_FASTA)
	test -s $@


# Avaliação comparativa das montagens com BUSCO

BUSCO_LINEAGE = bacteria_odb10
BUSCO_DIR = analysis/evaluation/busco
BUSCO_DB = data/reference/busco_downloads

BUSCO_REPORTS = \
    $(BUSCO_DIR)/illumina_only/short_summary.specific.$(BUSCO_LINEAGE).illumina_only.txt \
    $(BUSCO_DIR)/nanopore_only/short_summary.specific.$(BUSCO_LINEAGE).nanopore_only.txt \
    $(BUSCO_DIR)/hybrid/short_summary.specific.$(BUSCO_LINEAGE).hybrid.txt \
    $(BUSCO_DIR)/reference/short_summary.specific.$(BUSCO_LINEAGE).reference.txt

BUSCO_REPORTS += $(BUSCO_DIR)/nanopore_polished/short_summary.specific.$(BUSCO_LINEAGE).nanopore_polished.txt

evaluate_busco: $(BUSCO_REPORTS)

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


# Polimento da montagem Flye com Pilon

polish_nanopore: $(POLISHED_FASTA)

# 1. Indexar a montagem Flye com BWA-MEM2
$(FLYE_FASTA).bwt.2bit.64: $(FLYE_FASTA)
	$(POLISH_BIN)/bwa-mem2 index $<

# 2. Alinhar Illumina e criar BAM ordenado
$(FLYE_BAM): $(FLYE_FASTA).bwt.2bit.64 $(ILLUMINA_R1) $(ILLUMINA_R2)
	mkdir -p $(dir $@)
	$(POLISH_BIN)/bwa-mem2 mem \
	    -t $(THREADS) \
	    $(FLYE_FASTA) \
	    $(ILLUMINA_R1) \
	    $(ILLUMINA_R2) | \
	    $(POLISH_BIN)/samtools sort \
	    -@ $(THREADS) -o $@.tmp -
	$(POLISH_BIN)/samtools quickcheck $@.tmp
	mv $@.tmp $@

# 3. Indexar o BAM
$(FLYE_BAM).bai: $(FLYE_BAM)
	$(POLISH_BIN)/samtools index $<

# 4. Executar Pilon
$(POLISHED_FASTA): $(FLYE_FASTA) $(FLYE_BAM).bai
	mkdir -p $(dir $@)
	PATH="$(POLISH_BIN):$$PATH" $(POLISH_BIN)/pilon \
	    --genome $(FLYE_FASTA) \
	    --frags $(FLYE_BAM) \
	    --output flye_polished \
	    --outdir analysis/assemblies/flye_polished \
	    --threads $(THREADS)
	test -s $@

# Comparacao Flye original vs polido

evaluate_polishing: analysis/evaluation/quast_polishing/report.tsv

analysis/evaluation/quast_polishing/report.tsv: \
    $(FLYE_FASTA) $(POLISHED_FASTA) data/reference/GCA_018093205.1.fna
	quast.py \
	    -t $(THREADS) \
	    -r data/reference/GCA_018093205.1.fna \
	    --labels "Flye-original,Flye-polido" \
	    -o analysis/evaluation/quast_polishing \
	    $(FLYE_FASTA) \
	    $(POLISHED_FASTA)
	test -s $@


# Avaliacao BUSCO da montagem Nanopore polida

evaluate_busco_polished: \
    $(BUSCO_DIR)/nanopore_polished/short_summary.specific.$(BUSCO_LINEAGE).nanopore_polished.txt

$(BUSCO_DIR)/nanopore_polished/short_summary.specific.$(BUSCO_LINEAGE).nanopore_polished.txt: $(POLISHED_FASTA)
	mkdir -p $(BUSCO_DIR) $(BUSCO_DB)
	busco -i $< \
	    -o nanopore_polished \
	    -l $(BUSCO_LINEAGE) \
	    -m genome \
	    -c $(THREADS) \
	    --out_path $(BUSCO_DIR) \
	    --download_path $(BUSCO_DB) -f
	test -s $@

# Anotação genómica com Prokka
# A pasta hybrid mantém os resultados SPAdes anteriores. No TSV, Hybrid = nanopore_polished.
ANNOTATION_DIR = analysis/annotation
RUNS = illumina_only nanopore_only hybrid nanopore_polished reference
annotation = $(ANNOTATION_DIR)/$(1)/$(1)
PROKKA_SUMMARIES = $(foreach run,$(RUNS),$(call annotation,$(run)).txt)
POLISHED_GFF = $(call annotation,nanopore_polished).gff

# O Prokka gera o .gff e o .txt na mesma execução.
# O resultados.py precisa do .txt para ler o número de CDSs.
define annotate_run
$(call annotation,$(1)).gff $(call annotation,$(1)).txt &: $(2)
	mkdir -p $(ANNOTATION_DIR)
	prokka --force --outdir $(ANNOTATION_DIR)/$(1) --prefix $(1) --kingdom Bacteria --genus Staphylococcus --species aureus --cpus $(THREADS) $(3) $$<
	test -s $(call annotation,$(1)).gff
	test -s $(call annotation,$(1)).txt
endef

$(eval $(call annotate_run,illumina_only,analysis/assemblies/spades_illumina_only/scaffolds.fasta))
$(eval $(call annotate_run,nanopore_only,$(FLYE_FASTA)))
$(eval $(call annotate_run,hybrid,analysis/assemblies/spades_hybrid/scaffolds.fasta))
$(eval $(call annotate_run,nanopore_polished,$(POLISHED_FASTA),--mincontiglen 1))
$(eval $(call annotate_run,reference,data/reference/GCA_018093205.1.fna))

prokka_illumina: $(call annotation,illumina_only).gff $(call annotation,illumina_only).txt
prokka_nanopore: $(call annotation,nanopore_only).gff $(call annotation,nanopore_only).txt
prokka_hybrid: $(call annotation,hybrid).gff $(call annotation,hybrid).txt
prokka_reference: $(call annotation,reference).gff $(call annotation,reference).txt

prokka_polished: $(POLISHED_GFF) $(call annotation,nanopore_polished).txt

annotate: prokka_illumina prokka_nanopore prokka_hybrid prokka_polished prokka_reference

# Gerar os ficheiros finais da montagem selecionada
entregar_genoma: deliverables/genome.fasta.gz deliverables/genome.gff.gz

deliverables/genome.fasta.gz: $(POLISHED_GFF)
	mkdir -p $(dir $@)
	awk '/^##FASTA$$/ { fasta=1; next } fasta { print; if (/^>/) headers++ } END { if (!headers) exit 1 }' "$<" | gzip -nc > "$@.tmp"
	gzip -t "$@.tmp"
	mv "$@.tmp" "$@"

deliverables/genome.gff.gz: $(POLISHED_GFF)
	mkdir -p $(dir $@)
	gzip -nc "$<" > "$@.tmp"
	gzip -t "$@.tmp"
	mv "$@.tmp" "$@"

gerar_resultados: deliverables/resultados.tsv

resultados.tsv: scripts/resultados.py analysis/evaluation/quast/report.tsv $(BUSCO_REPORTS) $(PROKKA_SUMMARIES) Makefile
	python3 scripts/resultados.py
	test -s $@

deliverables/resultados.tsv: resultados.tsv
	mkdir -p $(dir $@)
	cp $< $@.tmp
	mv $@.tmp $@

# Criar o PDF a partir do notebook e dos resultados do workflow
deliverables/relatorio.pdf: relatorio.ipynb resultados.tsv analysis/qc_reports/qc.html analysis/evaluation/quast_polishing/report.tsv relatorio.css Makefile
	mkdir -p deliverables
	/opt/bioenv/bin/jupyter nbconvert --to html --template basic \
	    --execute --ExecutePreprocessor.kernel_name=python3 \
	    --ExecutePreprocessor.timeout=300 --no-input --stdout \
	    relatorio.ipynb > "$@.html.tmp"
	/opt/bioenv/bin/weasyprint --encoding utf-8 \
	    --stylesheet relatorio.css "$@.html.tmp" "$@.tmp"
	test -s "$@.tmp"
	mv "$@.tmp" "$@"
	rm -f "$@.html.tmp"
