# solosR: cobertura e uso da terra por município

## 1. O que vamos fazer

Vamos obter, para os municípios do Rio de Janeiro, **quantos hectares**
de cada tipo de cobertura e uso da terra existem em 2020, e **que
percentual do município** cada tipo representa. Esse tipo de variável é
muito usado em epidemiologia ambiental como medida contextual (por
exemplo, “% de área agrícola” como *proxy* de exposição a agrotóxicos,
ou “% de área florestal” para doenças transmitidas por vetores).

Os dados vêm das tabelas de estatísticas oficiais do MapBiomas (área em
ha por município e ano) e a área total do município vem do IBGE via
`geobr`, reprojetada para EPSG:5880 (equal-area).

## 1.1 De onde vêm os dados

O caminho é: imagens de satélite (Landsat 30 m e Sentinel-2 10 m) -\>
classificação da rede MapBiomas no Google Earth Engine -\> planilha
oficial do MapBiomas com a área em hectares de cada classe por município
e ano -\>
[`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md).
A área do município vem da malha do IBGE, via `geobr`, em EPSG:5880, e o
[`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md)
faz a divisão. O solosR não reprocessa imagens: devolve o número que o
MapBiomas publica.

Créditos ao [Data Zoom /
datazoom.amazonia](https://github.com/datazoompuc/datazoom.amazonia)
(<https://datazoom.com.br/amazonia/en/>), referência para este pipeline,
e ao [geobr](https://github.com/ipeaGDS/geobr) do IPEA.

## 2. Ver o que existe

``` r
listar_temas_solos()[, c("tema", "titulo", "n_estavel", "n_raster_externo", "n_beta")]
#> # A tibble: 8 × 5
#>   tema            titulo                   n_estavel n_raster_externo n_beta
#>   <chr>           <chr>                        <int>            <int>  <int>
#> 1 cobertura_e_uso Cobertura e uso da terra         9                4      1
#> 2 fogo            Fogo                             5                0      0
#> 3 agua            Água                             1                4      0
#> 4 degradacao      Degradação                       0                0      5
#> 5 solo            Solo                             0                4      0
#> 6 carbono         Carbono                          0                0      1
#> 7 atmosfera       Atmosfera                        0                3      0
#> 8 risco_climatico Risco climático                  0                0      3
```

A coluna `n_estavel` conta as variáveis com tabela municipal. Solo,
carbono, atmosfera e risco climático não têm tabela municipal: o pacote
informa a rota de acesso (GEE, SoilData, CarbonData) em vez de inventar
um download.

``` r
v <- listar_variaveis_solos(tema = "cobertura_e_uso", tabular_se_nao = "remove")
v[, c("variavel", "titulo", "anos")]
#> # A tibble: 9 × 3
#>   variavel                   titulo                                        anos 
#>   <chr>                      <chr>                                         <chr>
#> 1 cobertura_30m              Cobertura e uso da terra 30 m (Coleção 11)    1985…
#> 2 desmatamento               Desmatamento - perda de vegetação nativa anu… 1987…
#> 3 vegetacao_secundaria       Vegetação secundária anual                    1987…
#> 4 idade_vegetacao_secundaria Idade da vegetação secundária                 1987…
#> 5 mineracao                  Substância minerada (mineração)               1985…
#> 6 irrigacao                  Sistemas de irrigação                         1985…
#> 7 agricultura_segunda_safra  Uso agrícola - 2ª safra                       2000…
#> 8 frequencia_cultivos_anual  Frequência anual de cultivos (10 m)           2017…
#> 9 frequencia_cultivos_media  Frequência média de cultivos (10 m)           2017…
```

## 3. As classes de cobertura (Coleção 11)

``` r
listar_classes_solos(nivel = 1)[, c("classe_id", "class_level_1", "nome_pt")]
#> # A tibble: 34 × 3
#>    classe_id class_level_1                     nome_pt                       
#>        <int> <chr>                             <chr>                         
#>  1         0 Not Observed                      Não observado                 
#>  2         3 Forest                            Formação Florestal            
#>  3         4 Forest                            Formação Savânica             
#>  4         5 Forest                            Mangue                        
#>  5         6 Forest                            Floresta Alagável             
#>  6         7 Forest                            Savana Alagada (beta)         
#>  7         9 Farming                           Silvicultura                  
#>  8        11 Herbaceous and Shrubby Vegetation Campo Alagado e Área Pantanosa
#>  9        12 Herbaceous and Shrubby Vegetation Formação Campestre            
#> 10        13 Herbaceous and Shrubby Vegetation Formação Herbáceo-Arbustiva   
#> # ℹ 24 more rows
```

A coluna `uso_na_saude` traz uma explicação curta de cada classe
([`listar_classes_solos()`](https://wtassinari.github.io/solosR/reference/listar_classes_solos.md)).

## 4. Baixar os dados do RJ em 2020

Em uma sessão com internet, o comando é:

``` r
cobertura_rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020)
```

Aqui usamos um recorte pequeno (RJ, 2015-2020) que acompanha o pacote,
para que a vinheta rode sem internet:

``` r
arq <- system.file("extdata", "rj_cobertura_30m_col11.xlsx", package = "solosR")
cobertura_rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", periodo = 2015:2020,
                             arquivos = arq)
names(cobertura_rj)
#>  [1] "fonte_id"           "tema"               "variavel"          
#>  [4] "colecao"            "cod_municipio"      "municipio"         
#>  [7] "uf"                 "nome_uf"            "bioma"             
#> [10] "ano"                "valor_ha"           "area_ha"           
#> [13] "classe_id"          "classe"             "classe_pt"         
#> [16] "id"                 "country"            "regiao"            
#> [19] "municipality_state" "class_level_0"      "class_level_1"     
#> [22] "class_level_2"      "class_level_3"      "class_level_4"     
#> [25] "cod_class_level_0"  "cod_class_level_1"  "cod_class_level_2" 
#> [28] "cod_class_level_3"  "cod_class_level_4"  "area_total_ha"     
#> [31] "pct_area_municipio"
```

Cada linha é uma combinação de município, ano e classe. `valor_ha` é a
área em hectares; `class_level_1` a `class_level_4` são os níveis
hierárquicos do MapBiomas.

## 5. Percentual do município

``` r
pct <- calcular_percentual_municipal(cobertura_rj, ano = 2020, uf = "RJ", nivel = 1)
nrow(pct)  # 92 municípios x 5 grupos do nível 1
#> [1] 583
head(pct[, c("municipio", "class_level_1", "area_ha", "area_total_ha",
             "pct_area_municipio", "auditoria")], 10)
#> # A tibble: 10 × 6
#>    municipio    class_level_1 area_ha area_total_ha pct_area_municipio auditoria
#>    <chr>        <chr>           <dbl>         <dbl>              <dbl> <chr>    
#>  1 Angra dos R… Farming        6208.         82287.             7.54   ok       
#>  2 Angra dos R… Non vegetate…  2413.         82287.             2.93   ok       
#>  3 Angra dos R… Forest        71066.         82287.            86.4    ok       
#>  4 Angra dos R… Herbaceous a…   594.         82287.             0.722  ok       
#>  5 Angra dos R… Non vegetate…    72.6        82287.             0.0882 ok       
#>  6 Angra dos R… Water           472.         82287.             0.574  ok       
#>  7 Angra dos R… Non vegetate…    41.9        82287.             0.0509 ok       
#>  8 Aperibé      Farming        8135.          9634.            84.4    ok       
#>  9 Aperibé      Non vegetate…   212.          9634.             2.20   ok       
#> 10 Aperibé      Forest          504.          9634.             5.23   ok
```

`pct_area_municipio` é a área da classe dividida pela área total do
município (100 x). `auditoria = "divergente"` avisa quando a soma de
todas as classes difere da malha do IBGE além da tolerância (2%): é
normal em municípios costeiros, onde a máscara do MapBiomas inclui ou
exclui o mar de forma diferente.

``` r
d20 <- pct[pct$pct_area_municipio > 5, c("municipio", "class_level_1", "pct_area_municipio")]
d20[order(-d20$pct_area_municipio), ][1:5, ]
#> # A tibble: 5 × 3
#>   municipio          class_level_1      pct_area_municipio
#>   <chr>              <chr>                           <dbl>
#> 1 São João de Meriti Non vegetated area               97.6
#> 2 Paraty             Forest                           89.8
#> 3 Angra dos Reis     Forest                           86.4
#> 4 Cardoso Moreira    Farming                          84.5
#> 5 Aperibé            Farming                          84.4
```

## 6. Série multi-ano

``` r
pct_serie <- calcular_percentual_municipal(cobertura_rj, uf = "RJ", nivel = 1)
```

``` r
fl <- pct_serie[pct_serie$class_level_1 == "Forest", ]
media <- aggregate(pct_area_municipio ~ ano, data = fl, FUN = mean, na.rm = TRUE)
plot(media$ano, media$pct_area_municipio, type = "b", pch = 19, ylim = c(0, 100),
     xlab = "Ano", ylab = "% da área do município (média dos 92 municípios)",
     main = "Florestas nativas (Nível 1: Forest) - RJ")
abline(h = 0, col = "grey80", lty = 3)
```

![](solosR_files/figure-html/grafico-1.png)

## 7. Cache e atualização

``` r
ultima_atualizacao_solos()
#> [1] "2027-01-01"
diretorio_cache_solos()
#> [1] "/home/ubuntu/.cache/R/solosR"
```

As tabelas ficam em `tools::R_user_dir("solosR", "cache")`. Para limpar:
[`limpar_cache_solos()`](https://wtassinari.github.io/solosR/reference/limpar_cache_solos.md).
