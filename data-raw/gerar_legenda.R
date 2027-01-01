# Gera data/legenda_cobertura_col11.rda ------------------------------------
#
# Entradas (salvas nesta pasta, baixadas dos links oficiais em 01/01/2027):
#   * legenda_cobertura_col11.csv: combinações únicas de
#     class/class_level_0..4 extraídas da aba COVERAGE_11 da tabela
#     "Biomas, Estados e Municípios | Cobertura 30m - Coleção 11"
#     (Google Drive, arquivo MAPBIOMAS_BRAZIL-COL.11-BIOME_STATE_MUNICIPALITY.xlsx).
#   * legend_code_mapbiomas_brazil_collection_11.csv: legenda oficial
#     (https://brasil.mapbiomas.org/wp-content/uploads/sites/3/2026/08/legend_code_mapbiomas_brazil_collection_11.csv).
#
# Rode: Rscript data-raw/gerar_legenda.R



combos <- utils::read.csv("data-raw/legenda_cobertura_col11.csv", stringsAsFactors = FALSE)
leg <- utils::read.csv("data-raw/legend_code_mapbiomas_brazil_collection_11.csv",
                       stringsAsFactors = FALSE, encoding = "UTF-8")

sep_cod <- function(x) sub("^\\s*([0-9]+(?:\\.[0-9]+)*)\\.?\\s*.*$", "\\1", x)
sep_rot <- function(x) sub("^\\s*[0-9]+(?:\\.[0-9]+)*\\.?\\s*", "", x)

combos <- combos[!is.na(combos$class), , drop = FALSE]
for (k in 0:4) {
  v <- paste0("level_", k)
  combos[[paste0("cod_class_level_", k)]] <- sep_cod(combos[[v]])
  combos[[paste0("class_level_", k)]] <- sep_rot(combos[[v]])
}

# Explicação pensada para pesquisadores da saúde (variável contextual).
uso_na_saude <- c(
  "3"  = "Floresta densa nativa: cobertura vegetal máxima; indicador de ambiente preservado.",
  "4"  = "Vegeta\u00e7\u00e3o sav\u00e2nica/cerrado nativo: arb\u00f3rea ou arbustiva densa.",
  "5"  = "Manguezal: vegeta\u00e7\u00e3o costeira alagada; prote\u00e7\u00e3o contra mar\u00e9s e eros\u00e3o.",
  "6"  = "Floresta periodicamente alagada (igap\u00f3/v\u00e1rzea).",
  "7"  = "Savana periodicamente alagada (BETA).",
  "9"  = "Silvicultura (eucalipto, pinus): floresta plantada, n\u00e3o nativa.",
  "11" = "\u00c1rea alagada / brejo; pode favorecer vetores (ex.: mosquitos).",
  "12" = "Campo/campo limpo de gram\u00edneas nativas (pampa, campo de altitude).",
  "13" = "Mosaico herb\u00e1ceo-arbustivo nativo.",
  "15" = "Pastagem (inclui pasto plantado e natural): principal uso agropecu\u00e1rio; comum em an\u00e1lises de exposi\u00e7\u00e3o agr\u00edcola e a agrot\u00f3xicos.",
  "20" = "Cana-de-a\u00e7\u00facar: exposi\u00e7\u00e3o a cana (agrot\u00f3xicos, queima hist\u00f3rica, poeira).",
  "21" = "Mosaico de usos: ocupa\u00e7\u00e3o agr\u00edcola diversificada em pequenas propriedades (dif\u00edcil separar lavoura/pasto).",
  "23" = "Praia, duna e areal: ambiente costeiro.",
  "24" = "\u00c1rea urbanizada: sede urbana; usado para urbaniza\u00e7\u00e3o, densidade e risco urbano.",
  "25" = "Outras \u00e1reas n\u00e3o vegetadas (solo exposto, rocha).",
  "29" = "Afloramento rochoso.",
  "30" = "Minera\u00e7\u00e3o: garimpo/industrial; exposi\u00e7\u00e3o a merc\u00fario (garimpo), poeira.",
  "31" = "Aquicultura (tanques, a\u00e7udes de produ\u00e7\u00e3o).",
  "32" = "Apicum (solo salino costeiro).",
  "33" = "Rio, lago e oceano: \u00e1gua continental e costeira.",
  "35" = "Dend\u00ea (cacau/dend\u00ea em palmeiras).",
  "39" = "Soja: principal lavoura tempor\u00e1ria; exposi\u00e7\u00e3o a agrot\u00f3xicos.",
  "40" = "Arroz (irrigado ou sequeiro).",
  "41" = "Outras lavouras tempor\u00e1rias (milho, feij\u00e3o, mandioca etc.).",
  "46" = "Caf\u00e9.",
  "47" = "Citrus (laranja, lim\u00e3o...).",
  "48" = "Outras lavouras perenes.",
  "49" = "Restinga arb\u00f3rea (Mata Atl\u00e2ntica costeira).",
  "50" = "Restinga herb\u00e1cea ou arbustiva.",
  "62" = "Algod\u00e3o (BETA): alta intensidade de agrot\u00f3xicos.",
  "75" = "Usina fotovoltaica (BETA).",
  "84" = "Marisma (salgueiral costeiro, BETA).",
  "91" = "Parque e\u00f3lico (BETA)."
)

fallback_pt <- c("0" = "N\u00e3o observado", "13" = "Forma\u00e7\u00e3o Herb\u00e1ceo-Arbustiva")
fallback_en <- c("0" = "Not Observed", "13" = "Herbaceous-Shrub Mosaic")
nome_pt <- leg$class_name_pt_br[match(combos$class, leg$class_id)]
nome_pt[is.na(nome_pt)] <- fallback_pt[as.character(combos$class[is.na(nome_pt)])]
nome_en <- leg$class_name_en[match(combos$class, leg$class_id)]
nome_en[is.na(nome_en)] <- fallback_en[as.character(combos$class[is.na(nome_en)])]

legenda_cobertura_col11 <- data.frame(
  classe_id = as.integer(combos$class),
  combos[, grep("^cod_class_level_|^class_level_", names(combos)), drop = FALSE],
  nome_pt = nome_pt,
  nome_en = nome_en,
  cor_hex = leg$hex_code[match(combos$class, leg$class_id)],
  uso_na_saude = uso_na_saude[as.character(combos$class)],
  stringsAsFactors = FALSE,
  row.names = NULL
)

dir.create("data", showWarnings = FALSE)
save(legenda_cobertura_col11, file = "data/legenda_cobertura_col11.rda", compress = "xz")
cat("Classes salvas:", nrow(legenda_cobertura_col11), "\n")
