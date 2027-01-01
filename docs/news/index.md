# Changelog

## solosR 0.1.1

- [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md)
  sem `arquivos =` não falha mais com “Arquivo não encontrado: NA” (bug
  da 0.1.0).
- Desmatamento, vegetação secundária, mineração, irrigação e ciclos de
  cultivo (xlsx direto) são lidos corretamente, sem tratá-los como zip.
- Superfície de água: escolhe o arquivo `MUNICIPALITIES` (e não o
  `PRIORITY_MUNICIPALITIES`) dentro do zip.
- `classe_pt` preenchida em todas as variáveis (mineração, fogo, água,
  desmatamento).
- README e site pkgdown com exemplos de Roraima, São Paulo, Minas Gerais
  e Rio de Janeiro (fogo, desmatamento, água, mineração e um município).
- Nova função
  [`calcular_percentual_grupo()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_grupo.md):
  percentual do município de um grupo de classes (ex.: remanescente
  florestal, vegetação nativa), para qualquer município, UF e ano ou
  período, filtrando por `class_level_*` ou pelos nomes em português
  (`coluna = "classe_pt"`).
- [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md)
  aceita `periodo` e devolve `classe` e `classe_pt` nas folhas.
- Novos arquivos para o GitHub: CONTRIBUTING, código de conduta, modelos
  de issue, workflow do pkgdown e guia de publicação.

## solosR 0.1.0

Primeira versão.

### Download e padronização

- [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md)
  baixa, padroniza e filtra as estatísticas municipais oficiais do
  MapBiomas (xlsx/xlsm, inclusive os arquivos do Google Drive e os zips
  com um xlsm por recorte territorial). Funciona com xlsx direto
  (desmatamento, vegetação secundária, mineração, irrigação) e com zips
  de xlsm (fogo, água).
- [`atualizar_base_solos()`](https://wtassinari.github.io/solosR/reference/atualizar_base_solos.md),
  [`info_base_solos()`](https://wtassinari.github.io/solosR/reference/info_base_solos.md)
  e
  [`ultima_atualizacao_solos()`](https://wtassinari.github.io/solosR/reference/ultima_atualizacao_solos.md):
  cache local em `tools::R_user_dir("solosR", "cache")` com índice
  (`catalogo.csv`) e histórico (`atualizacoes.csv`).
- Esquema canônico: `cod_municipio` (7 dígitos, com checagem de UF),
  `uf`, `municipio`, `bioma`, `ano`, `valor_ha`, `classe_id`, `classe`,
  `classe_pt` e `class_level_0..4` (+ `cod_class_level_0..4`).
- `arquivos =` permite usar arquivos baixados manualmente quando o
  download automático estiver bloqueado.

### Catálogo

- [`listar_temas_solos()`](https://wtassinari.github.io/solosR/reference/listar_temas_solos.md)
  e
  [`listar_variaveis_solos()`](https://wtassinari.github.io/solosR/reference/listar_variaveis_solos.md):
  os 8 eixos do MapBiomas com status honesto — `estavel` (tabela
  municipal), `raster_externo` (GeoTIFF/GEE/SoilData/CarbonData) e
  `beta`.
- [`listar_classes_solos()`](https://wtassinari.github.io/solosR/reference/listar_classes_solos.md):
  legenda da Coleção 11 com nomes em português e explicação pensada para
  pesquisadores da saúde.
- [`verificar_fontes_solos()`](https://wtassinari.github.io/solosR/reference/verificar_fontes_solos.md):
  testa o acesso a cada URL do catálogo.

### Cálculo do percentual

- [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md):
  `pct_area_municipio` sobre a área total do município (geobr,
  EPSG:5880, `area_km2 * 100`), `pct_dentro_tema` (participação na
  classe mãe) e auditoria soma das classes x malha.
- Tratamento explícito de município sem malha, área zero, `NA` e
  percentuais acima de 100%.
- [`area_municipal_solos()`](https://wtassinari.github.io/solosR/reference/area_municipal_solos.md):
  área municipal de referência, com cache.
