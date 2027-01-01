# Percentual municipal das classes do MapBiomas

Calcula a área de cada classe (em ha) e o seu percentual em relação à
**área total do município** (`pct_area_municipio`), obtida com
[`area_municipal_solos()`](https://wtassinari.github.io/solosR/reference/area_municipal_solos.md)
(geobr, EPSG:5880, `area_km2 * 100`). Quando a tabela tem hierarquia de
classes (cobertura 30 m: `class_level_0` a `class_level_4`), calcula
também `pct_dentro_tema`, que é a participação da classe dentro da
classe imediatamente acima na hierarquia (`area_pai_ha`) — por exemplo,
quanto de cada tipo de lavoura existe dentro de "Agriculture"
(`Soja / Temporary Crop`) ou quanto de `Pasture` existe dentro de
`Farming`. Em temas sem hierarquia, a classe "mãe" é o total do tema no
município/ano.

## Usage

``` r
calcular_percentual_municipal(
  dados,
  ano = NULL,
  periodo = NULL,
  uf = NULL,
  cod_municipio = NULL,
  municipio = NULL,
  nivel = 4L,
  por = NULL,
  area_ref = c("geobr", "fonte"),
  ano_malha = NULL,
  tolerancia = 2,
  auditar = TRUE,
  cache_dir = NULL,
  usar_cache = TRUE,
  verbose = TRUE
)
```

## Arguments

- dados:

  `tibble` de
  [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md)
  (ou com colunas `cod_municipio`, `ano`, `valor_ha` e as de classe).

- ano:

  Ano(s) a incluir. `NULL` mantém todos.

- periodo:

  Anos a manter: vetor de anos ou `c(primeiro, ultimo)`. Equivale a
  passar vários valores em `ano`.

- uf:

  UF(s) a incluir (sigla, nome ou código).

- cod_municipio:

  Código(s) IBGE de 7 dígitos (um ou vários).

- municipio:

  Nome(s) do(s) município(s) (um ou vários), sem se importar com acentos
  e caixa; aceita também códigos de 7 dígitos. Vale a união com
  `cod_municipio`. Nomes não encontrados geram aviso.

- nivel:

  Nível hierárquico usado como classe (0 = mais geral, 4 = mais
  detalhado). Níveis inexistentes na tabela são ignorados e o nível
  máximo disponível é usado (`classe` para temas sem hierarquia).

- por:

  Colunas extras de agrupamento (ex.: `"classe_irrigacao"`).

- area_ref:

  `"geobr"` (padrão) usa a malha municipal; `"fonte"` usa a soma de
  todas as classes do próprio dado (exige o dado completo do
  município/ano).

- ano_malha:

  Ano da malha do IBGE (veja
  [`area_municipal_solos()`](https://wtassinari.github.io/solosR/reference/area_municipal_solos.md)).

- tolerancia:

  Tolerância (%) para a auditoria de área.

- auditar:

  Se `TRUE`, inclui a comparação soma das classes x área municipal.

- cache_dir:

  Diretório de cache (malha do geobr).

- usar_cache:

  Usa a malha salva em cache.

- verbose:

  Mostra as etapas (Etapa 1/4 ... 4/4); `FALSE` silencia.

## Value

`tibble` com `tema`, `variavel`, `fonte_id`, `cod_municipio`,
`municipio`, `uf`, `ano`, colunas de classe, `area_ha`, `area_total_ha`,
`pct_area_municipio`, `area_pai_ha`, `pct_dentro_tema`,
`soma_classes_ha`, `divergencia_area_pct`, `auditoria` e `situacao`.

## Details

Regras explícitas de tratamento:

- Município sem malha no geobr: `area_total_ha = NA`,
  `pct_area_municipio = NA` e `situacao = "sem_malha"` (com aviso).

- `area_total_ha` igual a zero ou negativa: `situacao = "area_zero"`
  (percentual `NA`, nunca `Inf`).

- `valor_ha` ausente (`NA`) é tratado como zero na soma (o MapBiomas
  publica zeros, não NAs).

- Auditoria (`auditar = TRUE`, `area_ref = "geobr"`): compara a soma de
  todas as classes com a área municipal. Diferença maior que
  `tolerancia` (%) é sinalizada em `auditoria = "divergente"` (malha do
  IBGE e máscara do MapBiomas não coincidem exatamente; em municípios
  costeiros a diferença é maior).

- Percentual acima de `100 + tolerancia` gera aviso `solosR_pct_acima`.

## Examples

``` r
# \donttest{
# Dados reais do RJ (arquivo embutido, 2015-2020); usa a malha do geobr
dados <- baixar_solos(fonte = "cobertura_30m", uf = "RJ", periodo = 2015:2020,
                      arquivos = system.file("extdata", "rj_cobertura_30m_col11.xlsx",
                                             package = "solosR"), verbose = FALSE)
pct <- calcular_percentual_municipal(dados, ano = 2020, uf = "RJ", nivel = 1)
#> ℹ Etapa 1/4: conferindo os dados (6.558 linhas)
#> ℹ Etapa 2/4: aplicando o recorte: 92 município(s), ano(s) 2020-2020
#> ℹ Etapa 3/4: obtendo a área total do município (geobr, malha 2020, EPSG:5880)
#> ℹ Etapa 4/4: calculando percentuais e auditoria da soma
#> ℹ Auditoria da soma das classes x malha: 497 ok, 86 divergente(s) (tolerância
#>   2%)
subset(pct, pct_area_municipio > 5)
#> # A tibble: 237 × 19
#>    tema      variavel fonte_id cod_municipio municipio uf      ano class_level_0
#>    <chr>     <chr>    <chr>    <chr>         <chr>     <chr> <int> <chr>        
#>  1 cobertur… cobertu… cobertu… 3300100       Angra do… RJ     2020 Antropic     
#>  2 cobertur… cobertu… cobertu… 3300100       Angra do… RJ     2020 Natural      
#>  3 cobertur… cobertu… cobertu… 3300159       Aperibé   RJ     2020 Antropic     
#>  4 cobertur… cobertu… cobertu… 3300159       Aperibé   RJ     2020 Natural      
#>  5 cobertur… cobertu… cobertu… 3300209       Araruama  RJ     2020 Antropic     
#>  6 cobertur… cobertu… cobertu… 3300209       Araruama  RJ     2020 Antropic     
#>  7 cobertur… cobertu… cobertu… 3300209       Araruama  RJ     2020 Natural      
#>  8 cobertur… cobertu… cobertu… 3300209       Araruama  RJ     2020 Natural      
#>  9 cobertur… cobertu… cobertu… 3300225       Areal     RJ     2020 Antropic     
#> 10 cobertur… cobertu… cobertu… 3300225       Areal     RJ     2020 Natural      
#> # ℹ 227 more rows
#> # ℹ 11 more variables: class_level_1 <chr>, classe_id <chr>, area_ha <dbl>,
#> #   area_total_ha <dbl>, pct_area_municipio <dbl>, area_pai_ha <dbl>,
#> #   pct_dentro_tema <dbl>, soma_classes_ha <dbl>, divergencia_area_pct <dbl>,
#> #   auditoria <chr>, situacao <chr>
# }
```
