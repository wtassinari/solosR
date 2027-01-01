# Resumo municipal em uma linha (área mapeada, área total e percentual)

A tabela de
[`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md)
tem **uma linha por município e por classe**: a cobertura 30 m do
MapBiomas segue a árvore de classificação em até quatro níveis (ex.:
Farming \> Agriculture \> Temporary Crop \> Soja), e cada classe ganha a
sua linha. No Rio de Janeiro em 2020 isso dá 1.093 linhas para 92
municípios (de 6 a 18 classes por município, porque nem toda classe
existe em todo município).

## Usage

``` r
resumir_solos(
  dados,
  ano = NULL,
  periodo = NULL,
  uf = NULL,
  cod_municipio = NULL,
  municipio = NULL,
  ano_malha = NULL,
  tolerancia = 2,
  cache_dir = NULL,
  usar_cache = TRUE,
  verbose = TRUE
)
```

## Arguments

- dados:

  Saída de
  [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md)
  (ou de
  [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md)).

- ano:

  Ano(s) desejado(s). `NULL` = todos.

- periodo:

  Recorte temporal (alias de `ano`): `2020`, `2015:2020` ou
  `c(2015, 2020)`.

- uf, cod_municipio, municipio:

  Recorte, como em
  [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md).
  Nomes com ou sem acento; aceita códigos IBGE.

- ano_malha:

  Ano da malha do IBGE (opcional; `NULL` = mais recente disponível no
  geobr).

- tolerancia:

  Tolerância (em %) para `auditoria = "ok"`.

- cache_dir, usar_cache, verbose:

  Como em
  [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md).
  `verbose = FALSE` silencia tudo.

## Value

`tibble` com `tema`, `variavel`, `cod_municipio`, `municipio`, `uf`,
`ano`, `area_total_ha`, `area_classes_ha`, `pct_area_classes`,
`area_restante_ha`, `pct_area_restante`, `n_classes`, `n_classes_total`,
`auditoria` e `situacao`.

## Details

`resumir_solos()` soma todas as classes e devolve **uma linha por
município (e ano)**, com:

- `area_total_ha`: área total do município (IBGE/geobr, EPSG:5880);

- `area_classes_ha`: soma de todas as classes da tabela. Para a
  cobertura 30 m, é a **área que o MapBiomas mapeou** no município (a
  máscara do MapBiomas deixa de fora oceanos e algumas áreas fora do
  território considerado);

- `pct_area_classes`: percentual da área do município que a tabela cobre
  (100 \* `area_classes_ha` / `area_total_ha`);

- `area_restante_ha` e `pct_area_restante`: o que não entra na tabela
  (`area_total_ha - area_classes_ha`; `NA` se a soma passar da área do
  município);

- `n_classes` (classes com área maior que zero) e `n_classes_total`;

- `auditoria` (`"ok"` se a soma fica a até `tolerancia`% da área do
  município).

A soma das classes é feita no nível mais detalhado disponível. Não some
a tabela de
[`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md)
na mão sem cuidado: se você filtrar por `class_level_1` e depois somar,
a conta continua certa; o erro clássico é somar linhas de níveis
diferentes duas vezes, o que não acontece aqui.

## See also

[`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md),
[`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md),
[`calcular_percentual_grupo()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_grupo.md).

## Examples

``` r
# \donttest{
rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                   verbose = FALSE)
nrow(rj)                       # 1.093 linhas (92 municípios x classes)
#> [1] 1093
r <- resumir_solos(rj)         # 92 linhas: 1 por município
#> ℹ Etapa 1/3: somando as classes por município (1.093 linhas)
#> ℹ Etapa 2/3: área total do município (IBGE/geobr, EPSG:5880)
#> ℹ Etapa 3/3: percentual mapeado e auditoria
#> ℹ Resumo: 92 município(s) a partir de 1.093 linhas.
nrow(r)
#> [1] 92
subset(r, pct_area_classes < 98)   # municípios com áreas fora da máscara
#> # A tibble: 12 × 15
#>    tema            variavel    cod_municipio municipio uf      ano area_total_ha
#>    <chr>           <chr>       <chr>         <chr>     <chr> <int>         <dbl>
#>  1 cobertura_e_uso cobertura_… 3300233       Armação … RJ     2020         7269.
#>  2 cobertura_e_uso cobertura_… 3300258       Arraial … RJ     2020        15555.
#>  3 cobertura_e_uso cobertura_… 3300704       Cabo Frio RJ     2020        42134.
#>  4 cobertura_e_uso cobertura_… 3300936       Carapebus RJ     2020        31160.
#>  5 cobertura_e_uso cobertura_… 3301009       Campos d… RJ     2020       411639.
#>  6 cobertura_e_uso cobertura_… 3301157       Cardoso … RJ     2020        53364.
#>  7 cobertura_e_uso cobertura_… 3302056       Italva    RJ     2020        29720.
#>  8 cobertura_e_uso cobertura_… 3303302       Niterói   RJ     2020        13587.
#>  9 cobertura_e_uso cobertura_… 3304151       Quissamã  RJ     2020        73418.
#> 10 cobertura_e_uso cobertura_… 3304524       Rio das … RJ     2020        23293.
#> 11 cobertura_e_uso cobertura_… 3304755       São Fran… RJ     2020       114335.
#> 12 cobertura_e_uso cobertura_… 3305000       São João… RJ     2020        46268.
#> # ℹ 8 more variables: area_classes_ha <dbl>, pct_area_classes <dbl>,
#> #   area_restante_ha <dbl>, pct_area_restante <dbl>, n_classes <int>,
#> #   n_classes_total <int>, auditoria <chr>, situacao <chr>
# }
```
