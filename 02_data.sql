DROP TABLE IF EXISTS staging_deliveries;

CREATE TABLE staging_deliveries (
	traffic_level VARCHAR(15),
	id VARCHAR(15),
    delivery_person_id VARCHAR(50),
	weather_description VARCHAR(100),
    type_of_order VARCHAR(50),
    type_of_vehicle VARCHAR(50),
    delivery_person_age INTEGER,
    Delivery_person_Ratings FLOAT,
    restaurant_latitude VARCHAR(15),
    restaurant_longitude VARCHAR(15),
    delivery_location_latitude VARCHAR(15),
    delivery_location_longitude VARCHAR(15),
    temperature FLOAT,
    humidity INTEGER,
    precipitation INTEGER,
    distance_km VARCHAR(20)
);
/* Muchos datos se recogen en varchar() porque tiennen un formato incorrecto, que mas tarde
 se ajusta y se convierte en su tipo de dato adecuado. */
 
 /* En este punto se cargan los datos del csv, la columna target fue excluida en la fase de 
 carga al no aportar valor analítico ni ser utilizada en el modelo de datos ya que es un dataset
 donde es la columna que se quiere predecir, por lo tanto esta vacia. */

DELETE FROM staging_deliveries
WHERE distance_km NOT REGEXP '[0-9]+';
-- Se eliminan las filas que no tienen distancia, no son útiles.

DELETE FROM staging_deliveries
WHERE delivery_person_age < 18;
-- Se eliminan las filas donde hay menores de edad.

UPDATE staging_deliveries
SET restaurant_latitude =
    REPLACE(
        restaurant_latitude,
        CONCAT('.', SUBSTRING_INDEX(restaurant_latitude, '.', -1)),
        SUBSTRING_INDEX(restaurant_latitude, '.', -1)
    );
    
UPDATE staging_deliveries
SET restaurant_longitude =
    REPLACE(
        restaurant_longitude,
        CONCAT('.', SUBSTRING_INDEX(restaurant_longitude, '.', -1)),
        SUBSTRING_INDEX(restaurant_longitude, '.', -1)
    );

UPDATE staging_deliveries
SET delivery_location_latitude =
    REPLACE(
        delivery_location_latitude,
        CONCAT('.', SUBSTRING_INDEX(delivery_location_latitude, '.', -1)),
        SUBSTRING_INDEX(delivery_location_latitude, '.', -1)
    );
    
UPDATE staging_deliveries
SET delivery_location_longitude =
    REPLACE(
        delivery_location_longitude,
        CONCAT('.', SUBSTRING_INDEX(delivery_location_longitude, '.', -1)),
        SUBSTRING_INDEX(delivery_location_longitude, '.', -1)
    );
    
/* Con estos updates formateamos correctamente las localizaciones
 ya que estan en un formato incorrecto, en este caso con 2 puntos(83.453.634) */

SELECT COUNT(*) AS registros_con_coordenadas_invalidas
FROM staging_deliveries
WHERE
    CAST(restaurant_latitude AS DECIMAL(10,6)) NOT BETWEEN -90 AND 90
    OR CAST(restaurant_longitude AS DECIMAL(10,6)) NOT BETWEEN -180 AND 180
    OR CAST(delivery_location_latitude AS DECIMAL(10,6)) NOT BETWEEN -90 AND 90
    OR CAST(delivery_location_longitude AS DECIMAL(10,6)) NOT BETWEEN -180 AND 180;

-- comprobamos si hay coordenadas que no han quedado bien convertidas

DELETE FROM staging_deliveries
WHERE
    restaurant_latitude NOT BETWEEN -90 AND 90
    OR restaurant_longitude NOT BETWEEN -180 AND 180
    OR delivery_location_latitude NOT BETWEEN -90 AND 90
    OR delivery_location_longitude NOT BETWEEN -180 AND 180;

-- Se eliminan los datos que estan fuera de los rangos geograficos válidos.

/*
El siguiente paso es poblar las tablas
*/

-- Location
INSERT INTO Location (
    location_id,
    restaurant_latitude,
    restaurant_longitude,
    delivery_location_latitude,
    delivery_location_longitude
)
SELECT DISTINCT
    ROW_NUMBER() OVER (),
    CAST(restaurant_latitude AS FLOAT),
    CAST(restaurant_longitude AS FLOAT),
    CAST(delivery_location_latitude AS FLOAT),
    CAST(delivery_location_longitude AS FLOAT)
FROM (
    SELECT DISTINCT 
        restaurant_latitude,
        restaurant_longitude,
        delivery_location_latitude,
        delivery_location_longitude
    FROM staging_deliveries
) AS tmp_location;

-- Delivery person
INSERT INTO Delivery_person (
    delivery_person_id,
    age,
    rating
)
SELECT DISTINCT
    delivery_person_id,
    MIN(delivery_person_age),
    Avg(delivery_person_ratings)
FROM staging_deliveries
GROUP BY delivery_person_id;

--  Vehicle
INSERT INTO Vehicle (vehicle_id, vehicle_type)
SELECT ROW_NUMBER() OVER() AS vehicle_id, type_of_vehicle
FROM (
    SELECT DISTINCT type_of_vehicle FROM staging_deliveries
) AS typevehicle;

--  Order
INSERT INTO Order_type (order_type_id, order_type)
SELECT 
	ROW_NUMBER() OVER() AS order_type_id, type_of_order
FROM (
    SELECT DISTINCT type_of_order FROM staging_deliveries
) AS typeorder;

--  Weather
INSERT INTO Weather (
	weather_id,
	weather_description,
    temperature,
    humidity,
    precipitation
)
SELECT DISTINCT
	ROW_NUMBER() OVER (),
    weather_description,
    temperature,
    humidity,
    precipitation
FROM (
    SELECT DISTINCT 
        weather_description,
        temperature,
        humidity,
        precipitation
    FROM staging_deliveries
) AS tmp_weather;

-- Traffic
INSERT INTO Traffic(
	traffic_id,
	traffic_level
)
SELECT 
	ROW_NUMBER() OVER () as traffic_id ,traffic_level
FROM (
	SELECT DISTINCT traffic_level FROM staging_deliveries
) AS typelevel;


/*
Ahora vamos a poblar la tabla de hechos
*/
START TRANSACTION;

INSERT INTO Deliveries (
    delivery_id,
    delivery_person_id,
    vehicle_id,
    order_type_id,
    weather_id,
    traffic_id,
    location_id,
    distance_km
)
SELECT
    ROW_NUMBER() OVER () AS delivery_id,  
    dp.delivery_person_id,
    v.vehicle_id,
    o.order_type_id,
    w.weather_id,
    t.traffic_id,
    l.location_id,
    CAST(s.distance_km AS FLOAT)
FROM staging_deliveries s
-- JOIN con la dimensión Delivery_person
JOIN Delivery_person dp
    ON s.delivery_person_id = dp.delivery_person_id
-- JOIN con la dimensión Vehicle
JOIN Vehicle v
    ON LOWER(s.type_of_vehicle) = LOWER(v.vehicle_type)
-- JOIN con la dimensión Order_type
JOIN Order_type o
    ON LOWER(s.type_of_order) = LOWER(o.order_type)
-- JOIN con la dimensión Traffic
JOIN Traffic t
    ON LOWER(s.traffic_level) = LOWER(t.traffic_level)
-- JOIN con la dimensión Location
JOIN Location l
    ON CAST(s.restaurant_latitude AS FLOAT) = l.restaurant_latitude
   AND CAST(s.restaurant_longitude AS FLOAT) = l.restaurant_longitude
   AND CAST(s.delivery_location_latitude AS FLOAT) = l.delivery_location_latitude
   AND CAST(s.delivery_location_longitude AS FLOAT) = l.delivery_location_longitude
-- JOIN con la dimensión Weather
JOIN Weather w
    ON s.temperature = w.temperature
   AND s.humidity = w.humidity
   AND s.weather_description = w.weather_description
   AND s.precipitation = w.precipitation;


/* Sustituimos la columna original de delivery_id por un id unico
 debido a que inicialmente el id es complejo y no numerico
*/
CREATE INDEX idx_deliveries_delivery_person
ON Deliveries (delivery_person_id);
-- Optimiza consultas de rendimiento por repartidor.


