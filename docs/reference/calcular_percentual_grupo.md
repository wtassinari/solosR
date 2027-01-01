# Percentual do município de um grupo de classes

Soma a área de várias classes (por exemplo, todas as florestas nativas,
ou toda a vegetação nativa) e calcula o percentual sobre a área total do
município, em EPSG:5880. É a forma mais rápida de montar indicadores
como "% de remanescente florestal", "% de vegetação nativa" ou "% de
área agrícola" para qualquer município, UF e ano ou período.

## Usage

``` r
calcular_percentual_grupo(
  dados,
  grupos,
  coluna = "class_level_1",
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
  [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md),
  se já tiver `area_total_ha`).

- grupos:

  Vetor nomeado ou (para grupos com várias classes) uma lista nomeada.
  Ex.: `c("Remanescente florestal" = "Forest")` ou
  `list("Vegetacao nativa" = c("Forest", "Herbaceous and Shrubby Vegetation"), "Agropecuaria" = "Farming")`.
  Use [`list()`](https://rdrr.io/r/base/list.html) quando o grupo tiver
  mais de uma classe: em [`c()`](https://rdrr.io/r/base/c.html), nomes
  repetidos são alterados automaticamente para `Vegetacao nativa1`,
  `Vegetacao nativa2`. Se não tiver nome, o nome do grupo é a própria
  classe.

- coluna:

  Coluna usada para escolher as classes: `"class_level_1"` a
  `"class_level_4"`, `"classe"`, `"classe_pt"` (nomes em português) etc.

- ano, periodo, uf, cod_municipio, municipio, ano_malha, tolerancia,
  cache_dir, usar_cache, verbose:

  Como em
  [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md).
  `periodo` pode ser um vetor de anos ou `c(primeiro, ultimo)`.

## Value

`tibble` com `tema`, `variavel`, `cod_municipio`, `municipio`, `uf`,
`ano`, `grupo`, `area_ha`, `area_total_ha`, `pct_area_municipio`,
`n_classes`, `auditoria` e `situacao`.

## Details

Por baixo, chama
[`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md)
com `nivel = 4` e depois agrupa.

## Examples

``` r
# \donttest{
rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                   arquivos = system.file("extdata", "rj_cobertura_30m_col11.xlsx",
                                          package = "solosR"), verbose = FALSE)
g <- calcular_percentual_grupo(rj, ano = 2020, grupos = list(
  "Remanescente florestal" = "Forest",
  "Vegetacao nativa" = c("Forest", "Herbaceous and Shrubby Vegetation"),
  "Agropecuaria" = "Farming"))
#> ℹ Etapa 1/4: conferindo os dados (1.093 linhas)
#> ℹ Etapa 2/4: aplicando o recorte: 92 município(s), ano(s) 2020-2020
#> ℹ Etapa 3/4: obtendo a área total do município (geobr, malha 2020, EPSG:5880)
#> ℹ Etapa 4/4: calculando percentuais e auditoria da soma
#> ℹ Auditoria da soma das classes x malha: 932 ok, 161 divergente(s) (tolerância
#>   2%)
#> ℹ Etapa 4/4: agrupando 3 grupo(s) de classes
head(g)
#> # A tibble: 6 × 13
#>   tema  variavel cod_municipio municipio uf      ano grupo area_ha area_total_ha
#>   <chr> <chr>    <chr>         <chr>     <chr> <int> <chr>   <dbl>         <dbl>
#> 1 cobe… cobertu… 3300100       Angra do… RJ     2020 Rema…  71066.        82287.
#> 2 cobe… cobertu… 3300100       Angra do… RJ     2020 Vege…  71660.        82287.
#> 3 cobe… cobertu… 3300100       Angra do… RJ     2020 Agro…   6208.        82287.
#> 4 cobe… cobertu… 3300159       Aperibé   RJ     2020 Rema…    504.         9634.
#> 5 cobe… cobertu… 3300159       Aperibé   RJ     2020 Vege…    782.         9634.
#> 6 cobe… cobertu… 3300159       Aperibé   RJ     2020 Agro…   8135.         9634.
#> # ℹ 4 more variables: pct_area_municipio <dbl>, n_classes <int>,
#> #   auditoria <chr>, situacao <chr>
# }
```
