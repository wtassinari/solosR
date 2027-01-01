# Verifica o acesso às fontes do MapBiomas

Faz uma requisição leve (HEAD) a cada tabela do catálogo e informa se o
arquivo está acessível a partir deste computador. As fontes raster
(Google Earth Engine) aparecem como `"nao_tabular"`, com a rota de
acesso.

## Usage

``` r
verificar_fontes_solos(fonte = NULL)
```

## Arguments

- fonte:

  Ids ou aliases (veja
  [`listar_variaveis_solos()`](https://wtassinari.github.io/solosR/reference/listar_variaveis_solos.md)).
  `NULL` verifica todas as fontes tabulares.

## Value

`tibble` com `fonte_id`, `variavel`, `url`, `status_http`, `situacao` e
`mensagem`.

## Examples

``` r
# \donttest{
verificar_fontes_solos()
#> # A tibble: 40 × 6
#>    fonte_id                   variavel       url   status_http situacao mensagem
#>    <chr>                      <chr>          <chr>       <int> <chr>    <chr>   
#>  1 cobertura_30m              cobertura_30m  http…         200 acessiv… Arquivo…
#>  2 desmatamento               desmatamento   http…         200 acessiv… Arquivo…
#>  3 vegetacao_secundaria       vegetacao_sec… http…         200 acessiv… Arquivo…
#>  4 idade_vegetacao_secundaria idade_vegetac… http…         200 acessiv… Arquivo…
#>  5 mineracao                  mineracao      http…         200 acessiv… Arquivo…
#>  6 irrigacao                  irrigacao      http…         200 acessiv… Arquivo…
#>  7 agricultura_segunda_safra  agricultura_s… http…         200 acessiv… Arquivo…
#>  8 frequencia_cultivos_anual  frequencia_cu… http…         200 acessiv… Arquivo…
#>  9 frequencia_cultivos_media  frequencia_cu… http…         200 acessiv… Arquivo…
#> 10 cobertura_10m              cobertura_10m  NA             NA nao_tab… Google …
#> # ℹ 30 more rows
# }
```
