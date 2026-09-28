-- mysql -u root -p < setup.sql
-- For mysql9.x users, use the following
-- mysql --commands -u root -p < setup.sql

DROP DATABASE IF EXISTS music;

CREATE DATABASE music;

USE music;

source create-tables.sql;
source insert-values.sql;
