#!/usr/bin/env python3
"""Cria resultados.tsv a partir dos resultados QUAST, BUSCO e Prokka."""
import csv
import re
from itertools import accumulate
from pathlib import Path


raiz = Path(__file__).resolve().parent.parent
# A coluna Hybrid corresponde à montagem Flye polida com Pilon.
# A montagem híbrida SPAdes é analisada separadamente no relatório.
montagens = [("Illumina-only", "illumina_only"), ("Nanopore-only", "nanopore_only"), ("Hybrid", "nanopore_polished")]
colunas = montagens + [("GCA_018093205.1", "reference")]
metricas = ["Tamanho_Genoma_bp", "Num_Contigs", "N50_bp", "GC_percent", "BUSCO_Complete_percent", "Num_CDSs"]

# QUAST: relatório das quatro montagens; selecionar as três do TSV.
with (raiz / "analysis/evaluation/quast/report.tsv").open() as f:
    leitor = csv.reader(f, delimiter="\t")
    etiquetas = next(leitor)[1:]
    quast = {linha[0]: dict(zip(etiquetas, linha[1:])) for linha in leitor if linha}

dados = {}
for nome_tabela, _ in montagens:
    etiqueta = "Flye-polished" if nome_tabela == "Hybrid" else nome_tabela
    dados[nome_tabela] = [quast[campo][etiqueta] for campo in ("Total length", "# contigs", "N50", "GC (%)")]

# FASTA: dados da referência (incluindo N50, mesmo com vários contigs)
fasta = (raiz / "data/reference/GCA_018093205.1.fna").read_text()
seqs = ["".join(registo.splitlines()[1:]).upper() for registo in fasta.split(">")[1:]]
tamanhos = sorted((len(s) for s in seqs), reverse=True)
total = sum(tamanhos)
if total == 0:
    raise ValueError("Referencia FASTA vazia")
n50 = next(t for t, soma in zip(tamanhos, accumulate(tamanhos)) if soma * 2 >= total)
gc = sum(s.count("G") + s.count("C") for s in seqs)
dados["GCA_018093205.1"] = [total, len(tamanhos), n50, f"{100 * gc / total:.2f}"]

# BUSCO e Prokka: acrescentar as duas últimas metricas
for nome_tabela, nome_pasta in colunas:
    busco = (raiz / f"analysis/evaluation/busco/{nome_pasta}/short_summary.specific.bacteria_odb10.{nome_pasta}.txt").read_text()
    completo = re.search(r"C:\s*([\d.]+)%", busco)
    if not completo:
        raise ValueError(f"BUSCO incompleto: {nome_pasta}")
    prokka = (raiz / f"analysis/annotation/{nome_pasta}/{nome_pasta}.txt").read_text()
    cds = next(
        linha.split(":", 1)[1].strip()
        for linha in prokka.splitlines()
        if linha.startswith("CDS:")
    )
    dados[nome_tabela] += [completo.group(1), cds]

# Tabela
with (raiz / "resultados.tsv").open("w", newline="", encoding="utf-8") as f:
    tabela = csv.writer(f, delimiter="\t", lineterminator="\n")
    tabela.writerow(["Parâmetro"] + [nome_tabela for nome_tabela, _ in colunas])
    for i, metrica in enumerate(metricas):
        tabela.writerow([metrica] + [dados[nome_tabela][i] for nome_tabela, _ in colunas])
