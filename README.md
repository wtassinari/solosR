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

O **`solosR`** é um pacote em R que baixa, organiza e calcula o **percentual da área de cada município brasileiro** coberto por cada tipo de uso e cobertura da terra do **MapBiomas** — como floresta, pastagem, soja, área urbanizada, água e área queimada. O resultado é uma tabela por município e ano, pronta para entrar em **estudos ecológicos de saúde** como variável contextual do território.

### O que ele faz na prática

* **Baixa e padroniza** dados oficiais do MapBiomas sem exigir etapas manuais de pré-processamento.
* **Calcula proporções municipais**, facilitando comparações entre cidades de tamanhos muito diferentes.
* **Usa cache local**, evitando novos downloads a cada execução.
* **Mantém rastreabilidade (sem simulação):** os valores devolvidos refletem o que o MapBiomas publica.

### Filosofia de uso

Assim como o `queimadasR` (https://github.com/wtassinari/queimadasR), o pacote prioriza:
* Funções diretas e poucos argumentos;
* Fluxo reprodutível para análises ambientais e epidemiológicas.

---

## Instalação

```r
# install.packages("remotes")
remotes::install_github("wtassinari/solosR")

```

O `remotes` (ou `pak::pkg_install("wtassinari/solosR")`) baixa o código do
GitHub e compila/instala o pacote com as dependências. No Windows e no
macOS o `geobr`, o `sf` e o `readxl` vêm como binários prontos; no Linux,
instale antes as bibliotecas de GDAL, GEOS e PROJ:

```bash
# Debian/Ubuntu
sudo apt-get install libgdal-dev libgeos-dev libproj-dev libudunits2-dev
```

Se aparecer erro de certificado ou de proxy, veja a seção
[Se o download automático estiver bloqueado](#variáveis-que-não-têm-tabela-municipal).

O pacote depende de `geobr` (malha municipal do IBGE), `sf`, `httr2`,
`readxl`, `cli`, `rlang` e `tibble`. `arrow` é opcional (para salvar em
Parquet).


---

## Para quem vem da saúde: o que é o MapBiomas e por que isso importa

O MapBiomas classifica, **todo ano desde 1985**, o uso e a cobertura da terra no Brasil a partir de imagens de satélite (Landsat, ~30 m de resolução). Na prática, funciona como um mapa anual do que existe no território — cada pixel (30 × 30 m) recebe uma classe, como floresta, vegetação campestre, pastagem, lavouras, mineração, água ou área urbanizada.

Em epidemiologia e saúde coletiva, essas classes ajudam a descrever a **exposição ambiental e contextual** da população:

| Tipo de exposição / cenário territorial | Variável / recorte no `solosR` | Tema / Status |
| :--- | :--- | :--- |
| **Exposição agrícola e a agrotóxicos** | `%` de `Farming` (`Pasture`, `Soybean`, `Sugar cane`, `irrigacao`, `agricultura_segunda_safra`) | Cobertura e uso (`estavel`) |
| **Contato com bordas de floresta e transição** | `% Forest`, `desmatamento`, `vegetacao_secundaria`, `% Mosaic of Uses` | Cobertura e uso (`estavel`) |
| **Ambientes alagados e dinâmica hídrica** | `% Wetland`, `superficie_agua`, `agua_frequencia` *(raster externo)* | Água / cobertura (`estavel` + externo) |
| **Fumaça, cicatrizes e severidade do fogo** | `area_queimada_mensal`, `area_queimada_cobertura`, `fogo_severidade` | Fogo (`estavel`) |
| **Urbanização e adensamento** | `% Urban Area` (`cobertura_30m`), `areas_urbanizadas` *(raster externo)* | Cobertura e uso (`estavel` + externo) |
| **Mineração e garimpo** | `mineracao` (substância, atividade e superfície), `% Mining` | Cobertura e uso (`estavel`) |
| **Suscetibilidade e risco climático** | `risco_deslizamentos`, `risco_inundacoes`, `risco_seguranca_hidrica` *(BETA)* | Risco climático (`BETA`) |
| **Exposição atmosférica complementar** | `atmosfera_qualidade_ar`, `atmosfera_temperatura`, `atmosfera_precipitacao` *(externo)* | Atmosfera (externo / GEE) |

As tabelas municipais do `solosR` reúnem a área da classe em hectares (`area_ha` / `valor_ha`), a área total do município (`area_total_ha`, malha do IBGE em EPSG:5880) e o percentual municipal (`pct_area_municipio`). Trabalhar com **percentuais** evita o viés do tamanho territorial e permite comparar municípios pequenos e grandes na mesma escala.

> **Nota de manutenção:** confirme se `baixar_solos()` já entrega `pct_area_municipio` diretamente na versão atual do pacote ou se essa coluna ainda depende de `calcular_percentual_municipal()`.

## Quick start

```r
library(dplyr)
library(solosR)

# 1. Cobertura da terra (30 m, 2020) para todos os municípios do RJ
#    Na primeira execução, baixa o arquivo oficial e salva no cache local.
cob_rj <- baixar_solos(
  variavel = "cobertura_30m",
  uf = "RJ",
  ano = 2020
)

# 2. Recortes temáticos com as colunas principais
#    Nota: em `cob_rj`, os nomes de colunas e o cálculo de percentual
#    podem depender de `calcular_percentual_municipal()` conforme a versão.
colunas_base <- c("municipio", "classe_pt", "area_ha", "area_total_ha", "pct_area_municipio")

cob_rj_floresta <- cob_rj |>
  filter(classe_pt == "Formação Florestal") |>
  select(all_of(colunas_base))

cob_rj_urbana <- cob_rj |>
  filter(classe_pt == "Área Urbanizada") |>
  select(all_of(colunas_base))

# 3. Recorte pontual: 3 municípios do RJ (aceita nome ou código IBGE de 7 dígitos)
#    Usa outro nome de objeto para não sobrescrever `cob_rj`.
cob_rj_3mun <- baixar_solos(
  variavel = "cobertura_30m",
  uf = "RJ",
  ano = 2020,
  municipio = c("Paraty", "Angra dos Reis", "3304557")
)
```

## De onde vêm os dados (procedência)

<p align="center">
  <img src="man/figures/figura1.png" width="550" alt="Figura 1" />
</p>

> **Nota metodológica:** em municípios costeiros, a soma das classes pode divergir levemente da área total do IBGE (por exemplo, acima de 2%) devido às diferenças entre a máscara do MapBiomas e a malha municipal.

### 1. As imagens de satélite
O MapBiomas utiliza a série histórica do **Landsat** (satélites Landsat 5, 7, 8 e 9, NASA/USGS, pixels de 30 × 30 m, com mais de 40 anos de cobertura) e, para produtos de maior detalhe espacial (10 m), o **Sentinel-2** (ESA). Na prática, cada pixel municipal ganha uma trajetória anual de uso e cobertura da terra.

### 2. A classificação (MapBiomas)
Coordenado pelo **MapBiomas Brasil** (<https://brasil.mapbiomas.org/>), o projeto reúne uma rede de universidades, ONGs e empresas de tecnologia. Com **Google Earth Engine**, algoritmos de aprendizado de máquina e revisão de especialistas por bioma, a rede atribui uma classe anual a cada pixel desde 1985 (referência: **Coleção 11**). Para entender os critérios de transição — como quando uma pastagem passa a *Mosaico de usos* —, consulte o *Código do MapBiomas* no site.

### 3. As tabelas de estatísticas
Para biomas, estados e municípios, o MapBiomas publica planilhas oficiais com a área em hectares por classe e ano em <https://brasil.mapbiomas.org/downloads/estatisticas/>. A função `baixar_solos()` baixa e padroniza esses arquivos; o `solosR` **não recalcula** áreas a partir de rasters, devolvendo os valores publicados na origem.

### 4. A área do município (denominador)
O denominador dos percentuais vem da malha municipal oficial do **IBGE**, obtida via [**geobr**](https://github.com/ipeaGDS/geobr) (IPEA) e reprojetada para **EPSG:5880** (Albers *equal-area* para o Brasil). Essa projeção preserva áreas (com pequenas distorções de forma ou distância), o que é adequado para proporções territoriais.

### 5. O que o `solosR` acrescenta
O pacote padroniza nomes e códigos (código IBGE de 7 dígitos, UF, ano e classes), cruza a área da classe com a área municipal e executa uma **auditoria**: quando a soma das classes diverge da malha do IBGE além da tolerância, o registro recebe `auditoria = "divergente"`[cite: 3]. Isso ocorre sobretudo em municípios costeiros (diferença entre máscara do MapBiomas e linha de costa do IBGE) e em áreas com fusão ou criação de municípios.

### Relação com o `datazoom.amazonia`
O [**datazoom.amazonia**](https://github.com/datazoompuc/datazoom.amazonia), do projeto [Data Zoom](https://datazoom.com.br/amazonia/en/) (PUC-Rio, FGV e parceiros), reúne dados da Amazônia Legal (desmatamento, uso da terra, emissões, agropecuária, mineração etc.) a partir de fontes como INPE, MapBiomas e IBGE[cite: 3]. Para cobertura do solo, sua função `load_mapbiomas()` retorna estatísticas em formato longo (`municipality`, `state`, `year`, `class_level_1` a `class_level_4`, `value`); o `solosR` complementa esse ecossistema com foco nacional, nomes/rótulos em português, cálculo de percentual em `EPSG:5880`, auditoria territorial e rotas explícitas para o que não é tabular[cite: 3].

> **Alternativa de acesso:** se o download direto pelo site do MapBiomas estiver bloqueado (por firewall, TLS ou mudança de URL), o `datazoom.amazonia` é uma boa rota para obter a mesma base tabular e repassá-la para `calcular_percentual_municipal()`.


---


## Como o MapBiomas classifica o solo

O MapBiomas organiza as classes em uma **hierarquia de 5 níveis**. Quanto
maior o número do nível, mais detalhada a classe:

<p align="center">
  <img src="man/figures/figura2.png" width="900" alt="Figura 2" />
</p>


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

**Como ler a hierarquia.** A classe `Soja` (código `39` na tabela oficial) aparece encadeada nos níveis hierárquicos do MapBiomas — por exemplo, `3. Farming` (nível 1) → `3.2. Agriculture` (nível 2) → `3.2.1. Temporary Crop` (nível 3) → `3.2.1.1. Soybean` (nível 4). Ao agregar por `class_level_1 == "Farming"`, você obtém a **área agropecuária total** (pastagem, lavouras, silvicultura e mosaico de usos); já filtrar `class_level_1 == "Forest"` reúne as florestas nativas **sem** a silvicultura (que fica em `Farming`).

**Dica de saúde.** `Mosaic of Uses` (mosaico de usos) e `Pasture` (inclui pasto natural e plantado) costumam ser as classes mais difíceis de interpretar em estudos ecológicos — em municípios com agricultura familiar, grande parte do território pode cair em `Mosaic of Uses`[cite: 3]. Se o foco for exposição agrícola, avalie usar o **nível 1** (`Farming`, visão ampla) ou recortar **nível 2 / culturas específicas** (`Agriculture`, `Soybean`, `Sugar cane`) conforme a hipótese.

**Onde ver isso no R.** Cada linha da saída traz as colunas de nomes (`class_level_0` a `class_level_4`) e códigos (`cod_class_level_0` a `cod_class_level_4`), além da legenda em português[cite: 3]. Rode `listar_classes_solos()` para consultar a tabela completa e as notas de uso em saúde.

---

## Tabela de combinações das classes de uso e cobertura (Coleção 11)

A tabela abaixo lista **todas as combinações de classes** presentes nos dados municipais da Coleção 11 do MapBiomas (30 m; fonte: aba `COVERAGE_11` da tabela oficial *"Biomas, Estados e Municípios"*). `"—"` indica que o nível repete a classe final, e o código corresponde a `classe_id` no arquivo original e na saída do `solosR`[cite: 3].

| Código | Nível 1 (grupo) | Nível 2 | Nível 3 | Nível 4 (classe) | Nome em português | Como costuma ser usado em saúde |
|:---:|:---|:---|:---|:---|:---|:---|
| 0 | — | — | — | **Not Observed** | Não observado | Fora da máscara de observação (ex.: oceano aberto, nuvens); não entra como presença de uso. |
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
| 25 | Non vegetated area | — | — | **Other non Vegetated Areas** | Outras Áreas não Vegetadas | Outras áreas não vegetadas (solo exposto, rocha). |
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

> **Observação:** as classes marcadas como `(beta)` são publicadas pelo MapBiomas em caráter preliminar. A classe `0` (*Não observado*) representa áreas fora da máscara de observação (como oceano aberto ou trechos encobertos por nuvens).


### Como as classes aparecem nos outros temas

Os temas complementares do **solosR** não seguem a mesma árvore hierárquica da cobertura de 30 m (`cobertura_30m`). Em vez disso, o pacote padroniza colunas específicas por tema para facilitar filtros e agregações:

| Tema / variável | Colunas de classe na saída | Exemplo de valor | O que observar em análises |
| :--- | :--- | :--- | :--- |
| **Desmatamento, vegetação secundária** | `classe_transicao` + `class_level_0..4` | `classe_transicao = "Perda de Veg. Primária"`, `class_level_1 = "Forest"` | Separa transição/dinâmica da classe base de origem |
| **Mineração** | `classe` (substância), `class_level_1` (atividade), `class_level_2` (superfície) | `classe = "Sem Substância"`, `class_level_1 = "Garimpo"`, `class_level_2 = "Solo exposto"` | Útil para distinguir garimpo, mineração industrial e feições associadas |
| **Irrigação** | `classe_irrigacao`, `classe_agricultura` | `classe_irrigacao = "Center Pivot Irrigation"`, `classe_agricultura = "Soybean"` | Cruza o sistema hídrico/técnico com a cultura associada |
| **Agricultura 2ª safra** | `classe_segunda_safra` | `"Milho de segunda safra"` | Captura intensificação temporal dentro do mesmo ano agrícola |
| **Frequência de cultivos** | `classe` | `"1 ciclo"`, `"2 ciclos"` | Resume o número de safras/ciclos no recorte |
| **Fogo, água** | `classe` (classe da cobertura queimada / tipo de água) | `"Formação Florestal"`, `"Pastagem"`, `"Água"` | Indica o alvo atingido pelo fogo ou a categoria hídrica |

> **Dica de uso:** antes de encadear `filter()` ou `calcular_percentual_municipal()` em temas fora de `cobertura_30m`, rode `names()` ou `dplyr::glimpse()` no objeto retornado para confirmar quais colunas de classe estão preenchidas naquela variável.


### 1. Listando os `temas`, `variaveis` e `classes` de uso de solo

```r
# 1. Listagem geral: lista os 8 eixos do MapBiomas e o que o solosR faz com cada um
#    (apenas cobertura e uso, fogo e água têm tabela municipal oficial para baixar)
listar_temas_solos()

# 2. Catálogo detalhado: mostra status ("estavel", "raster_externo", "beta"),
#    anos disponíveis, tipo de arquivo e rota de acesso de cada variável
listar_variaveis_solos()

# 3. Dicionário de classes: legenda da Coleção 11 em português, com códigos
#    e observações práticas para interpretação em saúde
listar_classes_solos()

# 4. Cache local: veja onde os arquivos ficam salvos e o que já foi baixado
diretorio_cache_solos()
info_base_solos()

# 5. Exemplo de transparência (sem download falso): variáveis fora de tabela
#    municipal retornam aviso/orientação com a rota oficial (GEE / SoilData)
listar_variaveis_solos(tema = "solo")
baixar_solos(variavel = "solo_estoque_carbono")
```

### 2. Cobertura Florestal (RJ, 2020)

```r
library(solosR)
library(dplyr)

# 1. Cobertura 30 m do RJ em 2020 (detalhamento completo)
cobertura_rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020)

# 2. Calcula percentual municipal agregado no nível 1
#    (Forest, Farming, Herbaceous and Shrubby Vegetation, Non vegetated area, Water)
pct_rj <- calcular_percentual_municipal(cobertura_rj, uf = "RJ", nivel = 1)


# 3. Mesmo recorte agregado no nível 1 (confira se `nivel = 1` é aceito na sua versão)
cobertura_rj_nivel1 <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020, nivel = 1)

# 4. Filtra "Farming" e mantém colunas principais
cobertura_rj_nivel1_farming <- cobertura_rj_nivel1 |>
  filter(classe == "Farming") |>
  select(municipio, classe, valor_ha, area_total_ha, pct_area_municipio)
```

### 3. Série temporal multi-ano + gráfico (`ggplot2`)
Acompanha a evolução de **Agropecuária (`Farming`)** vs. **Floresta (`Forest`)** entre 2015 e 2020 nos municípios do RJ.

```r
library(solosR)
library(dplyr)
library(ggplot2)

# 1. Baixa a série 2015-2020 para o RJ
serie_rj <- baixar_solos(
  variavel = "cobertura_30m",
  uf = "RJ",
  periodo = c(2015, 2020)
)

# 2. Calcula percentuais anuais por grupo (nível 1)
serie_pct <- calcular_percentual_municipal(serie_rj, uf = "RJ", nivel = 1)

# 3. Média municipal anual de Forest e Farming
resumo_anual <- serie_pct |>
  filter(class_level_1 %in% c("Forest", "Farming")) |>
  group_by(ano, class_level_1) |>
  summarise(
    pct_medio = mean(pct_area_municipio, na.rm = TRUE),
    .groups = "drop"
  )

# 4. Gráfico simples de tendência
ggplot(resumo_anual, aes(x = ano, y = pct_medio, color = class_level_1)) +
  geom_line(linewidth = 1) +
  geom_point(size = 2) +
  labs(
    title = "Evolução média da cobertura do solo nos municípios do RJ (2015–2020)",
    x = "Ano",
    y = "Percentual médio do município (%)",
    color = "Grupo (Nível 1)"
  ) +
  theme_minimal()
```

### 4. Combinando outros temas (Fogo, Desmatamento e Água)
Mostra como consultar variáveis tabulares fora da cobertura de 30 m e como lidar de forma explícita com variáveis não tabulares (`raster_externo`).

```r
# Área queimada anual por classe de cobertura (MapBiomas Fogo)
queimada_am <- baixar_solos(
  variavel = "area_queimada_cobertura",
  uf = "AM",
  ano = 2023
)
calcular_percentual_municipal(queimada_am, uf = "AM", nivel = 4)

# Desmatamento (perda de vegetação nativa) em um recorte de 2 anos
desmat_am <- baixar_solos(
  variavel = "desmatamento",
  uf = "AM",
  periodo = c(2015, 2025)
)

# Superfície de água
agua_am <- baixar_solos(
  variavel = "superficie_agua",
  uf = "AM",
  ano = 2020
)

# Exemplo de variável sem tabela municipal (status = "raster_externo")
# Em vez de falhar silenciosamente, o pacote informa a rota oficial (GEE/SoilData)
listar_variaveis_solos(tema = "solo")
baixar_solos(variavel = "solo_estoque_carbono")
```

---

### 3. Série temporal multi-ano + gráfico (`ggplot2`)
Acompanha a evolução de **Agropecuária (`Farming`)** vs. **Floresta (`Forest`)** entre 2015 e 2020 nos municípios do RJ.

```r
library(solosR)
library(dplyr)
library(ggplot2)

# 1. Baixa a série 2015-2020 para o RJ
serie_rj <- baixar_solos(
  variavel = "cobertura_30m",
  uf = "RJ",
  periodo = c(2015, 2020)
)

# 2. Calcula percentuais anuais por grupo (nível 1)
serie_pct <- calcular_percentual_municipal(serie_rj, uf = "RJ", nivel = 1)

# 3. Média municipal anual de Forest e Farming
resumo_anual <- serie_pct |>
  filter(class_level_1 %in% c("Forest", "Farming")) |>
  group_by(ano, class_level_1) |>
  summarise(
    pct_medio = mean(pct_area_municipio, na.rm = TRUE),
    .groups = "drop"
  )

# 4. Gráfico simples de tendência
ggplot(resumo_anual, aes(x = ano, y = pct_medio, color = class_level_1)) +
  geom_line(linewidth = 1) +
  geom_point(size = 2) +
  labs(
    title = "Evolução média da cobertura do solo nos municípios do RJ (2015–2020)",
    x = "Ano",
    y = "Percentual médio do município (%)",
    color = "Grupo (Nível 1)"
  ) +
  theme_minimal()
```

---

### 4. Combinando outros temas (Fogo, Desmatamento e Água)
Mostra como consultar variáveis tabulares fora da cobertura de 30 m e como lidar de forma explícita com variáveis não tabulares (`raster_externo`).

```r
library(solosR)

# Área queimada anual por classe de cobertura (MapBiomas Fogo)
queimada_rj <- baixar_solos(
  variavel = "area_queimada_cobertura",
  uf = "RJ",
  ano = 2023
)
calcular_percentual_municipal(queimada_rj, uf = "RJ", nivel = 4)

# Desmatamento (perda de vegetação nativa) em um recorte de 2 anos
desmat_rj <- baixar_solos(
  variavel = "desmatamento",
  uf = "RJ",
  periodo = c(2019, 2020)
)

# Superfície de água
agua_rj <- baixar_solos(
  variavel = "superficie_agua",
  uf = "RJ",
  ano = 2020
)

```


---

## O que dá para baixar (e o que não dá) - PArei !!!!!!!!!!!!!!!!!!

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

`baixar_solos()` faz os passos abaixo sozinha (última etapa do `verbose`,
"somando a área total do município"). Use `calcular_percentual_municipal()`
quando quiser uma linha por classe agregada em nível hierárquico, a
auditoria da soma ou `pct_dentro_tema`.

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

## Exemplos reprodutíveis

Todos os exemplos abaixo rodam com os dados reais do MapBiomas. Na
primeira execução o arquivo oficial é baixado (78 MB para a cobertura 30 m)
e fica no cache; as próximas chamadas levam segundos.

Tempo típico medido (RJ, 4 tabelas do Fogo 5.1, 2 municípios, cache vazio):
cerca de **1,5 min** para baixar e padronizar tudo e **0,4 s** na segunda
chamada, graças a três otimizações:

* **Download em paralelo:** quando você pede várias variáveis de uma vez,
  os arquivos oficiais são baixados ao mesmo tempo (libcurl, até 4
  conexões).
* **Pré-recorte antes da expansão:** a tabela do MapBiomas vem em formato
  largo (uma coluna por ano, 1985–2025). O pacote filtra os municípios da
  UF/nome/código pedidos **antes** de transformar em formato longo. Um
  recorte do RJ passa de 5.570 para 92 municípios; a padronização cai de
  ~100 s para poucos segundos.
* **Cache por recorte:** a tabela padronizada fica em
  `~/.cache/R/solosR/planilhas/<variável>/recortes/<hash>.rds`, separada por
  UF e municípios, para nunca servir dado de uma UF para outra.

### Rio de Janeiro, 2020 (estado completo)

```r
library(solosR)

# 1. Baixa a cobertura 30 m (Coleção 11) do RJ em 2020.
#    Na primeira vez baixa o arquivo oficial (78 MB) e guarda no cache.
cobertura_rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020)

# 2. Percentual do município por grupo (nível 1):
#    Forest, Herbaceous and Shrubby Vegetation, Farming,
#    Non vegetated area, Water
pct <- calcular_percentual_municipal(cobertura_rj, uf = "RJ", nivel = 1)
# `nivel = 1` filtra as classes até o grupo; a tabela continua com uma linha
# por classe (Urban Area, Mining, Soja...). Para somar um grupo inteiro:
aggregate(area_ha ~ municipio + class_level_1, data = pct, FUN = sum, na.rm = TRUE)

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

#### Por que a tabela do RJ em 2020 tem 1.093 linhas e não 92?

Porque o MapBiomas **não tem uma linha por município**: tem **uma linha por
município e por classe de uso e cobertura**. A classificação é uma árvore de
até quatro níveis (`class_level_1` a `class_level_4`), por exemplo

> Farming > Agriculture > Temporary Crop > 19. Soybean

e cada combinação que aparece num município vira uma linha, com a área em
hectares (`valor_ha`). Nem toda classe existe em todo município: no RJ as
92 cidades têm entre 6 e 18 classes. Somando, dá 1.093 linhas. As linhas
não são cópias: o `cod_municipio` se repete, mas a `classe` muda em cada
linha, e a soma das classes do município é a área do município.

Para a saúde, isso é ótimo para detalhar (soja, pasto, mineração,
floresta...), mas atrapalha quando a pergunta é simples, como "qual a área
total e qual o percentual coberto do município?". Para isso existe
`resumir_solos()`, que **soma as classes e devolve uma linha por
município**:

```r
r <- resumir_solos(cobertura_rj)   # 92 linhas (1 por município), ano 2020
head(r[, c("municipio", "area_total_ha", "area_classes_ha", "pct_area_classes")])
# useR = FALSE
```

| Município | Área total (ha) | Área coberta 30 m (ha) | % do município coberto | Fora da máscara (ha) | Nº de classes | Auditoria |
|:---|---:|---:|---:|---:|---:|:---|
| Armação dos Búzios | 7.268,8 | 6.963,4 | 95,80 | 305,4 | 10 | divergente |
| Niterói | 13.587,2 | 13.172,8 | 96,95 | 414,4 | 12 | divergente |
| Arraial do Cabo | 15.554,7 | 15.105,5 | 97,11 | 449,2 | 10 | divergente |
| Rio das Ostras | 23.293,4 | 22.747,2 | 97,66 | 546,2 | 14 | divergente |
| Paraty | 93.433,3 | 92.265,7 | 98,75 | 1.167,6 | 14 (de 15) | ok |
| Rio de Janeiro | 121.782,6 | 119.593,5 | 98,20 | 2.189,1 | 16 (de 16) | ok |
| **RJ (soma dos 92)** | **4.449.453** | **4.372.057** | **98,26** | **77.395** | – | 80 ok / 12 divergente |

Como ler a tabela:

| Coluna | O que é |
|:---|:---|
| `area_total_ha` | Área do município na malha do IBGE (`geobr`, EPSG:5880) |
| `area_classes_ha` | Soma de todas as classes da tabela = área que o MapBiomas **mapeou** no município |
| `pct_area_classes` | `100 * area_classes_ha / area_total_ha` |
| `area_restante_ha` / `pct_area_restante` | O que não está na tabela (a máscara do MapBiomas exclui oceanos e a faixa de costa difere da malha do IBGE); `NA` se a soma passar da área do município |
| `n_classes` / `n_classes_total` | Classes com área > 0 / todas as classes listadas |
| `auditoria` | `"ok"` se o percentual coberto fica a até `tolerancia` (2%) de 100% |

#### Juntando as classes direto no `baixar_solos()`: `nivel =`

Se você quer a tabela já somada (sem chamar outra função), use o argumento
`nivel` em `baixar_solos()`. Ele escolhe em qual nível da hierarquia do
MapBiomas a soma é feita (`class_level_0` a `class_level_4`), ou `"total"`
para somar tudo:

```r
# uma linha por município: 92 linhas
rj_tot <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                       nivel = "total")

# uma linha por município e grupo (Forest, Farming, Water...): 459 linhas
rj_g1 <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                      nivel = 1)

# uma linha por município e classe detalhada (comportamento padrão)
rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020)
# useR = FALSE


## Testar !!!!!!!!

teste <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020, nivel = 1) 

teste2 <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020, nivel = 1)  |>
  filter(classe == "Farming") |>
  select(municipio, classe, valor_ha, area_total_ha, pct_area_municipio)

desmatamento <- baixar_solos(variavel = "desmatamento", uf = "RJ", ano = 2020, nivel = 2) 

desmatamento2 <- baixar_solos(variavel = "desmatamento", uf = "RJ", ano = 2020, nivel = 1) |>
  filter(classe == "Forest") |>
  select(municipio, classe, valor_ha, area_total_ha, pct_area_municipio)

desmatamento0 <- baixar_solos(variavel = "desmatamento", uf = "RJ", ano = 2020) 

desmatamento8 <- baixar_solos(variavel = "desmatamento", uf = "RJ", ano = 2020) |>
  filter(classe_transicao == "Perda de Veg. Primária") |>
  select(municipio, classe, valor_ha, area_total_ha, pct_area_municipio)
```

| `nivel` | Coluna usada | Linhas no RJ 2020 | O que é |
|:---|:---|---:|:---|
| `NULL` (padrão) | `class_level_4` | 1.093 | Classe mais fina (Formação Florestal, Pastagem, Soja...) |
| `4` | `class_level_4` | 1.093 | Igual ao padrão |
| `3` | `class_level_3` | 1.056 | |
| `2` | `class_level_2` | 1.051 | Formação Florestal, Pastagem, Agricultura... |
| `1` | `class_level_1` | 459 | Forest, Herbaceous and Shrubby Vegetation, Farming, Non vegetated area, Water |
| `0` | `class_level_0` | 275 | Natural, Antropic, Natural/Antropic |
| `"total"` | – | **92** | Todas as classes somadas (`classe = "Total"`) |

Cada linha volta com `valor_ha` (soma das classes mais finas do grupo),
`n_classes` (quantas classes foram somadas), e, com `percentual = TRUE`,
`area_total_ha` e `pct_area_municipio`. A soma total é a mesma em qualquer
nível (4.372.057 ha no RJ). Para um município só, por exemplo:

```r
baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
             municipio = "Paraty", nivel = 1)[, c("classe", "valor_ha",
                                                  "area_total_ha", "pct_area_municipio")]
# useR = FALSE
```

| classe | valor_ha | area_total_ha | pct_area_municipio |
|:---|---:|---:|---:|
| Farming | 6.323,2 | 93.433,3 | 6,8 |
| Forest | 83.904,7 | 93.433,3 | 89,8 |
| Herbaceous and Shrubby Vegetation | 922,3 | 93.433,3 | 1,0 |
| Non vegetated area | 689,2 | 93.433,3 | 0,7 |
| Water | 426,3 | 93.433,3 | 0,5 |

Variáveis sem hierarquia (fogo, por exemplo) geram o aviso
`solosR_nivel_vazio` e voltam sem agregar.

#### Somar qualquer recorte por município: `agregar_solos_mun()`

Quando você filtra parte das classes (só mineração industrial, só
floresta...), a tabela ainda tem várias linhas por município.
`agregar_solos_mun()` soma essas linhas e devolve **uma linha por
município**, mantendo o primeiro valor não `NA` das outras colunas:

```r
library(dplyr)

rj |>                                   # cobertura 30 m do RJ em 2020
  filter(class_level_1 == "Farming") |> # só agropecuária
  agregar_solos_mun()
# useR = FALSE
```

| municipio | class_level_1 | area_ha | area_total_ha | pct_area_municipio |
|:---|:---|---:|---:|---:|
| Aperibé | Farming | 8.134,9 | 9.637,8 | 84,41 |
| Paraty | Farming | 6.323,2 | 93.565,4 | 6,76 |

O mesmo com mineração em Minas Gerais:

```r
mg_agg <- baixar_solos(variavel = "mineracao", uf = "MG", ano = 2020) |>
  filter(class_level_1 == "Industrial") |>
  agregar_solos_mun()
```

O que a função faz:

| Argumento | Padrão | O que faz |
|:---|:---|:---|
| `col_soma` | `"area_ha"` (ou `"valor_ha"`) | Coluna somada (`NA` conta como zero) |
| `drop_cols` | `"valor_ha"` | Descarta a coluna repetida (`area_ha` é igual a `valor_ha`) |
| `por` | `c("cod_municipio", "municipio")` | Chave da soma; acrescente `"ano"`, `"classe"`... para somar separado |
| `avisar` | `TRUE` | Avisa (`solosR_agregar_multivalor`) se alguma coluna mantida tem mais de um valor no município |
| `verbose` | `TRUE` | Mostra "1.093 -> 92 linhas"; `FALSE` silencia |

`pct_area_municipio` é **recalculado** com a soma (`100 * area_ha / area_total_ha`),
e não copiado da primeira linha, que seria o percentual de uma classe só.


Por isso a soma das classes dá 98,3% e não 100%: nos municípios
litorâneos a linha de costa do IBGE inclui água e ilhas que ficam fora da
máscara do MapBiomas. É esperado, e não significa dado faltando.

Atenção a um detalhe de malha: `resumir_solos()` usa, por padrão, a malha
do ano dos dados (2020 aqui), enquanto `baixar_solos()` usa a malha mais
recente do geobr. A área do Rio de Janeiro fica em 121.782,6 ha (malha
2020) ou 121.821,3 ha (malha atual), diferença de 0,03%. Para comparar
anos diferentes, passe `ano_malha =` em `resumir_solos()`.

O resumo também aceita os mesmos recortes e o multi-ano:

```r
# só Paraty, 2015 a 2020 (uma linha por ano)
resumir_solos(cobertura_rj, municipio = "Paraty", periodo = 2015:2020)
# useR = FALSE
```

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

### Fogo, desmatamento, água, mineração e outros estados

#### Roraima: como o estado mudou entre 2010 e 2020

```r
rr <- baixar_solos(variavel = "cobertura_30m", uf = "RR", periodo = c(2010, 2020))
rr_pct <- calcular_percentual_municipal(rr, uf = "RR", nivel = 1, ano_malha = 2020)

# área de cada grupo no estado (soma dos 15 municípios) e % do território
mun_rr <- unique(rr_pct[, c("ano", "cod_municipio", "area_total_ha")])
estado <- aggregate(area_ha ~ ano + class_level_1, data = rr_pct, FUN = sum, na.rm = TRUE)
estado <- merge(estado, aggregate(area_total_ha ~ ano, data = mun_rr, FUN = sum))
transform(estado, pct_area_estado = round(100 * area_ha / area_total_ha, 1))
```

Percentual do território de Roraima por grupo (15 municípios):

| ano | % Forest | % Herbaceous and Shrubby Vegetation | % Farming | % Non vegetated area | % Water |
|:---|:---|:---|:---|:---|:---|
| 2010 | 75,3 | 18,6 | 3,2 | 0,1 | 1,8 |
| 2020 | 74,5 | 18,3 | 4,6 | 0,1 | 1,5 |

#### São Paulo: onde ficam as lavouras

```r
sp <- baixar_solos(variavel = "cobertura_30m", uf = "SP", ano = 2020)
sp_pct <- calcular_percentual_municipal(sp, uf = "SP", nivel = 2)

# municípios com maior % de lavoura (Agriculture = soja, cana, café...)
subset(sp_pct, class_level_2 == "Agriculture") |>
  (function(d) d[order(-d$pct_area_municipio), c("municipio", "pct_area_municipio")])() |>
  head(5)
```

| Município | % de lavoura (nível 2: Agriculture) |
|:---|:---|
| Cruzália | 88,5 |
| Tarumã | 87,0 |
| Taquaral | 86,9 |
| Viradouro | 86,3 |
| Cândido Mota | 86,3 |

#### Minas Gerais: mineração em 2020

```r
mg <- baixar_solos(variavel = "mineracao", uf = "MG", ano = 2020)
mg_pct <- calcular_percentual_municipal(mg, uf = "MG", nivel = 1)

# municípios com maior área de mineração (Garimpo ou Industrial)
aggregate(area_ha ~ municipio + class_level_1, data = mg_pct, FUN = sum, na.rm = TRUE) |>
  (function(d) head(d[order(-d$area_ha), ], 5))()
```

| Município | Atividade | Área (ha) |
|:---|:---|:---|
| Ouro Preto | Industrial | 6.721,5 |
| Itabira | Industrial | 6.049,2 |
| Nova Lima | Industrial | 5.472,6 |
| Itabirito | Industrial | 4.411,5 |
| Congonhas | Industrial | 3.792,1 |

#### Rio de Janeiro: queimadas de 2015 a 2020

```r
# já vem com area_total_ha e pct_area_municipio
rj_q <- baixar_solos(variavel = "area_queimada_cobertura", uf = "RJ", periodo = 2015:2020)
rj_qp <- calcular_percentual_municipal(rj_q, uf = "RJ", nivel = 1)

# total queimado no estado por ano (soma das classes)
aggregate(area_ha ~ ano, data = rj_qp, FUN = sum, na.rm = TRUE)
# quanto disso foi em floresta
aggregate(area_ha ~ ano, data = rj_qp, FUN = sum, subset = class_level_1 == "Forest")
```

A área queimada vem separada pela cobertura que pegou fogo (a tabela do
Fogo 5.1 não tem os níveis `class_level_*`, só a coluna `classe`;
`calcular_percentual_municipal()` aceita os dois formatos); para o total do
estado, some as classes. O mesmo pixel pode queimar mais de uma vez no ano, então em municípios pequenos a soma pode passar de 100%. Resultado (91 municípios):

| Ano | Área queimada (ha) | Área do RJ (ha) | % do RJ |
|:---|:---|:---|:---|
| 2015 | 21.014,0 | 4.448.931,0 | 0,5 |
| 2016 | 23.165,3 | 4.448.931,0 | 0,5 |
| 2017 | 27.903,9 | 4.448.931,0 | 0,6 |
| 2018 | 7.116,3 | 4.448.931,0 | 0,2 |
| 2019 | 21.641,2 | 4.448.931,0 | 0,5 |
| 2020 | 21.407,3 | 4.448.931,0 | 0,5 |

#### Rio de Janeiro: perda de vegetação nativa (desmatamento)

```r
rj_d <- baixar_solos(variavel = "desmatamento", uf = "RJ", periodo = 2010:2020)
rj_dp <- calcular_percentual_municipal(rj_d, uf = "RJ", nivel = 1)

# total por ano e os municípios com maior perda em 2020
aggregate(area_ha ~ ano, data = rj_dp, FUN = sum, na.rm = TRUE)
subset(rj_dp, ano == 2020) |>
  (function(d) head(d[order(-d$area_ha), c("municipio", "area_ha", "pct_area_municipio")], 5))()
```

Total de vegetação nativa perdida no RJ (ha) por ano:

| Ano | Desmatamento (ha) |
|:---|:---|
| 2010 | 10.793 |
| 2011 | 8.086 |
| 2012 | 8.235 |
| 2013 | 7.352 |
| 2014 | 10.713 |
| 2015 | 27.063 |
| 2016 | 14.589 |
| 2017 | 11.626 |
| 2018 | 13.031 |
| 2019 | 10.041 |
| 2020 | 11.776 |

Maiores perdas municipais (todos os anos):

| Município | Ano | Desmatamento (ha) | % do município |
|:---|:---|:---|:---|
| Itaperuna | 2015 | 3.018,1 | 2,7 |
| Campos dos Goytacazes | 2015 | 2.286,6 | 0,6 |
| Campos dos Goytacazes | 2016 | 1.990,6 | 0,5 |
| Campos dos Goytacazes | 2010 | 1.918,7 | 0,5 |
| Campos dos Goytacazes | 2017 | 1.659,2 | 0,4 |

#### Rio de Janeiro: superfície de água (Coleção 5, 2010 a 2020)

```r
rj_w <- baixar_solos(variavel = "superficie_agua", uf = "RJ", periodo = c(2010, 2020))  # 2010 a 2020
rj_wp <- calcular_percentual_municipal(rj_w, uf = "RJ")
aggregate(area_ha ~ ano, data = rj_wp, FUN = sum, na.rm = TRUE)
```

| Ano | Superfície de água (ha) | Área do RJ (ha) | % do RJ |
|:---|:---|:---|:---|
| 2010 | 96.844,0 | 4.449.452,6 | 2,2 |
| 2011 | 94.889,3 | 4.449.452,6 | 2,1 |
| 2012 | 94.666,9 | 4.449.452,6 | 2,1 |
| 2013 | 91.904,4 | 4.449.452,6 | 2,1 |
| 2014 | 90.251,4 | 4.449.452,6 | 2,0 |
| 2015 | 87.435,0 | 4.449.452,6 | 2,0 |
| 2016 | 88.794,4 | 4.449.452,6 | 2,0 |
| 2017 | 87.686,2 | 4.449.452,6 | 2,0 |
| 2018 | 89.926,8 | 4.449.452,6 | 2,0 |
| 2019 | 90.217,8 | 4.449.452,6 | 2,0 |
| 2020 | 93.175,3 | 4.449.452,6 | 2,1 |

Municípios com maior proporção de água em 2020 (lagos, represas e reservatórios; o oceano fica fora da máscara):

| Município | Superfície de água 2020 (ha) | % do município |
|:---|:---|:---|
| Arraial do Cabo | 8.745,5 | 56,2 |
| Iguaba Grande | 1.143,7 | 22,0 |
| São Pedro da Aldeia | 5.674,5 | 16,8 |
| Quissamã | 8.149,4 | 11,1 |
| Araruama | 6.752,1 | 10,4 |

#### Um ou mais municípios, com área total e percentual prontos

```r
d <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", ano = 2020,
                  municipio = c("Paraty", "Angra dos Reis", "3304557"))
subset(d, classe_pt %in% c("Formação Florestal", "Pastagem", "Área Urbanizada"),
       select = c(municipio, classe_pt, area_ha, area_total_ha, pct_area_municipio))
```

| Município | Classe | Área da classe (ha) | Área total do município (ha) | % do município |
|:---|:---|---:|---:|---:|
| Angra dos Reis | Formação Florestal | 67.438,8 | 83.383,4 | 80,9 |
| Angra dos Reis | Pastagem | 1.947,7 | 83.383,4 | 2,3 |
| Angra dos Reis | Área Urbanizada | 2.378,9 | 83.383,4 | 2,9 |
| Paraty | Formação Florestal | 80.036,0 | 93.565,4 | 85,5 |
| Paraty | Pastagem | 2.291,7 | 93.565,4 | 2,4 |
| Paraty | Área Urbanizada | 651,9 | 93.565,4 | 0,7 |
| Rio de Janeiro | Formação Florestal | 25.720,7 | 121.821,3 | 21,1 |
| Rio de Janeiro | Pastagem | 7.544,6 | 121.821,3 | 6,2 |
| Rio de Janeiro | Área Urbanizada | 57.269,2 | 121.821,3 | 47,0 |

O recorte por município funciona assim:

| Argumento | Exemplo | O que aceita |
|:---|:---|:---|
| `municipio` | `c("Paraty", "Angra dos Reis")` | Um ou vários nomes, com ou sem acento e em qualquer caixa (`"PARATY"`, `"Angra dos Reis - RJ"`); código IBGE também vale |
| `cod_municipio` | `c("3304557", "3303807")` | Um ou vários códigos IBGE de 7 dígitos |
| `uf` | `"RJ"` | Filtra o estado; se ficar de fora, o município é buscado no Brasil inteiro |

* Com códigos e nomes juntos, vale a união (tudo o que foi pedido).
* Um nome parcial só é usado se for inequívoco (`"Cachoeiras"` ->
  Cachoeiras de Macacu). Ambíguo (`"Rio"`) gera aviso
  (`solosR_municipio_ambiguo`).
* Nome inexistente gera aviso `solosR_municipio_ausente` com a lista do que
  não foi encontrado.
* Os mesmos argumentos `municipio`/`cod_municipio` valem em
  `calcular_percentual_municipal()` e `calcular_percentual_grupo()`.
* Com `percentual = FALSE`, `baixar_solos()` devolve só `valor_ha` (sem a
  consulta à malha do IBGE).

O mesmo exemplo, com o verbose ligado (`verbose = TRUE`, padrão):

```
i Etapa 1/5: preparando o pedido: variável(is), anos, UF e municípios
i Ano(s): 2020-2020
i UF: RJ
i Municípios pedidos: 3 (Paraty, Angra dos Reis)
i Fonte(s) a processar: cobertura_30m
i Cache: /home/ubuntu/.cache/R/solosR (usar_cache = TRUE)
i Etapa 2/5 [cobertura_30m]: obtendo o arquivo oficial do MapBiomas (download ou cache)
i Baixando cobertura_30m_drive.bin (74,7 MB) de drive.google.com ...
i Download concluído: 74,7 MB em 31,4 s -> cobertura_30m_drive.bin
i Descompactando cobertura_30m_drive.bin -> MAPBIOMAS_BRAZIL-COL.11-BIOME_STATE_MUNICIPALITY.xlsx ...
i Etapa 3/5 [cobertura_30m]: lendo a aba "COVERAGE_11" e padronizando código, ano e classes
i Etapa 3/5 [cobertura_30m]: padronizado em 14,9 s: 44.813 linhas, 92 município(s), anos 1985-2025
i Etapa 4/5 [cobertura_30m]: aplicando o recorte: 44.813 -> 46 linhas, 3 município(s), ano(s) 2020-2020
i Etapa 5/5: somando a área total do município (IBGE/geobr, EPSG:5880) para calcular pct_area_municipio
i Pronto: 46 linhas, 3 município(s).
```

Na segunda chamada, a etapa 2/5 mostra a tabela que já está no cache do
recorte (`recorte_<hash>.rds`) e tudo leva menos de 1 segundo.


Com `verbose = FALSE`, `baixar_solos()`, `calcular_percentual_municipal()` e
`calcular_percentual_grupo()` ficam totalmente silenciosos (útil em
relatórios e scripts automáticos).


### Indicadores prontos: remanescente florestal e vegetação nativa

Um dos usos mais comuns em epidemiologia é o **percentual de remanescente
florestal** (e o de **vegetação nativa total**) do município.
`calcular_percentual_grupo()` soma sozinha as classes de cada grupo, para
qualquer município, UF e ano ou período:

```r
# cobertura do RJ, 2015 a 2020 (baixa o arquivo oficial na primeira vez)
rj <- baixar_solos(variavel = "cobertura_30m", uf = "RJ", periodo = c(2015, 2020))

grupos <- list(
  "Remanescente florestal" = "Forest",
  "Vegetacao nativa" = c("Forest", "Herbaceous and Shrubby Vegetation"),
  "Agropecuaria" = "Farming"
)
g <- calcular_percentual_grupo(rj, periodo = c(2015, 2020), grupos = grupos)

# ranking de 2020
g2020 <- subset(g, ano == 2020)
g2020[order(-g2020$pct_area_municipio), ][1:10, ]
```

Use `list()` (e não `c()`) quando o grupo tiver mais de uma classe. Também dá
para filtrar pelos nomes em português com `coluna = "classe_pt"`:

```r
calcular_percentual_grupo(rj, ano = 2020, coluna = "classe_pt",
                          grupos = list("Soja e cana" = c("Soja", "Cana-de-açúcar")))
```

| Indicador | Filtro (`class_level_1`) | O que entra |
|:---|:---|:---|
| Remanescente florestal | `"Forest"` | Formação Florestal, Formação Savânica, Mangue, Floresta Alagável, Savana Alagada, Restinga Arbórea e Restinga Herbácea/Arbustiva. **Não** entra Silvicultura (eucalipto, pinus), que fica em `"Farming"` |
| Vegetação nativa total | `"Forest"` + `"Herbaceous and Shrubby Vegetation"` | O anterior + Wetland, Formação Campestre, Formação Herbáceo-Arbustiva e Afloramento Rochoso |

> Em coleções antigas do MapBiomas (como a Coleção 6.0) o segundo grupo se
> chamava `"Non Forest Natural Formation"`; a lógica é a mesma.

Script pronto para rodar: `inst/exemplos/cobertura_RJ_solosR.R`
(`source(system.file("exemplos", "cobertura_RJ_solosR.R", package = "solosR"))`).

Municípios do RJ com maior remanescente florestal em 2020 (resultado real):

| Município | Remanescente florestal (ha) | % remanescente florestal | % vegetação nativa |
|:---|:---|:---|:---|
| Paraty | 83.904,7 | 89,80 | 90,79 |
| Angra dos Reis | 71.065,7 | 86,36 | 87,08 |
| Mangaratiba | 29.105,3 | 78,07 | 79,86 |
| Nova Friburgo | 64.589,3 | 67,89 | 69,50 |
| Engenheiro Paulo de Frontin | 8.890,1 | 62,94 | 64,35 |
| Cachoeiras de Macacu | 58.884,0 | 60,67 | 62,13 |
| Teresópolis | 45.620,0 | 58,04 | 62,27 |
| Petrópolis | 45.678,6 | 56,85 | 63,81 |
| Itatiaia | 13.215,1 | 54,31 | 62,11 |
| Rio Claro | 44.748,7 | 52,43 | 56,27 |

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

## Créditos e agradecimentos

O solosR não existiria sem o trabalho de outras pessoas e projetos. Se você
usar o pacote, cite também estas fontes:

| Projeto | Papel no solosR | Onde saber mais |
|:---|:---|:---|
| **MapBiomas** | Fonte de todas as variáveis de uso e cobertura, fogo, água, mineração etc. | <https://brasil.mapbiomas.org/>, Coleção 11 |
| **Data Zoom / `datazoom.amazonia`** | Referência de arquitetura e pipeline (tabela long, cache, leitura das estatísticas do MapBiomas); fonte alternativa (`load_mapbiomas()`) quando o download oficial está bloqueado | <https://github.com/datazoompuc/datazoom.amazonia>, <https://datazoom.com.br/amazonia/en/> |
| **geobr (IPEA)** | Malha municipal oficial do IBGE | <https://github.com/ipeaGDS/geobr> |
| **IBGE** | Malha municipal e códigos de município | <https://www.ibge.gov.br/geociencias/organizacao-do-territorio/malhas-territoriais.html> |
| **Google Earth Engine** | Plataforma em que o MapBiomas processa as imagens | <https://earthengine.google.com/> |
| **USGS / NASA (Landsat)** | Imagens de satélite de 30 m | <https://www.usgs.gov/landsat-missions> |
| **ESA (Sentinel-2)** | Imagens de 10 m para a coleção de 10 m | <https://www.copernicus.eu/> |
| **Proj.4 / GDAL / PROJ** | Sistema de coordenadas e EPSG:5880 | <https://epsg.io/5880> |

Os pacotes `desastresR`, `sisamR`, `queimadasR` e `climateR` do mesmo autor
inspiraram a estrutura (nomes em português, cache local, mensagens com
`cli`).

Se você usa o solosR em um artigo, uma citação sugerida (veja também
`citation("solosR")`):

> Tassinari, W. *solosR: percentuais municipais de uso e cobertura da terra
> do MapBiomas para o Brasil*. Pacote R, versão 0.1.1.
> https://github.com/wtassinari/solosR

e, obrigatoriamente, o MapBiomas:

> MapBiomas Brasil. *Coleção 11 da série anual de mapas de cobertura e uso de
> solo do Brasil*. https://brasil.mapbiomas.org (Souza et al., 2020,
> *Remote Sensing* 12(17):2735, https://doi.org/10.3390/rs12172735).

---

## Como citar

```r
citation("solosR")
```

Cite também o MapBiomas: Souza et al. (2020), *Reconstructing Three Decades
of Land Use and Land Cover Changes in Brazilian Biomes with Landsat Archive
and Earth Engine*, Remote Sensing 12(17):2735,
<https://doi.org/10.3390/rs12172735>.
