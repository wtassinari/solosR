# Legenda das classes de cobertura e uso da terra (Coleção 11)

Devolve a hierarquia oficial das classes (nível 0 = "Natural/Antrópico"
até nível 4 = classe detalhada), com os nomes em português e inglês, o
código de cor do mapa e uma breve explicação pensada para quem trabalha
com saúde: o que a classe é e como costuma ser usada como variável
contextual.

## Usage

``` r
listar_classes_solos(nivel = 4L, classe_pt = NULL)
```

## Arguments

- nivel:

  Nível hierárquico (0 a 4). Níveis baixos repetem classes.

- classe_pt:

  Filtrar por texto no nome em português (ex.: `"Lavoura"`).

## Value

`tibble` com `classe_id`, `cod_class_level_0..4`, `class_level_0..4`,
`nome_pt`, `nome_en`, `cor_hex`, `uso_na_saude`.

## Examples

``` r
head(listar_classes_solos(nivel = 1))
#> # A tibble: 6 × 11
#>   classe_id cod_class_level_0 class_level_0 class_level_1 class_level_2    
#>       <int> <chr>             <chr>         <chr>         <chr>            
#> 1         0 Undefined         Undefined     Not Observed  Not Observed     
#> 2         3 Natural           Natural       Forest        Forest Formation 
#> 3         4 Natural           Natural       Forest        Savanna Formation
#> 4         5 Natural           Natural       Forest        Mangrove         
#> 5         6 Natural           Natural       Forest        Floodable Forest 
#> 6         7 Natural           Natural       Forest        Flooded Savanna  
#> # ℹ 6 more variables: class_level_3 <chr>, class_level_4 <chr>, nome_pt <chr>,
#> #   nome_en <chr>, cor_hex <chr>, uso_na_saude <chr>
```
