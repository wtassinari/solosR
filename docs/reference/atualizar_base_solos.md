# Atualiza o banco local (cache) do solosR

Baixa para o cache todas as tabelas tabulares (ou as selecionadas) e
registra a data de atualização em `atualizacoes.csv`. O que já está no
cache não é baixado de novo, a menos que `forcar = TRUE`. As tabelas do
MapBiomas são republicadas a cada coleção (e o arquivo ganha uma URL
nova); quando isso acontecer, use `forcar = TRUE` ou limpe o cache.

## Usage

``` r
atualizar_base_solos(
  variavel = NULL,
  tema = NULL,
  ano = NULL,
  periodo = NULL,
  forcar = FALSE,
  cache_dir = NULL,
  verbose = TRUE
)
```

## Arguments

- variavel:

  Id ou alias da(s) variável(is). `NULL` = todas as tabulares.

- tema:

  Tema (opcional).

- ano:

  Ano(s) desejados; usado só para relatar a cobertura do cache.

- periodo:

  Anos inicial e final (opcional).

- forcar:

  Baixa de novo o que já existe.

- cache_dir:

  Diretório de cache.

- verbose:

  Mostra o andamento por etapa (download em paralelo, leitura e
  padronização). `FALSE` silencia tudo.

## Value

Invisivelmente, `tibble` com as atualizações feitas nesta chamada
(`data_atualizacao`, `fonte_id`, `url`, `arquivo`, `n_linhas`,
`origem`).

## Examples

``` r
# \donttest{
atualizar_base_solos(variavel = c("desmatamento", "vegetacao_secundaria"))
#> ℹ Etapa 2/5 [desmatamento, 1/2]: tabela padronizada já está no cache
#>   (padronizado.rds; use sobrescrever = TRUE para baixar de novo)
#> ℹ Etapa 2/5 [vegetacao_secundaria, 2/2]: tabela padronizada já está no cache
#>   (padronizado.rds; use sobrescrever = TRUE para baixar de novo)
#> # A tibble: 0 × 6
#> # ℹ 6 variables: data_atualizacao <dttm>, fonte_id <chr>, url <chr>,
#> #   arquivo <chr>, n_linhas <int>, origem <chr>
ultima_atualizacao_solos()
#> [1] "2027-01-01"
# }
```
