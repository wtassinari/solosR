# Limpa o cache local do solosR

Apaga os arquivos baixados, as planilhas extraídas, as áreas municipais
salvas e o histórico de atualizações. Na próxima chamada, tudo é baixado
de novo.

## Usage

``` r
limpar_cache_solos(cache_dir = NULL, confirmar = interactive())
```

## Arguments

- cache_dir:

  Diretório de cache (veja
  [`diretorio_cache_solos()`](https://wtassinari.github.io/solosR/reference/diretorio_cache_solos.md)).

- confirmar:

  Pede confirmação antes de apagar (padrão `TRUE` em sessões
  interativas).

## Value

Invisivelmente `TRUE`.

## Examples

``` r
limpar_cache_solos(tempfile("cache_solosR"), confirmar = FALSE)
#> ℹ Cache apagado: /tmp/RtmpnsgKVc/cache_solosR10ad34d382256
```
