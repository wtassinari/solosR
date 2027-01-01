# Lista as variáveis do MapBiomas no catálogo do solosR

O `status` informa com honestidade o que dá para baixar como tabela
municipal:

## Usage

``` r
listar_variaveis_solos(
  tema = NULL,
  status = NULL,
  tabular_se_nao = c("informe", "remove")
)
```

## Arguments

- tema:

  Tema (id ou nome, ex.: `"fogo"`, `"Água"`).

- status:

  `"estavel"`, `"raster_externo"`, `"beta"` ou `NULL`.

- tabular_se_nao:

  `"informe"` (padrão) mostra todas; `"remove"` esconde as que não têm
  tabela municipal.

## Value

`tibble` com `fonte_id`, `variavel`, `tema`, `titulo`, `colecao`,
`status`, `tipo_fonte`, `anos`, `layout`, `url` e `rota`.

## Details

- `"estavel"`: estatística municipal oficial (xlsx/xlsm). É baixada e
  padronizada por
  [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md).

- `"raster_externo"`: só existe como raster/GeoTIFF, asset do Google
  Earth Engine ou repositório próprio (SoilData, CarbonData). A coluna
  `rota` diz como acessar.

- `"beta"`: produto publicado pelo MapBiomas como versão preliminar
  (raster/GEE, sem tabela municipal).

## Examples

``` r
listar_variaveis_solos(tema = "fogo")
#> # A tibble: 5 × 11
#>   fonte_id    variavel tema  titulo colecao status tipo_fonte anos  layout url  
#>   <chr>       <chr>    <chr> <chr>  <chr>   <chr>  <chr>      <chr> <chr>  <chr>
#> 1 area_queim… area_qu… fogo  Área … 5.1     estav… zip_wp     1985… terri… http…
#> 2 area_queim… area_qu… fogo  Área … 5.1     estav… zip_wp     1985… terri… http…
#> 3 fogo_sever… fogo_se… fogo  Sever… 5.1     estav… zip_wp     1985… terri… http…
#> 4 fogo_taman… fogo_ta… fogo  Taman… 5.1     estav… zip_wp     1985… terri… http…
#> 5 fogo_tempo… fogo_te… fogo  Tempo… 5.1     estav… zip_wp     1985… terri… http…
#> # ℹ 1 more variable: rota <chr>
subset(listar_variaveis_solos(), status == "estavel")[, c("variavel", "anos")]
#> # A tibble: 15 × 2
#>    variavel                   anos     
#>    <chr>                      <chr>    
#>  1 cobertura_30m              1985-2025
#>  2 desmatamento               1987-2025
#>  3 vegetacao_secundaria       1987-2025
#>  4 idade_vegetacao_secundaria 1987-2025
#>  5 mineracao                  1985-2025
#>  6 irrigacao                  1985-2025
#>  7 agricultura_segunda_safra  2000-2025
#>  8 frequencia_cultivos_anual  2017-2025
#>  9 frequencia_cultivos_media  2017-2025
#> 10 area_queimada_cobertura    1985-2024
#> 11 area_queimada_mensal       1985-2025
#> 12 fogo_severidade            1985-2025
#> 13 fogo_tamanho_cicatriz      1985-2025
#> 14 fogo_tempo_desde           1985-2025
#> 15 superficie_agua            1985-2025
```
