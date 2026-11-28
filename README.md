# Montagem e anotação do genoma de *Staphylococcus aureus*
Este trabalho compara três estratégias de montagem do mesmo isolado de *Staphylococcus aureus*. A primeira usa reads curtos Illumina (`SRR13745244`), a segunda usa reads longos Nanopore (`SRR13745250`) e a terceira combina as duas tecnologias. O genoma publicado `GCA_018093205.1` serve de referência. Uma análise adicional avalia o efeito do polimento da montagem Nanopore com reads Illumina.

## Autoras
| Nome completo | Email institucional |
|---|---|
| Inês de Oliveira Aires Januário | up202407221@up.pt |
| Laura Duarte Pereira | up202405640@up.pt |

## Como reproduzir a análise
Para executar a análise, é necessário um computador Linux com Git, Apptainer e acesso à Internet. Depois de clonar o repositório, abrir um terminal na pasta principal do projeto e executar os dois comandos por esta ordem.
```bash
apptainer build workflow.sif workflow.def
apptainer run workflow.sif
```
O primeiro comando cria o ficheiro `workflow.sif`, que reúne as ferramentas necessárias para a análise e permite usá-las sem ter de instalar cada uma separadamente no computador. O segundo comando usa esse ficheiro para executar o script `./go.sh`. O script chama `make all`, que coordena as etapas desde a obtenção dos dados até à criação da tabela comparativa.
Para repetir a análise com o ficheiro `workflow.sif` já criado, basta executar `apptainer run workflow.sif` na pasta principal do projeto.

## Organização do projeto
| Caminho | Conteúdo |
|---|---|
| `workflow.def` | Instruções para criar o ficheiro `workflow.sif` com as ferramentas e versões usadas na análise. |
| `go.sh` | Script que inicia a análise através do comando `make all`. |
| `Makefile` | Regras que definem as etapas da análise e as dependências entre elas. |
| `scripts/resultados.py` | Script que recolhe as métricas e gera a tabela comparativa. |
| `data/raw_data/` | Reads originais de Illumina e Nanopore. |
| `data/cleaned_data/` | Reads Illumina após filtragem. |
| `data/reference/` | Genoma de referência e dados de referência do BUSCO. |
| `analysis/qc_reports/` | Relatórios de controlo de qualidade do FastQC, MultiQC e fastp. |
| `analysis/assemblies/` | Montagens Illumina, Nanopore e híbrida, bem como a versão polida da montagem Nanopore. |
| `analysis/evaluation/` | Resultados do QUAST e do BUSCO, incluindo a avaliação da montagem polida. |
| `analysis/annotation/` | Anotações das três montagens principais e do genoma de referência, obtidas com o Prokka. |
| `resultados.tsv` | Tabela comparativa gerada na raiz do projeto. |
| `deliverables/` | Diretório dos ficheiros de entrega descritos abaixo. |

## Ferramentas e versões
As versões indicadas são as especificadas no ficheiro `workflow.def`.
| Etapa | Software |
|---|---|
| Ambiente de execução | Ubuntu 24.04, Micromamba 2.9.0 (distribuição `2.9.0-0`) e Python 3.11 no ambiente principal |
| Controlo de qualidade | FastQC 0.13.0, MultiQC 1.35 e fastp 1.4.0 |
| Montagem | SPAdes 3.15.5 (pacote `3.15.5+dfsg-7`) e Flye 2.9.6 |
| Alinhamento e polimento | BWA-MEM2 2.3, SAMtools 1.22.1 e Pilon 1.24 |
| Avaliação | QUAST 5.3.0 e BUSCO 6.1.0 com o conjunto de marcadores `bacteria_odb10` |
| Anotação | Prokka 1.14.6 (pacote `1.14.6+dfsg-6`) e Barrnap 0.9 (pacote `0.9+dfsg-4`) |

## Como ler os resultados
No ficheiro `resultados.tsv`, cada linha apresenta uma métrica. As colunas identificam a montagem ou o genoma a que essa métrica se refere.
| Coluna | Significado |
|---|---|
| `Illumina-only` | Montagem obtida com o SPAdes a partir dos reads Illumina. |
| `Nanopore-only` | Montagem original obtida com o Flye a partir dos reads Nanopore, antes do polimento. |
| `Hybrid` | Montagem obtida com o SPAdes a partir dos reads Illumina e Nanopore. |
| `GCA_018093205.1` | Genoma de referência publicado. |

Para as montagens obtidas com o SPAdes, as métricas de contiguidade referem-se aos ficheiros `scaffolds.fasta`.
A comparação pelo QUAST entre a montagem Flye original e a polida encontra-se em `analysis/evaluation/quast_polishing/report.tsv`. O resumo do BUSCO para a montagem polida encontra-se em `analysis/evaluation/busco/nanopore_polished/`.

## Ficheiros de entrega
| Ficheiro | Conteúdo |
|---|---|
| `deliverables/resultados.tsv` | Cópia da tabela comparativa gerada na raiz do projeto. |
| `deliverables/genome.fasta.gz` | Sequência da montagem selecionada, em formato FASTA comprimido. |
| `deliverables/genome.gff.gz` | Anotação da mesma montagem, em formato GFF comprimido. |
| `deliverables/relatorio.pdf` | Relatório científico com os métodos, a comparação das montagens e a justificação da escolha final. |

