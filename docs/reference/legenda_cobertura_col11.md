# Legenda das classes de cobertura e uso da terra (Coleção 11)

Hierarquia oficial das classes do MapBiomas Cobertura e Uso da Terra
(Coleção 11, 30 m) com 34 classes: códigos e nomes de `class_level_0` a
`class_level_4` (em inglês, como nas tabelas oficiais), nome em
português, nome em inglês, cor do mapa (`cor_hex`) e uma nota de uso em
saúde (`uso_na_saude`).

## Usage

``` r
data(legenda_cobertura_col11)
```

## Format

Um `tibble` (`data.frame`) com 34 linhas e as colunas:

- classe_id:

  código da classe no MapBiomas (0, 3, 4, ...)

- cod_class_level_0..4:

  código hierárquico (ex.: "3.2.1.1")

- class_level_0..4:

  nome hierárquico em inglês (ex.: "Soybean")

- nome_pt:

  nome em português (ex.: "Soja")

- nome_en:

  nome em inglês

- cor_hex:

  cor da classe no mapa MapBiomas

- uso_na_saude:

  como a classe costuma ser usada em epidemiologia

## Source

MapBiomas, "Legend code - MapBiomas Brazil Collection 11",
<https://brasil.mapbiomas.org/codigos-de-legenda/>.

## Details

Gerada por `data-raw/gerar_legenda.R` a partir do arquivo oficial
`legend_code_mapbiomas_brazil_collection_11.csv`.

## See also

[`listar_classes_solos()`](https://wtassinari.github.io/solosR/reference/listar_classes_solos.md)
