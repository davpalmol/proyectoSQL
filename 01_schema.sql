/* Se ha diseñado un modelo estrella para analizar la eficiencia 
de los envios de una plataforma de "food delivery" inspirada en 
globo
Tabla de hechos: Envios
Dimensiones: repartidor, vehiculo, clima, trafico, tipo de pedido, localizacion
Granularidad: una fila representa un envio
*/
DROP DATABASE IF EXISTS bbddproyectosql;
CREATE DATABASE IF NOT EXISTS bbddproyectosql;
USE bbddproyectosql;

DROP TABLE IF EXISTS Delivery_person;
CREATE TABLE Delivery_person(
	delivery_person_id varchar(30) PRIMARY KEY,
    age INTEGER,
    rating FLOAT
);

ALTER TABLE Delivery_person 
ADD CONSTRAINT chk_age CHECK (age >=18),
ADD CONSTRAINT chk_rating CHECK (rating BETWEEN 1 AND 5);
/* Se separa esta información para evita repetir datos personales de cada envio 
 y permite analizar el rendimiento por repartidor.*/

DROP TABLE IF EXISTS Vehicle;
CREATE TABLE Vehicle(
	vehicle_id INTEGER PRIMARY KEY,
    vehicle_type VARCHAR(50) UNIQUE NOT NULL
);
-- Permite comparar eficiencia entre vehículos sin duplicar valores.

DROP TABLE IF EXISTS Order_type;
CREATE TABLE Order_type(
	order_type_id INTEGER PRIMARY KEY,
    order_type VARCHAR(50) UNIQUE NOT NULL
    );
-- El tipo de pedido influye en el tiempo de preparación y empaquetado.

DROP TABLE IF EXISTS Weather;
CREATE TABLE Weather(
	weather_id INTEGER PRIMARY KEY,
    temperature FLOAT,
    humidity INTEGER,
    precipitation FLOAT,
    weather_description VARCHAR(100) DEFAULT 'Without description'
);

ALTER TABLE Weather 
ADD CONSTRAINT chk_hum CHECK (humidity BETWEEN 1 AND 100);
-- Afecta directamente a la velocidad del reparto.

DROP TABLE IF EXISTS Traffic;
CREATE TABLE Traffic(
	traffic_id INTEGER PRIMARY KEY,
    traffic_level VARCHAR(15)
);

ALTER TABLE Traffic 
ADD CONSTRAINT chk_traffic_level CHECK (traffic_level IN ('Low','Moderate','High','Very High','Very Low')),
ADD CONSTRAINT uk_tl UNIQUE (traffic_level);
-- Permite análizar como tráfico impacta sobre una entrega.

DROP TABLE IF EXISTS Location;
CREATE TABLE Location(
	location_id INTEGER PRIMARY KEY,
    restaurant_latitude FLOAT CHECK (restaurant_latitude BETWEEN -90 AND 90),
    restaurant_longitude FLOAT CHECK (restaurant_longitude BETWEEN -180 AND 180),
    delivery_location_latitude FLOAT CHECK (delivery_location_latitude BETWEEN -90 AND 90),
    delivery_location_longitude FLOAT CHECK (delivery_location_longitude BETWEEN -180 AND 180)
);
-- Permite analizar el rendimiento por zonas

DROP TABLE IF EXISTS Deliveries;
CREATE TABLE Deliveries(
	delivery_id varchar(30) PRIMARY KEY,
    delivery_person_id varchar(30) NOT NULL,
    vehicle_id INTEGER NOT NULL,
    order_type_id INTEGER NOT NULL,
    weather_id INTEGER NOT NULL,
    traffic_id INTEGER NOT NULL,
    location_id INTEGER NOT NULL,
    distance_km FLOAT NOT NULL CHECK (distance_km > 0),
    
    CONSTRAINT fk_dp FOREIGN KEY (delivery_person_id) REFERENCES Delivery_person(delivery_person_id),
    CONSTRAINT fk_vehicle FOREIGN KEY (vehicle_id) REFERENCES Vehicle(vehicle_id),
    CONSTRAINT fk_order FOREIGN KEY (order_type_id) REFERENCES Order_type(order_type_id),
    CONSTRAINT fk_weather FOREIGN KEY (weather_id) REFERENCES Weather(weather_id),
    CONSTRAINT fk_traffic FOREIGN KEY (traffic_id) REFERENCES Traffic(traffic_id),
    CONSTRAINT fk_location FOREIGN KEY (location_id) REFERENCES Location(location_id)

);
/* La tabla contiene únicamente datos numéricos y claves, evitando información descriptiva
 que puede ser redundante. */

