<!--
  solosR - README
  Sticker: man/figures/logo.png (512x512, PNG com fundo transparente).
  Para trocar o sticker, veja a seção "Atualizando o sticker" no fim deste arquivo.
-->

# solosR

<img src="man/figures/logo.png" align="right" width="180" alt="sticker do pacote solosR" />

<!-- badges: start -->
[![R-CMD-check](https://img.shields.io/badge/R--CMD--check-pending-lightgrey.svg)](https://github.com/wtassinari/solosR/actions)
[![pkgdown](https://img.shields.io/badge/docs-pkgdown-blue.svg)](https://wtassinari.github.io/solosR/)
[![Version](https://img.shields.io/github/v/release/wtassinari/solosR?include_prereleases&label=Version&color=blue)](https://github.com/wtassinari/solosR/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

**solosR** baixa, organiza e calcula o **percentual da área de cada município
brasileiro** coberta por cada tipo de uso e cobertura da terra do
[MapBiomas](https://brasil.mapbiomas.org/) (floresta, pastagem, soja, área
urbanizada, água, área queimada...). A saída é uma tabela pronta para entrar
em estudos ecológicos de saúde como **variável contextual** por município e
ano.

A filosofia é a mesma do [queimadasR](https://github.com/wtassinari/queimadasR)
e do [desastresR](https://github.com/wtassinari/desastresR): funções simples,
poucos argumentos, nomes em português e cache local. Nada é simulado: o que é
devolvido é o que o MapBiomas publica.

---

## Para quem vem da saúde: o que é o MapBiomas e por que isso importa

O MapBiomas usa imagens de satélite (Landsat, com 30 m de resolução) para
classificar, **todo ano desde 1985**, o que existe sobre cada pedaço do
território brasileiro: floresta, campo, pastagem, lavouras, cidade, mina,
água etc. É como um mapa anual de "o que tem no chão", em que cada pixel de
30 × 30 m recebe um código de classe.

Para epidemiologia, essas classes funcionam como medidas do **ambiente onde
as pessoas vivem**:

| Pergunta de pesquisa (exemplo) | Variável do solosR | Tema |
|:---|:---|:---|
| Há mais intoxicações por agrotóxicos onde há mais lavoura e pasto? | % de área agrícola (`Soja`, `Sugar cane`, `Pasture`, `Agriculture`) | cobertura e uso |
| Doenças transmitidas por vetores em área de floresta ou de alagado? | % `Forest`, % `Wetland` | cobertura e uso, água |
| O efeito da poluição do ar é maior onde há mais queimada? | área queimada (ha) e % do município queimado | fogo |
| Deslizamentos e alagamentos em cidades com encosta e rio? | áreas urbanas suscetíveis (BETA) | risco climático |
| Urbanização e densidade populacional | % `Urban Area` | cobertura e uso |

Toda tabela do solosR traz **área em hectares** (`valor_ha`) e, depois de
`calcular_percentual_municipal()`, o **percentual do município**
(`pct_area_municipio`). Com esses percentuais você não depende do tamanho do
município e pode comparar municípios grandes e pequenos.

---

## Instalação

```r
# install.packages("remotes")
remotes::install_github("wtassinari/solosR")
```

O pacote depende de `geobr` (malha municipal do IBGE), `sf`, `httr2`,
`readxl`, `cli`, `rlang` e `tibble`. `arrow` é opcional (para salvar em
Parquet).

---

## Como o MapBiomas classifica o solo (em 5 minutos)

O MapBiomas organiza as classes em uma **hierarquia de 5 níveis**. Quanto
maior o número do nível, mais detalhada a classe:

```
Nível 0        Nível 1              Nível 2        Nível 3            Nível 4 (classe)
Natural/Antropic
  Antropic  >  3. Farming
                 ├── 3.1. Pasture                                   -> Pastagem
                 ├── 3.2. Agriculture
                 │      ├── 3.2.1. Temporary Crop
                 │      │      ├── 3.2.1.1. Soybean                 -> Soja
                 │      │      ├── 3.2.1.2. Sugar cane              -> Cana
                 │      │      ├── 3.2.1.3. Rice                    -> Arroz
                 │      │      ├── 3.2.1.4. Cotton (beta)           -> Algodão
                 │      │      └── 3.2.1.5. Other Temporary Crops   -> Outras lavouras temporárias
                 │      └── 3.2.2. Perennial Crop
                 │             ├── 3.2.2.1. Coffee                  -> Café
                 │             ├── 3.2.2.2. Citrus                  -> Citrus
                 │             ├── 3.2.2.3. Palm Oil                -> Dendê
                 │             └── 3.2.2.4. Other Perennial Crops   -> Outras lavouras perenes
                 ├── 3.3. Forest Plantation                          -> Silvicultura
                 └── 3.4. Mosaic of Uses                              -> Mosaico de usos
```

**Como ler a hierarquia.** A classe `Soja` aparece nos quatro níveis:
`3.2.1.1` (nível 4), `3.2.1` (nível 3), `3.2` (nível 2) e `3` (nível 1). Se
você somar todos os municípios filtrando `class_level_1 == "3. Farming"`,
recebe a **área agrícola total** (pasto + lavouras + silvicultura + mosaico).
Isso é o que o seu exemplo de código fez com `class_level_1 == "Forest"`:
soma automaticamente todas as florestas nativas, **sem** a silvicultura, que
fica em `Farming`.

**Dica de saúde:** as classes `Mosaic of Uses` (mosaico de usos) e `Pasture`
(inclui pasto natural e plantado) são as mais difíceis de interpretar. Em
municípios com agricultura familiar, quase tudo cai em `Mosaic of Uses`. Se
o objetivo é "exposição agrícola", o mais seguro é usar o **nível 1**
(`Farming`), que inclui pasto, lavoura, silvicultura e mosaico, ou o **nível
2** (`Agriculture`), que isola só as lavouras.

**Onde ver isso no R:** cada linha da saída tem as colunas `class_level_0` a
`class_level_4` (nomes) e `cod_class_level_0` a `cod_class_level_4` (códigos
numéricos). `listar_classes_solos()` mostra a legenda completa com nomes em
português e uma nota sobre o uso de cada classe em saúde.

---

## Tabela de combinações das classes de uso e cobertura (Coleção 11)

A tabela abaixo lista **todas as combinações de classes** que existem nos
dados municipais da Coleção 11 do MapBiomas 30 m (fonte: aba `COVERAGE_11` da
tabela oficial "Biomas, Estados e Municípios"). "—" significa que o nível
repete a classe final. O código é o valor de `classe_id` no arquivo
original (e de `classe_id` no resultado do solosR).

| Código | Nível 1 (grupo) | Nível 2 | Nível 3 | Nível 4 (classe) | Nome em português | Como costuma ser usado em saúde |
|:---:|:---|:---|:---|:---|:---|:---|
| 0 | — | — | — | **Not Observed** | Não observado |  |
| 3 | Forest | — | — | **Forest Formation** | Formação Florestal | Floresta densa nativa: cobertura vegetal máxima; indicador de ambiente preservado. |
| 4 | Forest | — | — | **Savanna Formation** | Formação Savânica | Vegetação savânica/cerrado nativo: arbórea ou arbustiva densa. |
| 5 | Forest | — | — | **Mangrove** | Mangue | Manguezal: vegetação costeira alagada; proteção contra marés e erosão. |
| 6 | Forest | — | — | **Floodable Forest** | Floresta Alagável | Floresta periodicamente alagada (igapó/várzea). |
| 7 | Forest | — | — | **Flooded Savanna** | Savana Alagada (beta) | Savana periodicamente alagada (BETA). |
| 9 | Farming | — | — | **Forest Plantation** | Silvicultura | Silvicultura (eucalipto, pinus): floresta plantada, não nativa. |
| 11 | Herbaceous and Shrubby Vegetation | — | — | **Wetland** | Campo Alagado e Área Pantanosa | Área alagada / brejo; pode favorecer vetores (ex.: mosquitos). |
| 12 | Herbaceous and Shrubby Vegetation | — | — | **Grassland Formation** | Formação Campestre | Campo/campo limpo de gramíneas nativas (pampa, campo de altitude). |
| 13 | Herbaceous and Shrubby Vegetation | — | — | **Herbaceous-Shrub Mosaic** | Formação Herbáceo-Arbustiva | Mosaico herbáceo-arbustivo nativo. |
| 15 | Farming | — | — | **Pasture** | Pastagem | Pastagem (inclui pasto plantado e natural): principal uso agropecuário; comum em análises de exposição agrícola e a agrotóxicos. |
| 20 | Farming | Agriculture | Temporary Crop | **Sugar cane** | Cana | Cana-de-açúcar: exposição a cana (agrotóxicos, queima histórica, poeira). |
| 21 | Farming | — | — | **Mosaic of Uses** | Mosaico de usos | Mosaico de usos: ocupação agrícola diversificada em pequenas propriedades (difícil separar lavoura/pasto). |
| 23 | Non vegetated area | — | — | **Beach, Dune and Sand Spot** | Praia, Duna e Areal | Praia, duna e areal: ambiente costeiro. |
| 24 | Non vegetated area | — | — | **Urban Area** | Área Urbanizada | Área urbanizada: sede urbana; usado para urbanização, densidade e risco urbano. |
| 25 | Non vegetated area | — | — | **Other non Vegetated Areas** | Outras Área não Vegetadas | Outras áreas não vegetadas (solo exposto, rocha). |
| 29 | Herbaceous and Shrubby Vegetation | — | — | **Rocky Outcrop** | Afloramento Rochoso | Afloramento rochoso. |
| 30 | Non vegetated area | — | — | **Mining** | Mineração | Mineração: garimpo/industrial; exposição a mercúrio (garimpo), poeira. |
| 31 | Water | — | — | **Aquaculture** | Aquicultura | Aquicultura (tanques, açudes de produção). |
| 32 | Herbaceous and Shrubby Vegetation | — | — | **Hypersaline Tidal Flat** | Apicum | Apicum (solo salino costeiro). |
| 33 | Water | — | — | **River, Lake and Ocean** | Rio, Lago e Oceano | Rio, lago e oceano: água continental e costeira. |
| 35 | Farming | Agriculture | Perennial Crop | **Palm Oil** | Dendê | Dendê (cacau/dendê em palmeiras). |
| 39 | Farming | Agriculture | Temporary Crop | **Soybean** | Soja | Soja: principal lavoura temporária; exposição a agrotóxicos. |
| 40 | Farming | Agriculture | Temporary Crop | **Rice** | Arroz | Arroz (irrigado ou sequeiro). |
| 41 | Farming | Agriculture | Temporary Crop | **Other Temporary Crops** | Outras Lavouras Temporárias | Outras lavouras temporárias (milho, feijão, mandioca etc.). |
| 46 | Farming | Agriculture | Perennial Crop | **Coffee** | Café | Café. |
| 47 | Farming | Agriculture | Perennial Crop | **Citrus** | Citrus | Citrus (laranja, limão...). |
| 48 | Farming | Agriculture | Perennial Crop | **Other Perennial Crops** | Outras Lavouras Perenes | Outras lavouras perenes. |
| 49 | Forest | — | — | **Wooded Sandbank Vegetation** | Restinga Arbórea | Restinga arbórea (Mata Atlântica costeira). |
| 50 | Herbaceous and Shrubby Vegetation | — | — | **Herbaceous Sandbank Vegetation** | Restinga Herbácea ou Arbustiva | Restinga herbácea ou arbustiva. |
| 62 | Farming | Agriculture | Temporary Crop | **Cotton (beta)** | Algodão (beta) | Algodão (BETA): alta intensidade de agrotóxicos. |
| 75 | Non vegetated area | — | — | **Photovoltaic Power Plant (beta)** | Usina Fotovoltaica | Usina fotovoltaica (BETA). |
| 84 | Herbaceous and Shrubby Vegetation | — | — | **Marisma** | Marismas (beta) | Marisma (salgueiral costeiro, BETA). |
| 91 | Non vegetated area | — | — | **Wind Farm** | Parque eólico (beta) | Parque eólico (BETA). |

> **Observação:** as classes com "(beta)" são publicadas pelo MapBiomas como
> versão preliminar. A classe `0` ("Não observado") indica área fora da
> máscara de observação (por exemplo, oceano aberto e alguns pontos de
> nuvem na cena).

### Como as classes aparecem nos outros temas

Os outros temas não usam a mesma hierarquia da cobertura. O solosR
padroniza assim:

| Tema / variável | Colunas de classe na saída | Exemplo de valor |
|:---|:---|:---|
| Desmatamento, vegetação secundária | `classe_transicao` + `class_level_0..4` | `classe_transicao = "Perda de Veg. Primária"`, `class_level_1 = "Forest"` |
| Mineração | `classe` (substância), `class_level_1` (atividade), `class_level_2` (superfície) | `classe = "Sem Substância"`, `class_level_1 = "Garimpo"`, `class_level_2 = "Solo exposto"` |
| Irrigação | `classe_irrigacao`, `classe_agricultura` | `classe_irrigacao = "Center Pivot Irrigation"`, `classe_agricultura = "Soybean"` |
| Agricultura 2ª safra | `classe_segunda_safra` | `"Milho de segunda safra"` |
| Frequência de cultivos | `classe` | `"1 ciclo"`, `"2 ciclos"` |
| Fogo, água | `classe` (classe da cobertura queimada / tipo de água) | `"Formação Florestal"`, `"Pastagem"`, `"Água"` |

---

## O que dá para baixar (e o que não dá)

O solosR separa com honestidade o que o MapBiomas publica como **tabela
municipal** e o que só existe como **raster/GEE ou repositório externo**:

| Status | O que é | `baixar_solos()` |
|:---|:---|:---|
| `estavel` | Estatística municipal oficial (xlsx/xlsm) | Baixa, padroniza e filtra |
| `raster_externo` | GeoTIFF, asset do Google Earth Engine, SoilData, CarbonData | Informa a rota de acesso (não inventa download) |
| `beta` | Produto preliminar do MapBiomas (raster/GEE) | Informa a rota de acesso |

**Os 8 eixos do MapBiomas e o que o solosR faz com cada um** (`listar_temas_solos()`):

| Tema (`tema`) | O que cobre | Variáveis | Tabela municipal | Raster/GEE | BETA |
|:---|:---|:---|:---|:---|:---|
| cobertura_e_uso | cobertura 30 m e 10 m, agricultura, pastagem, mineração, urbano, desmatamento, vegetação secundária, infraestrutura | 14 | 9 | 4 | 1 |
| fogo | área queimada (anual e mensal), severidade, tamanho de cicatriz, tempo desde o último fogo | 5 | 5 | 0 | 0 |
| agua | superfície de água anual (Coleção 5), frequência, permanência, tempo desde a última ocorrência | 5 | 1 | 4 | 0 |
| degradacao | fragmentação, borda, fogo, vegetação secundária, distúrbio de dossel, corte seletivo | 5 | 0 | 0 | 5 |
| solo | carbono orgânico do solo, granulometria, textura, pedregosidade | 4 | 0 | 4 | 0 |
| carbono | biomassa acima do solo | 1 | 0 | 0 | 1 |
| atmosfera | temperatura, precipitação, qualidade do ar (MP10, MP2,5) | 3 | 0 | 3 | 0 |
| risco_climatico | áreas urbanas suscetíveis a deslizamentos e a inundações/enxurradas/alagamentos, segurança hídrica | 3 | 0 | 0 | 3 |

Só **cobertura e uso**, **fogo** e **água** têm tabela municipal oficial para baixar. Degradação, solo, carbono, atmosfera e risco climático existem só como raster/GEE ou repositório próprio, e o pacote informa a rota em vez de fingir um download.

**Catálogo completo** (`listar_variaveis_solos()`):

| `variavel` | Tema | Status | Anos | Arquivo | Rota |
|:---|:---|:---|:---|:---|:---|
| cobertura_30m | cobertura_e_uso | estavel | 1985-2025 | xlsx/xlsm oficial | tabela municipal oficial (baixável) |
| desmatamento | cobertura_e_uso | estavel | 1987-2025 | xlsx/xlsm oficial | tabela municipal oficial (baixável) |
| vegetacao_secundaria | cobertura_e_uso | estavel | 1987-2025 | xlsx/xlsm oficial | tabela municipal oficial (baixável) |
| idade_vegetacao_secundaria | cobertura_e_uso | estavel | 1987-2025 | xlsx/xlsm oficial | tabela municipal oficial (baixável) |
| mineracao | cobertura_e_uso | estavel | 1985-2025 | xlsx/xlsm oficial | tabela municipal oficial (baixável) |
| irrigacao | cobertura_e_uso | estavel | 1985-2025 | xlsx/xlsm oficial | tabela municipal oficial (baixável) |
| agricultura_segunda_safra | cobertura_e_uso | estavel | 2000-2025 | xlsx/xlsm oficial | tabela municipal oficial (baixável) |
| frequencia_cultivos_anual | cobertura_e_uso | estavel | 2017-2025 | xlsx/xlsm oficial | tabela municipal oficial (baixável) |
| frequencia_cultivos_media | cobertura_e_uso | estavel | 2017-2025 | xlsx/xlsm oficial | tabela municipal oficial (baixável) |
| cobertura_10m | cobertura_e_uso | raster_externo | — | — | raster/GEE/GeoTIFF |
| pastagem_idade | cobertura_e_uso | raster_externo | — | — | raster/GEE/GeoTIFF |
| pastagem_vigor | cobertura_e_uso | raster_externo | — | — | raster 30 m (GEE/GeoTIFF) |
| areas_urbanizadas | cobertura_e_uso | raster_externo | — | — | raster/GEE/GeoTIFF |
| infraestrutura | cobertura_e_uso | beta | — | — | BETA: raster/GEE |
| area_queimada_cobertura | fogo | estavel | 1985-2024 | xlsx/xlsm oficial | tabela municipal oficial (baixável) |
| area_queimada_mensal | fogo | estavel | 1985-2025 | xlsx/xlsm oficial | tabela municipal oficial (baixável) |
| fogo_severidade | fogo | estavel | 1985-2025 | xlsx/xlsm oficial | tabela municipal oficial (baixável) |
| fogo_tamanho_cicatriz | fogo | estavel | 1985-2025 | xlsx/xlsm oficial | tabela municipal oficial (baixável) |
| fogo_tempo_desde | fogo | estavel | 1985-2025 | xlsx/xlsm oficial | tabela municipal oficial (baixável) |
| superficie_agua | agua | estavel | 1985-2025 | xlsx/xlsm oficial | tabela municipal oficial (baixável) |
| agua_corpos_hidricos | agua | raster_externo | — | — | raster/GEE/GeoTIFF |
| agua_frequencia | agua | raster_externo | — | — | raster/GEE/GeoTIFF |
| agua_tempo_permanencia | agua | raster_externo | — | — | raster/GEE/GeoTIFF |
| agua_tempo_desde_ultima | agua | raster_externo | — | — | raster/GEE/GeoTIFF |
| degradacao_fragmentacao | degradacao | beta | — | — | BETA: raster/GEE |
| degradacao_borda | degradacao | beta | — | — | BETA: raster/GEE |
| degradacao_fogo | degradacao | beta | — | — | BETA: raster/GEE |
| degradacao_disturbio_dossel | degradacao | beta | — | — | BETA: raster/GEE |
| degradacao_corte_seletivo | degradacao | beta | — | — | BETA: raster/GEE |
| solo_estoque_carbono | solo | raster_externo | 1985-2025 | — | raster/GEE/GeoTIFF |
| solo_granulometria | solo | raster_externo | — | — | raster/GEE/GeoTIFF |
| solo_textura | solo | raster_externo | — | — | raster/GEE/GeoTIFF |
| solo_pedregosidade | solo | raster_externo | — | — | raster/GEE/GeoTIFF |
| carbono_biomassa_acima_solo | carbono | beta | 2013-2025 | — | BETA: GEE (CarbonData) |
| atmosfera_temperatura | atmosfera | raster_externo | — | — | GEE (ou climateR/sisamR para série diária) |
| atmosfera_precipitacao | atmosfera | raster_externo | — | — | GEE (ou climateR/sisamR para série diária) |
| atmosfera_qualidade_ar | atmosfera | raster_externo | 2003-2025 | — | GEE (ou climateR/sisamR para série diária) |
| risco_deslizamentos | risco_climatico | beta | — | — | BETA: raster/GEE |
| risco_inundacoes | risco_climatico | beta | — | — | BETA: raster/GEE |
| risco_seguranca_hidrica | risco_climatico | beta | — | — | BETA: raster/GEE |

---

## Como o percentual é calculado

1. A área de cada classe (`valor_ha`) vem da tabela oficial do MapBiomas
   (a mesma usada na plataforma e no site).
2. A área total do município vem do **IBGE via `geobr::read_municipality()`**,
   reprojetada para **EPSG:5880** (Albers *equal-area* para o Brasil, em
   metros), como no exemplo de código:

   ```r
   mun <- geobr::read_municipality(code_muni = "RJ", year = 2020) |>
     sf::st_transform(5880) |>
     dplyr::mutate(area_km2 = as.numeric(sf::st_area(.)) / 1e6)
   # area_total_ha = area_km2 * 100
   ```
3. `pct_area_municipio = 100 * area_ha / area_total_ha`.
4. `pct_dentro_tema = 100 * area_ha / area_pai_ha`, onde a classe "mãe" é
   um nível acima (ex.: participação da `Soja` dentro de `Agriculture`).
5. **Auditoria:** compara a soma de todas as classes com a área do município.
   Se a diferença passar de `tolerancia` (2%), marca
   `auditoria = "divergente"`. É comum em municípios costeiros, porque a
   máscara do MapBiomas e a malha do IBGE tratam a costa de forma diferente.

Casos especiais, tratados de forma explícita:

| Situação | Resultado |
|:---|:---|
| Município sem malha no geobr | `pct_area_municipio = NA`, `situacao = "sem_malha"` (com aviso) |
| Área municipal igual a zero | `pct_area_municipio = NA`, `situacao = "area_zero"` (nunca `Inf`) |
| `valor_ha` ausente | tratado como zero na soma |
| Percentual acima de 100% + tolerância | aviso `solosR_pct_acima` |
| Malha mudou de ano (fusões/emancipações) | use `ano_malha =` |

---

## Exemplo reprodutível: Rio de Janeiro, 2020

```r
library(solosR)

# 1. Baixa a cobertura 30 m (Coleção 11) do RJ em 2020.
#    Na primeira vez baixa o arquivo oficial (78 MB) e guarda no cache.
cobertura_rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020)

# 2. Percentual do município por grupo (nível 1):
#    Forest, Herbaceous and Shrubby Vegetation, Farming,
#    Non vegetated area, Water
pct <- calcular_percentual_municipal(cobertura_rj, uf = "RJ", nivel = 1)

# 3. Municípios com mais de 50% de área florestal nativa
pct |>
  subset(class_level_1 == "Forest" & pct_area_municipio > 50) |>
  transform(pct_area_municipio = round(pct_area_municipio, 1)) |>
  {\(d) d[order(-d$pct_area_municipio), c("municipio", "area_ha",
                                          "area_total_ha", "pct_area_municipio")]}()
```

Resultado (`calcular_percentual_municipal()`, malha do IBGE de 2020 via geobr, EPSG:5880):

| `class_level_1` | O que é (em saúde) | Área (ha) | % do RJ |
|:---|:---|:---|:---|
| Farming | Agropecuária (pasto, lavoura, silvicultura, mosaico) | 2.418.584,8 | 54,4 |
| Forest | Floresta nativa | 1.358.601,6 | 30,5 |
| Herbaceous and Shrubby Vegetation | Formação savânica/campestre | 238.845,6 | 5,4 |
| Non vegetated area | Área não vegetada (urbano, mineração, solo exposto) | 253.178,6 | 5,7 |
| Water | Corpo d'água | 102.846,5 | 2,3 |

Somando os 92 municípios, as classes da Coleção 11 somam 4.372.057 ha (≈ 43.721 km²); a malha do IBGE soma 4.449.453 ha (≈ 44.495 km²), diferença de -1,7%. A auditoria por município marca `divergente` quando a diferença passa de 2%: aqui, 80 municípios ficaram `ok` e 12 `divergente` (na maioria litorâneos da Região dos Lagos e do Norte Fluminense, onde a máscara do MapBiomas e a linha de costa do IBGE divergem).

**Municípios com maior percentual de floresta nativa em 2020:**

| Município | Floresta (ha) | Área do município (ha) | % floresta | Auditoria |
|:---|:---|:---|:---|:---|
| Paraty | 83.904,7 | 93.433,3 | 89,8 | ok |
| Angra dos Reis | 71.065,7 | 82.287,4 | 86,4 | ok |
| Mangaratiba | 29.105,3 | 37.279,3 | 78,1 | ok |
| Nova Friburgo | 64.589,3 | 95.135,3 | 67,9 | ok |
| Engenheiro Paulo de Frontin | 8.890,1 | 14.123,8 | 62,9 | ok |
| Cachoeiras de Macacu | 58.884,0 | 97.051,4 | 60,7 | ok |
| Teresópolis | 45.620,0 | 78.598,2 | 58,0 | ok |
| Petrópolis | 45.678,6 | 80.351,0 | 56,8 | ok |

### Recorte multi-ano

```r
# Série 2015-2020 para os municípios do RJ
serie <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", periodo = c(2015, 2020))
serie_pct <- calcular_percentual_municipal(serie, uf = "RJ", nivel = 1)

# Percentual de pasto e lavoura (Farming) por ano, média dos 92 municípios do RJ
farming <- subset(serie_pct, class_level_1 == "Farming")
aggregate(pct_area_municipio ~ ano, data = farming, FUN = mean)
```

Percentual do território do estado (soma dos 92 municípios), por ano:

| ano | % Forest | % Herbaceous and Shrubby Vegetation | % Farming | % Non vegetated area | % Water |
|:---|:---|:---|:---|:---|:---|
| 2015 | 30,1 | 6,3 | 54,0 | 5,6 | 2,2 |
| 2016 | 30,3 | 6,1 | 54,1 | 5,6 | 2,2 |
| 2017 | 30,3 | 5,9 | 54,2 | 5,6 | 2,2 |
| 2018 | 30,4 | 5,7 | 54,3 | 5,6 | 2,2 |
| 2019 | 30,5 | 5,5 | 54,3 | 5,7 | 2,2 |
| 2020 | 30,5 | 5,4 | 54,3 | 5,7 | 2,3 |

### Outros temas no mesmo estilo

```r
# Área queimada anual por classe de cobertura (MapBiomas Fogo 5.1)
queimada <- baixar_solos(variavel = "area_queimada_cobertura", uf = "RJ", ano = 2023)
calcular_percentual_municipal(queimada, uf = "RJ", nivel = 4)

# Desmatamento (perda de vegetação nativa)
desmat <- baixar_solos(variavel = "desmatamento", uf = "RJ", periodo = c(2019, 2020))

# Superfície de água (Coleção 5)
agua <- baixar_solos(variavel = "superficie_agua", uf = "RJ", ano = 2020)
```

### Variáveis que não têm tabela municipal

```r
listar_variaveis_solos(tema = "solo")
# mostra status "raster_externo" e a rota (assets GEE do MapBiomas Solo,
# SoilData em https://data.inpe.br/geodinamica/soil/soil/)

# pedir download gera erro orientativo
baixar_solos(variavel = "solo_estoque_carbono")  # aviso com a rota
baixar_solos(variavel = "solo_estoque_carbono", nao_tabular = "erro")
```

| Tema | Como acessar (rotas oficiais) |
|:---|:---|
| Solo | Assets GEE `users/taciaraz/mapbiomas_soil_access_data:...` (estoque de carbono, granulometria, textura, pedregosidade); repositório SoilData do MapBiomas Solo |
| Carbono | MapBiomas Carbono (beta): assets GEE / GeoTIFF; repositório CarbonData |
| Atmosfera | Assets GEE do MapBiomas Atmosfera (Coleção 2); para série diária municipal use `climateR` (temperatura, precipitação) e `sisamR` (qualidade do ar) |
| Risco climático | Assets GEE do MapBiomas Risco Climático (Coleção 1, BETA) |
| Água (frequência, permanência, tempo desde a última água) | Assets GEE do MapBiomas Água (Coleção 5) |
| Degradação (fragmentação, borda, corte seletivo) | Produtos BETA do MapBiomas Degradação (raster) |

Se o download automático estiver bloqueado (firewall, TLS, ou o MapBiomas
ter republicado o arquivo), use `arquivos =`:

```r
baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
             arquivos = "~/Downloads/MAPBIOMAS_BRAZIL-COL.11-BIOME_STATE_MUNICIPALITY.xlsx")
```

---

## Cache local e atualização

```r
diretorio_cache_solos()      # tools::R_user_dir("solosR", which = "cache")
info_base_solos()            # o que já está no cache
ultima_atualizacao_solos()   # data da última atualização
atualizar_base_solos()       # baixa tudo que falta (todas as variáveis tabulares)
limpar_cache_solos()         # apaga o cache
```

Cada coleção nova do MapBiomas ganha uma URL nova. Se `baixar_solos()`
reclamar que a URL caiu, rode `verificar_fontes_solos()`, confira
<https://brasil.mapbiomas.org/downloads/estatisticas/> e atualize
`R/catalogo.R` (veja `data-raw/atualizar_catalogo.R`).

---

## Estrutura do repositório

```
solosR/
├── DESCRIPTION            # metadados e dependências
├── NAMESPACE              # gerado pelo roxygen2
├── NEWS.md
├── README.md
├── _pkgdown.yml           # site de documentação
├── R/
│   ├── solosR-package.R   # documentação do pacote
│   ├── condicoes.R        # erro()/aviso()/info() com cli
│   ├── normalizar.R       # código IBGE, UF, ano, classes
│   ├── catalogo.R         # temas, variáveis, status, fontes e URLs
│   ├── fontes.R           # download (httr2, Google Drive, zip), verificar_fontes_solos()
│   ├── ler_tabelas.R      # leitura xlsx e padronização (esquema canônico)
│   ├── area_municipal.R   # geobr + EPSG:5880 -> area_total_ha
│   ├── percentual.R       # calcular_percentual_municipal()
│   ├── baixar_solos.R     # baixar_solos(), listar_*(), cache info
│   ├── cache.R            # índice e histórico (CSV)
│   ├── cache_dir.R        # diretorio_cache_solos(), limpar_cache_solos()
│   └── zzz.R              # opções
├── data/
│   └── legenda_cobertura_col11.rda   # legenda oficial + nota de saúde
├── data-raw/              # scripts que geram data/ e auditam o catálogo
├── inst/extdata/          # recorte RJ 2015-2020 (exemplos e vinheta)
├── man/                   # Rd gerados + figures/logo.png (sticker)
├── tests/testthat/        # testes unitários (mocks de schema, percentuais)
└── vignettes/solosR.Rmd   # vinheta curta
```

---

## Atualizando o sticker

O sticker (`man/figures/logo.png`) é um hexágono de 512 × 512 px com fundo
transparente, gerado a partir da imagem original
`Gemini_Generated_Image_7f4dfb8e6920c349.png`. Para trocar:

1. Salve a nova imagem com fundo transparente (PNG) fora do pacote.
2. Recorte o hexágono, remova o ruído do fundo e redimensione para
   512 × 512 px:

   ```r
   # no R (pacote png) ou em qualquer editor de imagem
   png::readPNG("novo_sticker.png")
   ```
3. Sobrescreva `man/figures/logo.png` (mesmo nome; o README usa caminho
   relativo `<img src="man/figures/logo.png" align="right" width="180">`,
   que funciona no GitHub e no pkgdown).
4. Se quiser outro nome, atualize o `src` do README e `_pkgdown.yml`.
5. Faça commit de `man/figures/logo.png` (o `inst/` não é necessário).

---

## Como citar

```r
citation("solosR")
```

Cite também o MapBiomas: Souza et al. (2020), *Reconstructing Three Decades
of Land Use and Land Cover Changes in Brazilian Biomes with Landsat Archive
and Earth Engine*, Remote Sensing 12(17):2735,
<https://doi.org/10.3390/rs12172735>.
