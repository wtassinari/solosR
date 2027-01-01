# Diretório de cache do solosR

Os arquivos brutos do MapBiomas (xlsx/xlsm) e as áreas municipais de
referência do `geobr` ficam em um diretório local. Por padrão,
`tools::R_user_dir("solosR", which = "cache")`; isso pode ser alterado
com a opção `solosR.cache_dir` ou com o argumento `cache_dir` das
funções.

## Usage

``` r
diretorio_cache_solos(cache_dir = NULL)
```

## Arguments

- cache_dir:

  Caminho. `NULL` usa a opção `solosR.cache_dir` ou o padrão.

## Value

Caminho do diretório (criado se não existir), como texto.

## Details

Estrutura criada:

- `brutos/<fonte_id>/`: arquivo original baixado do MapBiomas;

- `planilhas/<fonte_id>/`: xlsx/xlsm extraído (quando a fonte é zip);

- `parquet/`: saídas com `formato = "arrow"`;

- `area_municipal/`: áreas municipais do geobr em EPSG:5880;

- `catalogo.csv` e `atualizacoes.csv`: índice e histórico de
  atualizações.

## Examples

``` r
d <- diretorio_cache_solos(tempdir())
basename(d)
#> [1] "RtmpnsgKVc"
```
