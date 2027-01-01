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
  formato = c("tibble", "sf", "arrow"),
  srid = 4674L,
  usar_cache = TRUE,
  sobrescrever = FALSE,
  arquivos = NULL,
  nao_tabular = c("aviso", "erro"),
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

  Código(s) IBGE de 7 dígitos.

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

- verbose:

  Mostra mensagens.

- cache_dir:

  Diretório de cache.

## Value

`tibble` com `fonte_id`, `tema`, `variavel`, `colecao`, `cod_municipio`,
`municipio`, `uf`, `nome_uf`, `bioma`, `ano`, `valor_ha`, `classe_id`,
`classe`, `classe_pt` e as colunas de classe.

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
#> [10] "ano"                "valor_ha"           "classe_id"         
#> [13] "classe"             "classe_pt"          "id"                
#> [16] "country"            "regiao"             "municipality_state"
#> [19] "class_level_0"      "class_level_1"      "class_level_2"     
#> [22] "class_level_3"      "class_level_4"      "cod_class_level_0" 
#> [25] "cod_class_level_1"  "cod_class_level_2"  "cod_class_level_3" 
#> [28] "cod_class_level_4" 
# \donttest{
# Download oficial (78 MB, cacheado)
rj2020 <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020)
#> ℹ Usando tabela padronizada em cache: cobertura_30m
# }
```
