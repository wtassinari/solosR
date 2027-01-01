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
  nivel = NULL,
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

- nivel:

  Agrega as classes da hierarquia do MapBiomas em um nível (`0` a `4`,
  colunas `class_level_0`..`class_level_4`) ou `"total"`:

  - `NULL` (padrão): tabela original, uma linha por classe mais fina;

  - `0` a `4`: uma linha por município, ano e classe do nível, com
    `valor_ha` somando todas as classes mais finas daquele grupo (ex.:
    `nivel = 1` devolve Forest, Farming, Water... com o total de cada
    um) e `n_classes` (quantas classes finas foram somadas);

  - `"total"`: uma linha por município e ano, com todas as classes
    somadas (`classe = "Total"`). Para o RJ, 92 linhas.

  Variáveis sem hierarquia (ex.: fogo por classe) devolvem um aviso e a
  tabela sem agregar. Funciona junto com `percentual = TRUE`.

- verbose:

  Mostra o andamento por etapa (preparo, download/cache, leitura e
  padronização, filtro do recorte), com tamanho e tempo do download.
  `FALSE` silencia tudo.

- cache_dir:

  Diretório de cache.

## Value

`tibble` com `fonte_id`, `tema`, `variavel`, `colecao`, `cod_municipio`,
`municipio`, `uf`, `nome_uf`, `bioma`, `ano`, `valor_ha`, `area_ha`,
`classe_id`, `classe`, `classe_pt`, `n_classes` (só com `nivel`), as
colunas de classe e, com `percentual = TRUE`, `area_total_ha` e
`pct_area_municipio` no fim.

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

# Uma linha por município (92 no RJ), com todas as classes somadas
rj_total <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                         arquivos = arq, nivel = "total", verbose = FALSE)
#> Warning: ! Há linhas com pct_area_municipio > 100% (9). Isso pode indicar uma tabela que
#>   não soma categorias exclusivas (ex.: classes em níveis diferentes), ou ser só
#>   diferença entre a malha do geobr e a área considerada pelo MapBiomas (comum
#>   em municípios litorâneos, poucos % a mais). Veja `classe` e a auditoria de
#>   calcular_percentual_municipal().
nrow(rj_total)
#> [1] 92
rj_total[, c("municipio", "n_classes", "valor_ha", "area_total_ha",
             "pct_area_municipio")]
#> # A tibble: 92 × 5
#>    municipio          n_classes valor_ha area_total_ha pct_area_municipio
#>    <chr>                  <int>    <dbl>         <dbl>              <dbl>
#>  1 Angra dos Reis            15   80867.        83383.               97.0
#>  2 Aperibé                    9    9454.         9638.               98.1
#>  3 Araruama                  13   63827.        64967.               98.2
#>  4 Areal                      9   11073.        11239.               98.5
#>  5 Armação dos Búzios        10    6963.         7219.               96.5
#>  6 Arraial do Cabo           10   15105.        16379.               92.2
#>  7 Barra Mansa               12   54714.        55370.               98.8
#>  8 Barra do Piraí            12   58460.        58705.               99.6
#>  9 Belford Roxo               7    7898.         7904.               99.9
#> 10 Bom Jardim                10   38243.        39168.               97.6
#> # ℹ 82 more rows

# Por grupo (Forest, Farming, Water...), uma linha por município e grupo
rj_grupo <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                         arquivos = arq, nivel = 1, verbose = FALSE)
head(rj_grupo[, c("municipio", "class_level_1", "valor_ha",
                  "pct_area_municipio")], 10)
#> # A tibble: 10 × 4
#>    municipio      class_level_1                     valor_ha pct_area_municipio
#>    <chr>          <chr>                                <dbl>              <dbl>
#>  1 Angra dos Reis Farming                              6208.              7.44 
#>  2 Angra dos Reis Forest                              71066.             85.2  
#>  3 Angra dos Reis Herbaceous and Shrubby Vegetation     594.              0.713
#>  4 Angra dos Reis Non vegetated area                   2528.              3.03 
#>  5 Angra dos Reis Water                                 472.              0.567
#>  6 Aperibé        Farming                              8135.             84.4  
#>  7 Aperibé        Forest                                504.              5.22 
#>  8 Aperibé        Herbaceous and Shrubby Vegetation     279.              2.89 
#>  9 Aperibé        Non vegetated area                    214.              2.22 
#> 10 Aperibé        Water                                 323.              3.35 

# Um município, todos os grupos (Paraty, 2020)
paraty <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                       municipio = "Paraty", arquivos = arq, nivel = 1,
                       verbose = FALSE)
paraty[, c("classe", "valor_ha", "pct_area_municipio")]
#> # A tibble: 5 × 3
#>   classe                            valor_ha pct_area_municipio
#>   <chr>                                <dbl>              <dbl>
#> 1 Farming                              6323.              6.76 
#> 2 Forest                              83905.             89.7  
#> 3 Herbaceous and Shrubby Vegetation     922.              0.986
#> 4 Non vegetated area                    689.              0.737
#> 5 Water                                 426.              0.456

# Níveis 0 (Natural/Antropic) e 2 (Formação Florestal, Pastagem...)
resumir_nivel <- function(n) nrow(baixar_solos(variavel = "cobertura_30m",
                             uf = "RJ", ano = 2020, arquivos = arq,
                             nivel = n, verbose = FALSE))
vapply(c(0, 1, 2, 3, 4), resumir_nivel, integer(1))
#> [1]  275  459 1051 1056 1093

# \donttest{
# Multi-ano: área de floresta por município, 2015 a 2020
floresta <- baixar_solos(variavel = "cobertura_30m", uf = "RJ",
                         periodo = 2015:2020, nivel = 1, verbose = FALSE)
floresta <- subset(floresta, classe == "Forest")
aggregate(pct_area_municipio ~ ano, floresta, mean)
#>    ano pct_area_municipio
#> 1 2015           28.92543
#> 2 2016           29.05922
#> 3 2017           29.11689
#> 4 2018           29.17447
#> 5 2019           29.27996
#> 6 2020           29.32060
# Download oficial (78 MB, cacheado), com verbose por etapa
rj2020 <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020)
#> ℹ Etapa 1/5: preparando o pedido: variável(is), anos, UF e municípios
#> ℹ Ano(s): 2020-2020
#> ℹ UF: RJ
#> ℹ Fonte(s) a processar: cobertura_30m
#> ℹ Cache: /home/ubuntu/.cache/R/solosR (usar_cache = TRUE)
#> ℹ Etapa 2/5 [cobertura_30m]: tabela padronizada já está no cache
#>   (recorte_1e9cbfbd9626.rds; use sobrescrever = TRUE para baixar de novo)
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
#> ℹ Etapa 2/5 [cobertura_30m]: tabela padronizada já está no cache
#>   (recorte_cdf2cf6d365c.rds; use sobrescrever = TRUE para baixar de novo)
#> ℹ Etapa 4/5 [cobertura_30m]: aplicando o recorte: 44.813 -> 43 linhas, 3
#>   município(s), ano(s) 2020-2020
#> ℹ Etapa 5/5: somando a área total do município (IBGE/geobr, EPSG:5880) para
#>   calcular pct_area_municipio
#> ℹ Pronto: 43 linhas, 3 município(s).
# }
```
