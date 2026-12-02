# Montagem e anotação do genoma de *Staphylococcus aureus*
Este trabalho compara quatro estratégias de montagem do mesmo isolado de *Staphylococcus aureus*. Usámos o SPAdes com reads curtos Illumina (`SRR13745244`), o Flye com reads longos Nanopore (`SRR13745250`), o SPAdes híbrido com ambas as tecnologias e o Flye seguido de polimento com Pilon usando os reads Illumina filtrados. O genoma publicado `GCA_018093205.1` serve de referência.

Selecionámos a montagem **Flye polida com Pilon** para entrega. O polimento preservou a montagem num único contig e a percentagem de marcadores BUSCO completos passou de 63,7% para 100,0%. No ficheiro `resultados.tsv`, a coluna `Hybrid` corresponde a esta quarta estratégia.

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
O primeiro comando cria o ficheiro `workflow.sif`, que reúne todas as ferramentas necessárias para a análise bioinformática e para a geração do relatório científico, sem necessidade de instalar essas ferramentas separadamente no computador.
O segundo comando executa automaticamente o script `./go.sh` dentro do container. Este script invoca `make all`, que gere todas as etapas do workflow: download dos dados, controlo de qualidade, filtragem, montagem, polimento, avaliação, anotação, geração da tabela comparativa e exportação do relatório científico para PDF.
No final da execução, são criados o ficheiro `resultados.tsv` na raiz do projeto e os quatro ficheiros de entrega no diretório `deliverables/`.

## Organização do projeto
| Caminho | Conteúdo |
|---|---|
| `workflow.def` | Instruções para criar o ficheiro `workflow.sif` com as ferramentas e versões usadas na análise. |
| `go.sh` | Script que inicia a análise através do comando `make all`. |
| `Makefile` | Regras que definem as etapas da análise e as dependências entre elas. |
| `scripts/resultados.py` | Script que recolhe as métricas e gera a tabela comparativa. |
| `relatorio.ipynb` | Jupyter Notebook com o código-fonte do relatório científico, incluindo a importação automática dos resultados, tabelas, figuras e discussão. |
| `relatorio.css` | Folha de estilos CSS que define as margens, a tipografia, a formatação das tabelas e o dimensionamento das figuras na exportação do relatório para PDF. |
| `data/raw_data/` | Reads originais de Illumina e Nanopore. |
| `data/cleaned_data/` | Reads Illumina após filtragem. |
| `data/reference/` | Genoma de referência e dados de referência do BUSCO. |
| `analysis/qc_reports/` | Relatórios de controlo de qualidade do FastQC, MultiQC e fastp. |
| `analysis/assemblies/` | Montagens Illumina, Nanopore e híbrida, bem como a versão polida da montagem Nanopore. |
| `analysis/evaluation/` | Resultados do QUAST e do BUSCO, incluindo a avaliação da montagem polida. |
| `analysis/annotation/` | Anotações das quatro montagens e do genoma de referência, obtidas com o Prokka. |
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
| Processamento de resultados | pandas 2.2.3 e Matplotlib 3.9.4 (`matplotlib-base`) |
| Execução do relatório | Jupyter nbconvert 7.16.6 e ipykernel 6.29.5 |
| Exportação e tratamento de figuras | WeasyPrint 65.1 e PyMuPDF 1.26.6 |

## Como ler os resultados
No ficheiro `resultados.tsv`, cada linha apresenta uma métrica. As colunas identificam a montagem ou o genoma a que essa métrica se refere.
| Coluna | Significado |
|---|---|
| `Illumina-only` | Montagem obtida com o SPAdes a partir dos reads Illumina. |
| `Nanopore-only` | Montagem original obtida com o Flye a partir dos reads Nanopore, antes do polimento. |
| `Hybrid` | Montagem Flye polida com Pilon usando os reads Illumina. Corresponde a Flye-polished no QUAST e a nanopore_polished no BUSCO e no Prokka. |
| `GCA_018093205.1` | Genoma de referência publicado. |

A comparação das quatro estratégias encontra-se em `analysis/evaluation/quast/report.tsv`. A montagem SPAdes híbrida aparece como `SPAdes-hybrid` nesse relatório e usa a pasta `hybrid/` nos resultados do BUSCO e do Prokka. A tabela de entrega mantém as quatro colunas indicadas acima.

Na execução final, a coluna `Hybrid` apresenta **2 719 053 bp, 1 contig, N50 de 2 719 053 bp, 32,88% de GC, 100,0% de BUSCO completos e 2 504 CDSs**. A contagem de CDSs pode ser consultada em `analysis/annotation/nanopore_polished/nanopore_polished.txt`.

Para as montagens obtidas com o SPAdes, as métricas de contiguidade referem-se aos ficheiros `scaffolds.fasta`. Na avaliação das quatro montagens, o QUAST considerou apenas sequências com pelo menos 500 pb, o limiar predefinido, para calcular o número de contigs, o tamanho total e o N50.
A comparação pelo QUAST entre a montagem Flye original e a polida encontra-se em `analysis/evaluation/quast_polishing/report.tsv`. O resumo do BUSCO para a montagem polida encontra-se em `analysis/evaluation/busco/nanopore_polished/`.

## Ficheiros de entrega
| Ficheiro | Conteúdo |
|---|---|
| `deliverables/resultados.tsv` | Cópia da tabela comparativa gerada na raiz do projeto. |
| `deliverables/genome.fasta.gz` | Sequência Flye polida com Pilon, extraída da secção FASTA do GFF do Prokka para preservar os identificadores dos contigs. |
| `deliverables/genome.gff.gz` | Anotação Prokka da mesma montagem polida, em formato GFF comprimido. |
| `deliverables/relatorio.pdf` | Relatório científico com os métodos, a comparação das montagens e a justificação da escolha final. |

## Criar o relatório científico

O código-fonte do relatório encontra-se no ficheiro `relatorio.ipynb`. O notebook importa automaticamente o ficheiro `resultados.tsv` e os relatórios produzidos pelo fastp, QUAST, BUSCO, Flye e Prokka, gerando as tabelas e figuras utilizadas na comparação das quatro estratégias de montagem.
A criação do relatório está integrada no Makefile e é executada automaticamente através do comando `apptainer run workflow.sif`.
O Jupyter nbconvert executa o notebook e converte-o para HTML, ocultando as células de código. Posteriormente, o WeasyPrint converte o HTML para PDF, utilizando a formatação definida no ficheiro `relatorio.css`.
Caso se pretenda atualizar apenas o relatório, depois de concluída a análise bioinformática, pode executar-se:
```bash
apptainer exec workflow.sif make deliverables/relatorio.pdf
```
O relatório final encontra-se em `deliverables/relatorio.pdf`. A sua criação não requer a instalação manual de bibliotecas Python no computador, uma vez que todas as dependências necessárias estão incluídas no container.
