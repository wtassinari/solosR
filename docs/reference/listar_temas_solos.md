# Lista os temas (eixos) do MapBiomas disponíveis no solosR

Lista os temas (eixos) do MapBiomas disponíveis no solosR

## Usage

``` r
listar_temas_solos(com_tabela = FALSE)
```

## Arguments

- com_tabela:

  Se `TRUE`, mostra apenas temas com tabela municipal tabular (baixável
  com
  [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md)).

## Value

`tibble` com `tema`, `titulo`, `descricao`, `n_variaveis`, `n_estavel`,
`n_raster_externo`, `n_beta` e `tem_tabela_municipal`.

## Examples

``` r
listar_temas_solos()
#> # A tibble: 8 × 8
#>   tema            titulo descricao n_variaveis n_estavel n_raster_externo n_beta
#>   <chr>           <chr>  <chr>           <int>     <int>            <int>  <int>
#> 1 cobertura_e_uso Cober… Mapas an…          14         9                4      1
#> 2 fogo            Fogo   Ocorrênc…           5         5                0      0
#> 3 agua            Água   Corpos h…           5         1                4      0
#> 4 degradacao      Degra… Fragment…           5         0                0      5
#> 5 solo            Solo   Estoque …           4         0                4      0
#> 6 carbono         Carbo… Carbono …           1         0                0      1
#> 7 atmosfera       Atmos… Temperat…           3         0                3      0
#> 8 risco_climatico Risco… Áreas ur…           3         0                0      3
#> # ℹ 1 more variable: tem_tabela_municipal <lgl>
```
