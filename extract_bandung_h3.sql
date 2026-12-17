WITH bandung_points AS (
  SELECT
    `carto-os.carto.H3_FROMGEOGPOINT`(ST_CENTROID(geometry), 8) AS h3_index,
    ST_CENTROID(geometry) AS pt,
    all_tags
  FROM
    `bigquery-public-data.geo_openstreetmap.planet_features`
  WHERE
    feature_type = 'points'
    AND ST_DWITHIN(
      geometry,
      ST_GEOGPOINT(107.6191, -6.9175),
      10000
    )
),
tagged_points AS (
  SELECT
    h3_index,
    ST_Y(pt) AS lat,
    ST_X(pt) AS lon,
    CASE
      WHEN EXISTS(
        SELECT 1 FROM UNNEST(all_tags) t
        WHERE (t.key = 'amenity' AND t.value = 'cafe')
           OR (t.key = 'shop' AND t.value = 'coffee')
      )
      THEN 1 ELSE 0
    END AS is_cafe,
    CASE
      WHEN EXISTS(
        SELECT 1 FROM UNNEST(all_tags) t
        WHERE (t.key = 'amenity' AND t.value IN ('university', 'college', 'school'))
           OR (t.key = 'building' AND t.value IN ('office', 'commercial'))
           OR (t.key = 'office' AND t.value != '')
           OR (t.key = 'railway' AND t.value = 'station')
           OR (t.key = 'highway' AND t.value = 'bus_stop')
      )
      THEN 1 ELSE 0
    END AS is_traffic_driver
  FROM
    bandung_points
  WHERE
    h3_index IS NOT NULL
)
SELECT
  h3_index,
  AVG(lat) AS center_lat,
  AVG(lon) AS center_lon,
  SUM(is_cafe) AS jumlah_cafe,
  SUM(is_traffic_driver) AS jumlah_pemicu_trafik
FROM
  tagged_points
GROUP BY
  h3_index
HAVING
  jumlah_cafe > 0 OR jumlah_pemicu_trafik > 0
ORDER BY
  jumlah_pemicu_trafik DESC,
  jumlah_cafe ASC;