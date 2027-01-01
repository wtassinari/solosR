# Package index

## Baixar e consultar

Funções principais de download, padronização e filtro.

- [`baixar_solos()`](https://wtassinari.github.io/solosR/reference/baixar_solos.md)
  : Baixa, padroniza e filtra as estatísticas municipais do MapBiomas
- [`atualizar_base_solos()`](https://wtassinari.github.io/solosR/reference/atualizar_base_solos.md)
  : Atualiza o banco local (cache) do solosR
- [`verificar_fontes_solos()`](https://wtassinari.github.io/solosR/reference/verificar_fontes_solos.md)
  : Verifica o acesso às fontes do MapBiomas

## Catálogo do MapBiomas

Temas, variáveis, status (estável, raster/externo, beta) e legenda das
classes.

- [`listar_temas_solos()`](https://wtassinari.github.io/solosR/reference/listar_temas_solos.md)
  : Lista os temas (eixos) do MapBiomas disponíveis no solosR
- [`listar_variaveis_solos()`](https://wtassinari.github.io/solosR/reference/listar_variaveis_solos.md)
  : Lista as variáveis do MapBiomas no catálogo do solosR
- [`listar_classes_solos()`](https://wtassinari.github.io/solosR/reference/listar_classes_solos.md)
  : Legenda das classes de cobertura e uso da terra (Coleção 11)

## Percentual sobre a área do município

Cálculo do percentual municipal (EPSG:5880), resumo em uma linha por
município e área de referência.

- [`calcular_percentual_municipal()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_municipal.md)
  : Percentual municipal das classes do MapBiomas
- [`calcular_percentual_grupo()`](https://wtassinari.github.io/solosR/reference/calcular_percentual_grupo.md)
  : Percentual do município de um grupo de classes
- [`resumir_solos()`](https://wtassinari.github.io/solosR/reference/resumir_solos.md)
  : Resumo municipal em uma linha (área mapeada, área total e
  percentual)
- [`agregar_solos_mun()`](https://wtassinari.github.io/solosR/reference/agregar_solos_mun.md)
  : Soma as linhas de uma tabela do solosR por município
- [`area_municipal_solos()`](https://wtassinari.github.io/solosR/reference/area_municipal_solos.md)
  : Área total do município em hectares (EPSG:5880)

## Dados

Datasets incluídos no pacote.

- [`legenda_cobertura_col11`](https://wtassinari.github.io/solosR/reference/legenda_cobertura_col11.md)
  : Legenda das classes de cobertura e uso da terra (Coleção 11)

## Cache local

Onde os arquivos ficam e o status do banco local.

- [`diretorio_cache_solos()`](https://wtassinari.github.io/solosR/reference/diretorio_cache_solos.md)
  : Diretório de cache do solosR
- [`info_base_solos()`](https://wtassinari.github.io/solosR/reference/info_base_solos.md)
  : Mostra o que está no cache local
- [`ultima_atualizacao_solos()`](https://wtassinari.github.io/solosR/reference/ultima_atualizacao_solos.md)
  : Data da última atualização do cache do solosR
- [`limpar_cache_solos()`](https://wtassinari.github.io/solosR/reference/limpar_cache_solos.md)
  : Limpa o cache local do solosR
