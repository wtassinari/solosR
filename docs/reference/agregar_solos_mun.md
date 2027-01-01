# Soma as linhas de uma tabela do solosR por município

Junta numa linha por município todas as linhas de um recorte da tabela
de
[`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md),
somando a coluna de área e mantendo o primeiro valor não `NA` das demais
colunas (ano, UF, nome da classe...). É útil depois de filtrar parte das
classes, por exemplo:

## Usage

``` r
agregar_solos_mun(
  df,
  col_soma = NULL,
  drop_cols = "valor_ha",
  por = c("cod_municipio", "municipio"),
  avisar = TRUE,
  verbose = TRUE
)
```

## Arguments

- df:

  Tabela de
  [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md)
  (ou
  [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md),
  [`resumir_solos()`](https://wtassinari.github.io/solosR/reference/resumir_solos.md)).
  Também aceita `sf` (a geometria é descartada com aviso; use
  [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md)
  com `formato = "sf"` depois, se precisar).

- col_soma:

  Coluna somada. `NULL` (padrão) usa `area_ha` se existir, senão
  `valor_ha`.

- drop_cols:

  Coluna(s) descartada(s) da saída (padrão `"valor_ha"`, que é a mesma
  coisa que `area_ha`). `NULL` mantém todas.

- por:

  Colunas que identificam o município (padrão
  `c("cod_municipio", "municipio")`). Acrescente `"ano"`, `"classe"`
  etc. para somar separado.

- avisar:

  Se `TRUE` (padrão), avisa quando colunas meta têm mais de um valor por
  município.

- verbose:

  Se `TRUE` (padrão), mostra um resumo da operação; `FALSE` silencia.

## Value

`tibble` com uma linha por município (e colunas de `por`), a coluna
somada (`col_soma`) e as demais colunas com o primeiro valor não `NA` de
cada município.

## Details

    baixar_solos(variavel = "mineracao", uf = "MG", ano = 2020) |>
      dplyr::filter(class_level_1 == "Industrial") |>
      agregar_solos_mun()

A soma é feita com `na.rm = TRUE` (área ausente conta como zero). Se
alguma coluna mantida ("meta") tiver **valores diferentes dentro do
mesmo município** (ex.: várias classes, vários anos), a função avisa
(`solosR_agregar_multivalor`) e guarda o primeiro, porque uma soma com
essa coluna misturada não teria um único valor certo. Para não perder
informação, use `por =` (ex.:
`por = c("cod_municipio", "municipio", "ano")` ou `"classe"`).

## See also

[`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md)
(`nivel = "total"` faz a soma de tudo antes),
[`resumir_solos()`](https://wtassinari.github.io/solosR/reference/resumir_solos.md).

## Examples

``` r
arq <- system.file("extdata", "rj_cobertura_30m_col11.xlsx", package = "solosR")
rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                   arquivos = arq, verbose = FALSE)

# Agropecuária (Farming) por município: 92 linhas
agro <- rj[rj$class_level_1 == "Farming", ]
nrow(agro)
#> [1] 340
agro_mun <- agregar_solos_mun(agro)
#> Warning: ! Coluna(s) com mais de um valor por município: classe_id, classe_pt, id,
#>   class_level_2, class_level_3, class_level_4, cod_class_level_2,
#>   cod_class_level_3, and cod_class_level_4.  A função guarda o primeiro valor
#>   não `NA`; para separar, use `por =` (ex.: por = c("cod_municipio",
#>   "municipio", "ano")).
#> ℹ Agregado por cod_municipio + municipio: 340 -> 92 linha(s); `area_ha` somada
#>   (2.418.585 no total).
nrow(agro_mun)
#> [1] 92
head(agro_mun[, c("municipio", "area_ha", "pct_area_municipio")])
#> # A tibble: 6 × 3
#>   municipio          area_ha pct_area_municipio
#>   <chr>                <dbl>              <dbl>
#> 1 Angra dos Reis       6208.               7.44
#> 2 Aperibé              8135.              84.4 
#> 3 Araruama            44790.              68.9 
#> 4 Areal                6628.              59.0 
#> 5 Armação dos Búzios   3240.              44.9 
#> 6 Arraial do Cabo      1649.              10.1 
sum(agro_mun$area_ha) - sum(agro$area_ha)   # 0: nada se perde
#> [1] 0
```
