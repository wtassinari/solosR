# Mostra o que está no cache local

Mostra o que está no cache local

## Usage

``` r
info_base_solos(cache_dir = NULL)
```

## Arguments

- cache_dir:

  Diretório de cache.

## Value

Invisivelmente, `tibble` com `fonte_id`, `n_linhas`, `n_municipios`,
`ano_inicio`, `ano_fim`, `origem` e `data_atualizacao`.

## Examples

``` r
info_base_solos(cache_dir = tempfile("cache"))
#> 
#> Cache do solosR: /tmp/RtmpnsgKVc/cache10ad3346cde69 
#>   (vazio) Use baixar_solos() ou atualizar_base_solos().
```
