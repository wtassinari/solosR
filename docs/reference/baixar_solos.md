# Baixa, padroniza e filtra as estatísticas municipais do MapBiomas

Baixa (se ainda não estiver no cache) as tabelas oficiais de
estatísticas do MapBiomas, converte de formato largo (uma coluna por
ano) para longo, padroniza o código do município (7 dígitos IBGE, com
checagem de UF), o ano e as classes, e aplica os filtros. Variáveis sem
tabela municipal (status `"raster_externo"` ou `"beta"`) não são
inventadas: o pacote informa a rota de acesso ou gera erro orientativo
(`nao_tabular = "erro"`).

## Usage

``` r
baixar_solos(
  variavel = NULL,
  tema = NULL,
  fonte = NULL,
  ano = NULL,
  periodo = NULL,
  uf = NULL,
  cod_municipio = NULL,
  municipio = NULL,
  formato = c("tibble", "sf", "arrow"),
  srid = 4674L,
  usar_cache = TRUE,
  sobrescrever = FALSE,
  arquivos = NULL,
  nao_tabular = c("aviso", "erro"),
  percentual = TRUE,
  verbose = TRUE,
  cache_dir = NULL
)
```

## Arguments

- variavel:

  Id ou alias da variável (ex.: `"cobertura_30m"`, `"desmatamento"`,
  `"queimada"`, `"agua"`). Aceita vetor.

- tema:

  Tema (ex.: `"cobertura_e_uso"`, `"fogo"`). Sem `variavel`, baixa todas
  as variáveis tabulares do tema.

- fonte:

  Alternativa a `variavel`: id ou alias da fonte. Útil para aliases que
  se confundem com nomes de argumento.

- ano:

  Ano(s) desejado(s) (ex.: `2020` ou `2015:2020`).

- periodo:

  Anos inicial e final: `c(inicio, fim)` ou `2015:2020` (usa o menor e o
  maior ano).

- uf:

  Sigla, nome ou código da UF (ex.: `"RJ"`, `"33"`).

- cod_municipio:

  Código(s) IBGE de 7 dígitos (um ou vários).

- municipio:

  Nome(s) do(s) município(s), um ou vários (ex.:
  `c("Paraty", "Angra dos Reis")`). Acentos, maiúsculas/minúsculas e o
  sufixo `" - UF"` são ignorados. Um nome parcial só é aceito se for
  inequívoco (ex.: `"Cachoeiras"` -\> Cachoeiras de Macacu); se for
  ambíguo, o pacote avisa e pede o nome completo ou o código. Nomes não
  encontrados geram um aviso (classe `"solosR_municipio_ausente"`). Pode
  ser combinado com `cod_municipio`: vale a união (todos os municípios
  pedidos). O recorte é aplicado depois da leitura da tabela.

- formato:

  `"tibble"` (padrão), `"sf"` (tibble com geometria do município,
  EPSG:4674) ou `"arrow"` (grava Parquet no cache e devolve o `tibble`
  com o atributo `"arquivo"`).

- srid:

  Sistema de referência da geometria quando `formato = "sf"`.

- usar_cache:

  Usa os arquivos já baixados.

- sobrescrever:

  Baixa de novo mesmo que exista no cache.

- arquivos:

  Arquivo(s) baixados manualmente (xlsx/xlsm/zip). Ordem igual à das
  fontes resolvidas; com uma única fonte, um caminho. Necessário quando
  o download automático está bloqueado.

- nao_tabular:

  `"aviso"` (padrão) informa e ignora variáveis sem tabela; `"erro"`
  interrompe.

- percentual:

  Se `TRUE` (padrão), a tabela volta com `area_ha` (área da classe no
  município), `area_total_ha` (área total do município, malha do
  IBGE/geobr em EPSG:5880) e `pct_area_municipio` (100 \* `area_ha` /
  `area_total_ha`). Assim, `baixar_solos(...)` já entrega a tabela
  pronta, sem precisar chamar
  [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md).
  Com `FALSE`, volta só `valor_ha`.

- verbose:

  Mostra o andamento por etapa (preparo, download/cache, leitura e
  padronização, filtro do recorte), com tamanho e tempo do download.
  `FALSE` silencia tudo.

- cache_dir:

  Diretório de cache.

## Value

`tibble` com `fonte_id`, `tema`, `variavel`, `colecao`, `cod_municipio`,
`municipio`, `uf`, `nome_uf`, `bioma`, `ano`, `valor_ha`, `area_ha`,
`classe_id`, `classe`, `classe_pt`, as colunas de classe e, com
`percentual = TRUE`, `area_total_ha` e `pct_area_municipio` no fim.

## See also

[`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md),
[`atualizar_base_solos()`](https://wtassinari.github.io/solosR/reference/atualizar_base_solos.md).

## Examples

``` r
# Dados reais do RJ (arquivo pequeno embutido, extraído da Coleção 11)
arq <- system.file("extdata", "rj_cobertura_30m_col11.xlsx", package = "solosR")
rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                   arquivos = arq, verbose = FALSE)
names(rj)
#>  [1] "fonte_id"           "tema"               "variavel"          
#>  [4] "colecao"            "cod_municipio"      "municipio"         
#>  [7] "uf"                 "nome_uf"            "bioma"             
#> [10] "ano"                "valor_ha"           "area_ha"           
#> [13] "classe_id"          "classe"             "classe_pt"         
#> [16] "id"                 "country"            "regiao"            
#> [19] "municipality_state" "class_level_0"      "class_level_1"     
#> [22] "class_level_2"      "class_level_3"      "class_level_4"     
#> [25] "cod_class_level_0"  "cod_class_level_1"  "cod_class_level_2" 
#> [28] "cod_class_level_3"  "cod_class_level_4"  "area_total_ha"     
#> [31] "pct_area_municipio"
# \donttest{
# Download oficial (78 MB, cacheado), com verbose por etapa
rj2020 <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020)
#> ℹ Etapa 1/5: preparando o pedido: variável(is), anos, UF e municípios
#> ℹ Ano(s): 2020-2020
#> ℹ UF: RJ
#> ℹ Fonte(s) a processar: cobertura_30m
#> ℹ Cache: /home/ubuntu/.cache/R/solosR (usar_cache = TRUE)
#> ℹ Etapa 2/5 [cobertura_30m]: obtendo o arquivo oficial do MapBiomas (download
#>   ou cache)
#> ℹ Arquivo no cache: cobertura_30m_drive.bin (74.7 MB)
#> ℹ Etapa 3/5 [cobertura_30m]: lendo a aba “COVERAGE_11” e padronizando código,
#>   ano e classes
#> ℹ Etapa 3/5 [cobertura_30m]: padronizado em 13,6 s: 44.813 linhas, 92
#>   município(s), anos 1985-2025
#> ℹ Etapa 4/5 [cobertura_30m]: aplicando o recorte: 44.813 -> 1.093 linhas, 92
#>   município(s), ano(s) 2020-2020
#> ℹ Etapa 5/5: somando a área total do município (IBGE/geobr, EPSG:5880) para
#>   calcular pct_area_municipio
#> ℹ Pronto: 1.093 linhas, 92 município(s).
# Um ou vários municípios, por nome e/ou código
litoral <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                        municipio = c("Paraty", "ANGRA DOS REIS", "3303302"))
#> ℹ Etapa 1/5: preparando o pedido: variável(is), anos, UF e municípios
#> ℹ Ano(s): 2020-2020
#> ℹ UF: RJ
#> ℹ Municípios pedidos: 3 (Paraty, ANGRA DOS REIS)
#> ℹ Fonte(s) a processar: cobertura_30m
#> ℹ Cache: /home/ubuntu/.cache/R/solosR (usar_cache = TRUE)
#> ℹ Etapa 2/5 [cobertura_30m]: obtendo o arquivo oficial do MapBiomas (download
#>   ou cache)
#> ℹ Arquivo no cache: cobertura_30m_drive.bin (74.7 MB)
#> ℹ Etapa 3/5 [cobertura_30m]: lendo a aba “COVERAGE_11” e padronizando código,
#>   ano e classes
#> ℹ Etapa 3/5 [cobertura_30m]: padronizado em 10,3 s: 44.813 linhas, 92
#>   município(s), anos 1985-2025
#> ℹ Etapa 4/5 [cobertura_30m]: aplicando o recorte: 44.813 -> 43 linhas, 3
#>   município(s), ano(s) 2020-2020
#> ℹ Etapa 5/5: somando a área total do município (IBGE/geobr, EPSG:5880) para
#>   calcular pct_area_municipio
#> ℹ Pronto: 43 linhas, 3 município(s).
# }
```
