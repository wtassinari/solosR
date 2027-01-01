#' solosR: dados municipais de cobertura e uso da terra do MapBiomas
#'
#' O `solosR` baixa, padroniza, armazena em cache local e calcula o percentual
#' municipal das estatísticas oficiais do MapBiomas (área em hectares por
#' classe). Os dados cobrem os oito eixos do MapBiomas: cobertura e uso da
#' terra, fogo, água, degradação, solo, carbono, atmosfera e risco
#' climático.
#'
#' A filosofia é a mesma dos pacotes [queimadasR](https://github.com/wtassinari/queimadasR)
#' e [desastresR](https://github.com/wtassinari/desastresR): funções simples,
#' poucos argumentos e nomes em português. Nada é simulado: o que é devolvido
#' é o que o MapBiomas publica.
#'
#' ## Separação honesta das fontes
#'
#' Nem todo eixo do MapBiomas tem tabela municipal para baixar. O pacote
#' distingue três situações (veja [listar_variaveis_solos()]):
#'
#' * **estável**: tabela oficial de estatísticas (xlsx) com área por
#'   município. [baixar_solos()] baixa e padroniza.
#' * **raster/externo**: o dado só existe como GeoTIFF, asset no Google Earth
#'   Engine ou repositório próprio (SoilData, CarbonData). O pacote mostra a
#'   rota de acesso e não inventa download.
#' * **beta**: produto publicado como versão preliminar pelo MapBiomas.
#'
#' ## Funções principais
#'
#' - [baixar_solos()]: baixa (se necessário), padroniza e filtra os dados.
#' - [calcular_percentual_municipal()]: percentual da classe sobre a área
#'   total do município (EPSG:5880).
#' - [calcular_percentual_grupo()]: percentual de um grupo de classes (ex.:
#'   remanescente florestal, vegetação nativa) para qualquer município e
#'   período.
#' - [listar_temas_solos()] e [listar_variaveis_solos()]: catálogo de temas e
#'   variáveis com status.
#' - [listar_classes_solos()]: legenda das classes (do nível geral ao
#'   detalhado).
#' - [atualizar_base_solos()], [info_base_solos()] e
#'   [ultima_atualizacao_solos()]: cache local e data da última atualização.
#' - [limpar_cache_solos()] e [diretorio_cache_solos()]: gestão do cache em
#'   `tools::R_user_dir("solosR", which = "cache")`.
#'
#' ## Procedência e créditos
#'
#' As estatísticas vêm das tabelas oficiais do MapBiomas, calculadas pela rede
#' MapBiomas a partir de imagens Landsat (30 m) e Sentinel-2 (10 m) no Google
#' Earth Engine. A área do município vem da malha do IBGE via `geobr`,
#' reprojetada para EPSG:5880. O pipeline é inspirado no pacote
#' `datazoom.amazonia` do projeto Data Zoom.
#'
#' @references
#' MapBiomas Brasil. *Coleção 11 da série anual de mapas de cobertura e uso de
#'   solo do Brasil*. <https://brasil.mapbiomas.org/>
#'
#' Souza, C. M. et al. (2020). Reconstructing Three Decades of Land Use and
#'   Land Cover Changes in Brazilian Biomes with Landsat Archive and Earth
#'   Engine. *Remote Sensing*, 12(17), 2735.
#'   <https://doi.org/10.3390/rs12172735>
#'
#' IBGE. Malha Municipal Digital do Brasil, via pacote `geobr`
#'   (<https://github.com/ipeaGDS/geobr>).
#'
#' Data Zoom. *datazoom.amazonia* (PUC-Rio, FGV e parceiros):
#'   <https://github.com/datazoompuc/datazoom.amazonia>,
#'   <https://datazoom.com.br/amazonia/en/>.
#'
#' @keywords internal
"_PACKAGE"

## usings reutilizados (evitam NOTEs do R CMD check)
rlang::global_entrace
cli::cli_abort
