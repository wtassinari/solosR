# Changelog

## solosR 0.1.2

- **Percentual direto no
  [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md):**
  a tabela agora volta com `area_ha` (igual a `valor_ha`),
  `area_total_ha` (malha do IBGE/geobr em EPSG:5880) e
  `pct_area_municipio`, sem precisar chamar
  [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md).
  Use `percentual = FALSE` para desligar.
- **Recorte por municípios:** novo argumento `municipio` (um ou vários
  nomes, com ou sem acento/caixa) em
  [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md),
  [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md)
  e
  [`calcular_percentual_grupo()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_grupo.md).
  `cod_municipio` aceita vetor; códigos e nomes podem ser combinados
  (união). Nome parcial só é aceito se for inequívoco; nomes ausentes e
  ambíguos geram avisos `solosR_municipio_ausente` e
  `solosR_municipio_ambiguo`.
- **Verbose por etapa** (`Etapa 1/5 ... Etapa 5/5`, com fonte, aba,
  tamanho e tempo do download, linhas antes/depois do recorte e
  municípios) também em
  [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md)
  e
  [`calcular_percentual_grupo()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_grupo.md).
  `verbose = FALSE` silencia tudo.
- **Velocidade:** download paralelo das tabelas (libcurl, até 4
  conexões), leitura em paralelo (`options(solosR.cores = N)`,
  Linux/macOS), pré-recorte por UF/município antes da expansão largo -\>
  longo (tabelas de fogo de 1,6 a 2,5 milhões de linhas ficam em poucos
  segundos no recorte de um estado) e cache da tabela padronizada **por
  recorte** (`planilhas/<variável>/recortes/<hash>.rds`). Medição: 4
  tabelas do Fogo 5.1 no RJ com 2 municípios, cache vazio, de ~5,3 min
  para ~1,6 min; 0,4 s na segunda chamada.
- Correção:
  [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md)
  falhava com a área queimada por cobertura (Fogo 5.1), que não tem
  colunas `class_level_*` (“‘by’ must specify a uniquely valid column”).
- Correção: tabelas montadas à mão sem `tema`/`variavel` não são mais
  descartadas na agregação.
- Testes novos (recorte, verbose, percentual no
  [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md),
  cache por recorte) com malha mock baseada nas áreas reais do geobr
  (EPSG:5880).

## solosR 0.1.2

- **Percentual direto no
  [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md):**
  a tabela agora volta com `area_ha` (igual a `valor_ha`),
  `area_total_ha` (malha do IBGE/geobr em EPSG:5880) e
  `pct_area_municipio`, sem precisar chamar
  [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md).
  Use `percentual = FALSE` para desligar.
- **Recorte por municípios:** novo argumento `municipio` (um ou vários
  nomes, com ou sem acento/caixa) em
  [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md),
  [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md)
  e
  [`calcular_percentual_grupo()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_grupo.md).
  `cod_municipio` aceita vetor; códigos e nomes podem ser combinados
  (união). Nome parcial só é aceito se for inequívoco; nomes ausentes e
  ambíguos geram avisos `solosR_municipio_ausente` e
  `solosR_municipio_ambiguo`.
- **Verbose por etapa** (`Etapa 1/5 ... Etapa 5/5`, com fonte, aba,
  tamanho e tempo do download, linhas antes/depois do recorte e
  municípios) também em
  [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md)
  e
  [`calcular_percentual_grupo()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_grupo.md).
  `verbose = FALSE` silencia tudo.
- **Velocidade:** download paralelo das tabelas (libcurl, até 4
  conexões), leitura em paralelo (`options(solosR.cores = N)`,
  Linux/macOS), pré-recorte por UF/município antes da expansão largo -\>
  longo (tabelas de fogo de 1,6 a 2,5 milhões de linhas ficam em poucos
  segundos no recorte de um estado) e cache da tabela padronizada **por
  recorte** (`planilhas/<variável>/recortes/<hash>.rds`). Medição: 4
  tabelas do Fogo 5.1 no RJ com 2 municípios, cache vazio, de ~5,3 min
  para ~1,6 min; 0,4 s na segunda chamada.
- Correção:
  [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md)
  falhava com a área queimada por cobertura (Fogo 5.1), que não tem
  colunas `class_level_*` (“‘by’ must specify a uniquely valid column”).
- Correção: tabelas montadas à mão sem `tema`/`variavel` não são mais
  descartadas na agregação.
- Testes novos (recorte, verbose, percentual no
  [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md),
  cache por recorte) com malha mock baseada nas áreas reais do geobr
  (EPSG:5880).
