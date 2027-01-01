# Notas internas: fontes verificadas em 01/01/2027

Página oficial de estatísticas:
<https://brasil.mapbiomas.org/downloads/estatisticas/> Assets GEE:
<https://brasil.mapbiomas.org/downloads/assets-no-google-earth-engine/>

Base WP:
<https://brasil.mapbiomas.org/wp-content/uploads/sites/3/2026/>… -
cobertura 30m (biomas/estados/municípios) Col 11: Google Drive
<https://drive.google.com/uc?id=1otOqymHuixvkRGVl65zTTNyfaHo46Gqk&export=download>
(zip com 1 arquivo
MAPBIOMAS_BRAZIL-COL.11-BIOME_STATE_MUNICIPALITY.xlsx, 78 MB; aba
COVERAGE_11: ID, country, biome, region, state, geocode, municipality,
municipality-state, class, class_level_0..4, y1985..y2025) - idade veg
secundária municipal: Drive
<https://drive.google.com/uc?id=1at35OL5mvqyDeTCBCC8yHC0uJrIdGvZX> -
10/DEFORESTATION-ANNUAL-MUNICIPALITY-COLLECTION_11.xlsx (aba
ANNUAL_DEFORESTATION; TRANSITION_CLASS_ID/NAME, CLASS_ID,
CLASS_LEVEL_0..4, y1987..) -
10/SECONDARY-VEGETATION-MUNICIPALITY-COLLECTION_11.xlsx
(ANNUAL_SECONDARY_VEGETATION) -
10/MINED-SUBSTANCES-MUNICIPALITY-COLLECTION_11.xlsx (MINED_SUBSTANCE;
CLASS_ID, CLASS_NAME, CLASS_LEVEL_1 Garimpo/Industrial, CLASS_LEVEL_2
Solo exposto/Revegetação) -
09/IRRIGATION-SYSTEMS-MUNICIPALITY-COLLECTION_11.xlsx
(IRRIGATION_SYSTEMS; MUNICIPALITY_GEOCODE, IRRIGATION_CLASS\_*,
AGRICULTURE_CLASS\_*) - 09/AGRICULTURE-USE-SECOND-CROP-MUNICIPALITY.xlsx
(AGRICULTURE_USE_2ND_CROP; 2ND_CROP_CLASS\_\*) -
09/ANNUAL-NUMBER-OF-CROP-CYCLES-MUNICIPALITY_10M.xlsx
(ANNUAL_CROP_CYCLES\_\_2017_2025) -
09/AVERAGE-NUMBER-OF-CROP-CYCLES-MUNICIPALITY_10M.xlsx -
12/MAPBIOMAS-BRAZIL-FIRE-ANNUAL_BURNED_AREA_BY_COVERAGE-COLLECTION_11-MULTIPLE_TERRITORIES.zip
(dentro: *-MUNICIPALITIES.xlsm, aba ANNUAL_FIRE_BY_COVERAGE:
CATEGORY_NAME, TERRITORY_NAME, GEOCODE, CLASS_ID, CLASS_NAME,
y1985..2024) -
12/MAPBIOMAS-BRAZIL-FIRE-MONTHLY_BURNED_AREAS-COLLECTION_5.1-MULTIPLE_TERRITORIES.zip -
12/MAPBIOMAS-BRAZIL-FIRE-ANNUAL_FIRE_SEVERITY-COLLECTION_5.1-MULTIPLE_TERRITORIES.zip -
12/MAPBIOMAS-BRAZIL-FIRE-ANNUAL_FIRE_SCAR_SIZE-COLLECTION_5.1-MULTIPLE_TERRITORIES.zip -
12/MAPBIOMAS-BRAZIL-FIRE-INTERVAL_SINCE_LAST_FIRE-COLLECTION_5.1-MULTIPLE_TERRITORIES.zip -
10/5-MAPBIOMAS-BRAZIL-WATER-ANNUAL-SURFACE-WATER-COLLECTION_5-MULTIPLE_TERRITORIES.zip
(dentro:* -MUNICIPALITIES.xlsm, aba WATER_SURFACE; GEOCODE, CLASS_ID,
CLASS_NAME ‘Água’, y1985..2025) - legenda:
08/legend_code_mapbiomas_brazil_collection_11.csv (class_id,
class_name_pt_br, class_name_en, hex_code)

Dataverse (data.mapbiomas.org/api/access/datafile/?format=original):
cobertura 254 (DOI 10.58053/MapBiomas/IBQPF6), desmatamento 485, secveg
310, mining 336, water 344, fire 230. -\> Falhou TLS no sandbox
(SSL_ERROR_SYSCALL). GCS mapbiomas-public bucket: 403 AccessDenied para
arquivo col9.

Plataforma: <https://plataforma.brasil.mapbiomas.org> (API em
dev.plataforma.mapbiomas.org/api/v1, privada).

GEE solo:
users/taciaraz/mapbiomas_soil_access\_<data:carbon_organic_carbon_t_ha>,
granulometry_clay/silt/sand, textural_groups/subgroups/classes,
soil_depth_stoniness_50_v1/90_v1. SoilData
<https://data.inpe.br/geodinamica/soil/soil/> CarbonData
<https://stg.mapbiomas.org/> ; Atmosfera Col 2 (GEE); Risco climático
Col 1 beta (GEE).

Validação RJ 2020 (soma por class_level_1, ha): Forest 1.358.601,62;
Herb 238.845,58; Farming 2.418.584,83; Non veg 253.178,58; Water
102.846,50. Fixture: inst/extdata/rj_cobertura_30m_col11.xlsx (1093
linhas).
