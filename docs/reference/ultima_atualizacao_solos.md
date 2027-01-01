# Data da última atualização do cache do solosR

Data da última atualização do cache do solosR

## Usage

``` r
ultima_atualizacao_solos(fonte = NULL, cache_dir = NULL)
```

## Arguments

- fonte:

  Id ou alias da fonte (opcional). `NULL` = qualquer fonte.

- cache_dir:

  Diretório de cache.

## Value

`Date` da última atualização (ou `NA` se o cache estiver vazio).

## Examples

``` r
ultima_atualizacao_solos(cache_dir = tempfile("cache"))  # NA
#> [1] NA
```
