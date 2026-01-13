
-- Comprobamos cómo el tipo de vehículo y el tráfico afectan a la cantidad de envíos
SELECT 
    v.vehicle_type,
    t.traffic_level,
    COUNT(*) AS total_envios,
    AVG(d.distance_km) AS distancia_promedio
FROM Deliveries d
INNER JOIN Vehicle v ON d.vehicle_id = v.vehicle_id
INNER JOIN Traffic t ON d.traffic_id = t.traffic_id
GROUP BY v.vehicle_type, t.traffic_level
ORDER BY total_envios DESC;

/* Esto permite a la empresa decidir si necesita
 más vehículos de un tipo específico para zonas de tráfico intenso.*/


-- Clasificamos a los repartidores según su rating promedio
SELECT 
    dp.delivery_person_id,
    dp.rating,
    COUNT(d.delivery_id) AS total_envios,
    CASE 
        WHEN dp.rating >= 4.5 THEN 'Excelente'
        WHEN dp.rating >= 4.0 THEN 'Bueno'
        ELSE 'Regular'
    END AS categoria_rating
FROM Deliveries d
LEFT JOIN Delivery_person dp ON d.delivery_person_id = dp.delivery_person_id
GROUP BY dp.delivery_person_id, dp.rating
ORDER BY dp.rating DESC;

-- Permite identificar repartidores top y asignar envíos estratégicamente.

-- Agrupamos los envios por zonas
WITH envio_por_zona AS (
    SELECT 
        loc.restaurant_latitude,
        loc.restaurant_longitude,
        COUNT(d.delivery_id) AS total_envios,
        AVG(d.distance_km) AS distancia_promedio
    FROM Deliveries d
    LEFT JOIN Location loc ON d.location_id = loc.location_id
    GROUP BY loc.restaurant_latitude, loc.restaurant_longitude
),
ranking_zonas AS (
	SELECT *,
		   RANK() OVER (ORDER BY total_envios DESC) AS ranking_envios
	FROM envio_por_zona
)
SELECT *
FROM ranking_zonas
ORDER BY ranking_envios;
-- Permite identificar las zonas que tienen mas envíos y optimizar la logistica.

SELECT
    v.vehicle_type,
    t.traffic_level,
    COUNT(d.delivery_id) AS total_envios,
    RANK() OVER (PARTITION BY v.vehicle_type ORDER BY COUNT(d.delivery_id) DESC
    ) AS ranking_trafico_por_vehiculo
FROM Deliveries d
JOIN Vehicle v ON d.vehicle_id = v.vehicle_id
JOIN Traffic t ON d.traffic_id = t.traffic_id
GROUP BY v.vehicle_type, t.traffic_level;
-- Permite identificar en que nivel de trafico rinde mejor cada tipo de vehiculo

SELECT
	o.order_type,
    w.weather_description,
    COUNT(d.delivery_id) as total_pedidos,
    AVG(d.distance_km) as distancia
FROM
	deliveries d
INNER JOIN
	order_type o
ON d.order_type_id = o.order_type_id
INNER JOIN
	weather w
ON d.weather_id = w.weather_id
GROUP BY o.order_type, w.weather_description
ORDER BY total_pedidos DESC;
-- Analiza si el clima impacta en el volumen de pedidos segun el tipo de comida.

CREATE VIEW resumen_rendimiento_repartidor AS
SELECT 
    dp.delivery_person_id,
    v.vehicle_type,
    COUNT(d.delivery_id) AS total_envios,
    AVG(d.distance_km) AS distancia_promedio,
    AVG(dp.rating) AS rating_promedio
FROM Deliveries d
JOIN Vehicle v ON d.vehicle_id = v.vehicle_id
JOIN Delivery_person dp ON d.delivery_person_id = dp.delivery_person_id
GROUP BY dp.delivery_person_id, v.vehicle_type;

SELECT * FROM resumen_rendimiento_repartidor;
-- Esta vista permite asignar vehículos a repartidores segun su desempeño real

DELIMITER $$
CREATE FUNCTION clasifica_distancia(dist FLOAT)
RETURNS VARCHAR(20)
DETERMINISTIC
BEGIN
	DECLARE categoria VARCHAR(20);
    IF dist < 5 THEN
		SET categoria = 'Corta';
	ELSEIF dist < 20 THEN
		SET categoria = 'Media';
	ELSE 
		SET categoria = 'Larga';
	END IF;
    RETURN categoria;
END$$

DELIMITER ;

select 
	d.delivery_id,
    d.distance_km,
    clasifica_distancia(d.distance_km) as tipo_envio
FROM Deliveries d
Limit 50;

-- Esta funcion permite calificar los envios segun su distancia

-- Top 5 repartidores con más envíos
SELECT delivery_person_id,
       total_envios,
       distancia_media,
       distancia_total
FROM (
    SELECT dp.delivery_person_id,
           COUNT(d.delivery_id) AS total_envios,
           AVG(d.distance_km) AS distancia_media,
           SUM(d.distance_km) AS distancia_total
    FROM Deliveries d
    JOIN Delivery_person dp ON d.delivery_person_id = dp.delivery_person_id
    GROUP BY dp.delivery_person_id
) AS sub
ORDER BY total_envios DESC
LIMIT 5;

-- Permite saber los repartidores que mas trabajo han realizado

CREATE VIEW resumen_envios_por_ciudad AS
SELECT
	LEFT(delivery_person_id, 3) AS Ciudad,
    COUNT(delivery_id) AS total_envios,
    AVG(distance_km) AS distancia_media,
    SUM(distance_km) AS distancia_total
FROM Deliveries d
GROUP BY ciudad;

SELECT * FROM resumen_envios_por_ciudad;

/* La vista resumen agrupa los envios por ciudad, mostrando el volumen total
 de entregas y la distancia media y total recorrida. Este análisis permite identificar
 las ciudades donde hay mayor demanda y optimizar la asignacion de los repartidores*/