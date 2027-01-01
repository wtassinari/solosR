# Área total do município em hectares (EPSG:5880)

Obtém a malha municipal do IBGE pelo
[geobr](https://github.com/ipeaGDS/geobr), reprojeta para o sistema
equal-area do Brasil (EPSG:5880), calcula a área em km² e converte para
hectares (`area_km2 * 100`). O resultado é usado como denominador em
[`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md)
e fica em cache local (`area_municipal/`).

## Usage

``` r
area_municipal_solos(
  uf,
  ano = NULL,
  ano_malha = NULL,
  geometria = FALSE,
  cache_dir = NULL,
  usar_cache = TRUE
)
```

## Arguments

- uf:

  Sigla, nome ou código da UF.

- ano:

  Ano do dado; usado para escolher a malha (`ano_malha`) quando
  `ano_malha` não é informado.

- ano_malha:

  Ano da malha do IBGE. `NULL` usa `ano` (limitado a 1970-2022; acima
  disso, o geobr devolve a malha de 2022).

- geometria:

  Se `TRUE`, devolve também a geometria (`sf`, EPSG:5880).

- cache_dir:

  Diretório de cache.

- usar_cache:

  Se `FALSE`, busca a malha de novo.

## Value

`tibble` com `cod_municipio`, `municipio`, `uf`, `ano_malha`,
`area_km2`, `area_total_ha` (e `geometria`, se pedido).

## Examples

``` r
# \donttest{
if (requireNamespace("geobr", quietly = TRUE)) {
  area_municipal_solos("RJ", ano = 2020)
}
#> # A tibble: 92 × 6
#>    cod_municipio municipio          uf    ano_malha area_km2 area_total_ha
#>    <chr>         <chr>              <chr>     <int>    <dbl>         <dbl>
#>  1 3300100       Angra Dos Reis     RJ           NA    823.         82287.
#>  2 3300159       Aperibé            RJ           NA     96.3         9634.
#>  3 3300209       Araruama           RJ           NA    649.         64947.
#>  4 3300225       Areal              RJ           NA    112.         11217.
#>  5 3300233       Armação Dos Búzios RJ           NA     72.7         7269.
#>  6 3300258       Arraial Do Cabo    RJ           NA    156.         15555.
#>  7 3300308       Barra Do Piraí     RJ           NA    592.         59209.
#>  8 3300407       Barra Mansa        RJ           NA    553.         55313.
#>  9 3300456       Belford Roxo       RJ           NA     80.3         8026.
#> 10 3300506       Bom Jardim         RJ           NA    389.         38921.
#> # ℹ 82 more rows
# }
```
