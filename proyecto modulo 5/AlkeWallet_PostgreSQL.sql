-- =========================================================
-- ALKE WALLET - MÓDULO 5 (ABP)
-- PostgreSQL
-- =========================================================
-- Este script crea el esquema relacional y carga datos de prueba
-- para una wallet con usuarios, monedas y transacciones.
--
-- Diseñado para ejecutarse en PostgreSQL desde VS Code (SQLTools)
-- dentro de una base de datos ya creada (por ejemplo: AlkeWallet).
--
-- Re-ejecutable: usa DROP ... IF EXISTS + ON CONFLICT.
-- =========================================================

-- =========================
-- 0) ESQUEMA (opcional)
-- =========================
CREATE SCHEMA IF NOT EXISTS alke_wallet;
SET search_path TO alke_wallet;

-- Limpieza segura
DROP VIEW  IF EXISTS vw_transacciones_detalle;
DROP VIEW  IF EXISTS vw_moneda_por_usuario;
DROP TABLE IF EXISTS transaccion;
DROP TABLE IF EXISTS usuario;
DROP TABLE IF EXISTS moneda;

-- =========================
-- 1) DDL - TABLAS
-- =========================
CREATE TABLE moneda (
    currency_id     SERIAL PRIMARY KEY,
    currency_name   VARCHAR(50) NOT NULL UNIQUE,
    currency_symbol VARCHAR(10) NOT NULL
);

CREATE TABLE usuario (
    user_id           SERIAL PRIMARY KEY,
    nombre            VARCHAR(100) NOT NULL,
    correo_electronico VARCHAR(120) NOT NULL UNIQUE,
    contrasena        VARCHAR(120) NOT NULL,
    saldo             NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (saldo >= 0),
    currency_id       INT NOT NULL REFERENCES moneda(currency_id)
);

CREATE TABLE transaccion (
    transaction_id    SERIAL PRIMARY KEY,
    sender_user_id    INT NOT NULL REFERENCES usuario(user_id),
    receiver_user_id  INT NOT NULL REFERENCES usuario(user_id),
    currency_id       INT NOT NULL REFERENCES moneda(currency_id),
    importe           NUMERIC(12,2) NOT NULL CHECK (importe > 0),
    transaction_date  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_sender_receiver_diff CHECK (sender_user_id <> receiver_user_id)
);

-- Índices útiles (búsquedas por usuario/fecha)
CREATE INDEX idx_transaccion_sender_date   ON transaccion (sender_user_id, transaction_date DESC);
CREATE INDEX idx_transaccion_receiver_date ON transaccion (receiver_user_id, transaction_date DESC);

-- =========================
-- 2) DML - DATOS DE PRUEBA
-- =========================
INSERT INTO moneda (currency_name, currency_symbol) VALUES
('Peso Chileno', 'CLP'),
('Dólar', 'USD'),
('Euro', 'EUR')
ON CONFLICT (currency_name) DO NOTHING;

-- Usuarios: por simplicidad, todos parten con saldo y una moneda elegida (currency_id).
INSERT INTO usuario (nombre, correo_electronico, contrasena, saldo, currency_id)
VALUES
('Ana Perez',   'ana.perez@correo.com',   '123456', 100000, (SELECT currency_id FROM moneda WHERE currency_name='Peso Chileno')),
('Juan Soto',   'juan.soto@correo.com',   '123456',  50000, (SELECT currency_id FROM moneda WHERE currency_name='Peso Chileno')),
('Maria Lopez', 'maria.lopez@correo.com', '123456',  75000, (SELECT currency_id FROM moneda WHERE currency_name='Dólar'))
ON CONFLICT (correo_electronico) DO NOTHING;

-- =========================
-- 3) TRANSACCIONALIDAD (ACID)
-- =========================
-- Transferencia atómica: descuenta al emisor, suma al receptor e inserta la transacción.
-- Si el emisor no tiene saldo suficiente, se hace ROLLBACK.
DO $$
DECLARE
    v_sender   INT := (SELECT user_id FROM usuario WHERE correo_electronico='ana.perez@correo.com');
    v_receiver INT := (SELECT user_id FROM usuario WHERE correo_electronico='juan.soto@correo.com');
    v_currency INT := (SELECT currency_id FROM moneda  WHERE currency_name='Peso Chileno');
    v_importe  NUMERIC(12,2) := 10000;
BEGIN
    -- Bloque transaccional explícito
    BEGIN
        -- Verifica saldo y descuenta
        UPDATE usuario
        SET saldo = saldo - v_importe
        WHERE user_id = v_sender AND saldo >= v_importe;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Saldo insuficiente para el usuario %', v_sender;
        END IF;

        -- Acredita receptor
        UPDATE usuario
        SET saldo = saldo + v_importe
        WHERE user_id = v_receiver;

        -- Registra transacción
        INSERT INTO transaccion (sender_user_id, receiver_user_id, currency_id, importe)
        VALUES (v_sender, v_receiver, v_currency, v_importe);

    EXCEPTION WHEN OTHERS THEN
        -- Si algo falla, revierte el bloque y deja evidencia clara
        RAISE NOTICE 'Transacción revertida: %', SQLERRM;
        RAISE;
    END;
END $$;

-- Transacciones adicionales (datos de ejemplo)
INSERT INTO transaccion (sender_user_id, receiver_user_id, currency_id, importe)
VALUES
((SELECT user_id FROM usuario WHERE correo_electronico='juan.soto@correo.com'),
 (SELECT user_id FROM usuario WHERE correo_electronico='maria.lopez@correo.com'),
 (SELECT currency_id FROM moneda WHERE currency_name='Peso Chileno'),
 5000),
((SELECT user_id FROM usuario WHERE correo_electronico='maria.lopez@correo.com'),
 (SELECT user_id FROM usuario WHERE correo_electronico='ana.perez@correo.com'),
 (SELECT currency_id FROM moneda WHERE currency_name='Dólar'),
 150)
ON CONFLICT DO NOTHING;

-- =========================
-- 4) VISTAS (para lectura)
-- =========================
CREATE VIEW vw_transacciones_detalle AS
SELECT
    t.transaction_id,
    t.transaction_date,
    u1.nombre AS emisor,
    u2.nombre AS receptor,
    m.currency_name AS moneda,
    m.currency_symbol AS simbolo,
    t.importe
FROM transaccion t
JOIN usuario u1 ON u1.user_id = t.sender_user_id
JOIN usuario u2 ON u2.user_id = t.receiver_user_id
JOIN moneda  m  ON m.currency_id = t.currency_id;

CREATE VIEW vw_moneda_por_usuario AS
SELECT
    u.user_id,
    u.nombre,
    m.currency_name AS moneda_elegida,
    m.currency_symbol AS simbolo
FROM usuario u
JOIN moneda m ON m.currency_id = u.currency_id;

-- =========================
-- 5) CONSULTAS SOLICITADAS (PDF)
-- =========================

-- 5.1) Obtener el nombre de la moneda elegida por un usuario específico
SELECT u.user_id, u.nombre, m.currency_name, m.currency_symbol
FROM usuario u
JOIN moneda m ON m.currency_id = u.currency_id
WHERE u.user_id = 1;

-- 5.2) Obtener todas las transacciones registradas
SELECT * FROM vw_transacciones_detalle ORDER BY transaction_id;

-- 5.3) Obtener todas las transacciones realizadas por un usuario específico (como emisor)
SELECT * FROM vw_transacciones_detalle
WHERE emisor = 'Juan Soto'
ORDER BY transaction_id;

-- 5.4) DML: modificar el correo electrónico de un usuario específico
SELECT user_id, nombre, correo_electronico
FROM usuario
WHERE user_id = 1;


-- 5.5) Eliminar los datos de una transacción (fila completa)
--      (ejemplo: elimina la transacción con id 1)
DELETE FROM transaccion
WHERE transaction_id = 3;
-- Verificación de eliminación
SELECT *
FROM transaccion
WHERE transaction_id = 3;


-- Verificación rápida
SELECT 'usuario' AS tabla, COUNT(*) AS filas FROM usuario
UNION ALL
SELECT 'moneda' AS tabla, COUNT(*) AS filas FROM moneda
UNION ALL
SELECT 'transaccion' AS tabla, COUNT(*) AS filas FROM transaccion;

 
SELECT schema_name
FROM information_schema.schemata
WHERE schema_name = 'alke_wallet';

SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema = 'alke_wallet'
ORDER BY table_name;

SELECT table_name, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'alke_wallet'
ORDER BY table_name, ordinal_position;

SELECT * FROM moneda;
SELECT * FROM usuario;
SELECT * FROM transaccion;

INSERT INTO transaccion (sender_user_id, receiver_user_id, currency_id, importe)
VALUES (1, 2, 1, 1000);

SELECT * 
FROM vw_transacciones_detalle
ORDER BY transaction_id;



 
