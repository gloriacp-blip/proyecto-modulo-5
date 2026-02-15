# Alke Wallet – Módulo 5 (ABP) | PostgreSQL

Diseño e implementación de una base de datos relacional para una Wallet que permite:

- Gestionar usuarios y su saldo.
- Gestionar monedas.
- Registrar transacciones y consultar historial.

---

## Requisitos

- PostgreSQL 12 o superior
- Visual Studio Code
- Extensión SQLTools
- Driver SQLTools PostgreSQL/Redshift

---

## Archivos incluidos

- `00_create_database.sql`  
  Creación opcional de la base de datos `AlkeWallet` (ejecutar conectado a `postgres`).

- `AlkeWallet_PostgreSQL.sql`  
  Script principal que contiene:
  - Creación de esquema
  - Creación de tablas (DDL)
  - Inserción de datos (DML)
  - Bloque transaccional (ACID)
  - Creación de vistas
  - Consultas solicitadas

- `ERD_AlkeWallet.png` / `ERD_AlkeWallet.pdf`  
  Diagrama entidad–relación del modelo de datos.

- `Entregable_AlkeWallet_Modulo5_PostgreSQL.docx`  
  Documento Word con:
  - Sentencias SQL ejecutadas
  - Evidencias (capturas de pantalla)
  - Resultados de las consultas

---

## Cómo ejecutar en Visual Studio Code (SQLTools)

1. Instalar la extensión **SQLTools**.
2. Instalar el driver **SQLTools PostgreSQL/Redshift Driver**.
3. Crear una conexión a PostgreSQL:
   - Host
   - Puerto
   - Usuario
   - Contraseña
4. (Opcional) Ejecutar `00_create_database.sql` conectado a la base de datos `postgres`.
5. Seleccionar la base de datos `AlkeWallet`.
6. Ejecutar el archivo `AlkeWallet_PostgreSQL.sql` completo.

---

## Resultado esperado

Al ejecutar el script principal:

- Se crea el esquema `alke_wallet`.
- Se crean las tablas:
  - `usuario`
  - `moneda`
  - `transaccion`
- Se cargan datos de prueba.
- Se crean las vistas:
  - `vw_transacciones_detalle`
  - `vw_moneda_por_usuario`
- Las consultas solicitadas quedan listas para su ejecución.

---

## Notas de diseño

- Se utiliza el esquema `alke_wallet` para mantener el orden y evitar conflictos.
- Integridad referencial:
  - `usuario.currency_id` → `moneda.currency_id`
  - `transaccion.sender_user_id` → `usuario.user_id`
  - `transaccion.receiver_user_id` → `usuario.user_id`
  - `transaccion.currency_id` → `moneda.currency_id`
- Restricciones:
  - `saldo >= 0`
  - `importe > 0`
  - El emisor y el receptor no pueden ser el mismo usuario.

---

## Transaccionalidad

La transferencia de saldo entre usuarios se realiza mediante un bloque transaccional que garantiza atomicidad y consistencia en caso de error.
