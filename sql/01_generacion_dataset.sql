PRAGMA foreign_keys = ON;


--generación de tablas

CREATE TABLE clientes (
    id_cliente INTEGER PRIMARY KEY,
    edad INTEGER NOT NULL,
    provincia TEXT NOT NULL,
    ingreso REAL NOT NULL,
    fecha_alta TEXT NOT NULL,
    segmento TEXT NOT NULL,
    score_crediticio INTEGER NOT NULL,

    CHECK (edad BETWEEN 18 AND 85),
    CHECK (ingreso > 0),
    CHECK (score_crediticio BETWEEN 0 AND 1000)
);


CREATE TABLE prestamos (
    id_prestamo INTEGER PRIMARY KEY,
    id_cliente INTEGER NOT NULL,
    fecha_otorgamiento TEXT NOT NULL,
    monto REAL NOT NULL,
    tasa REAL NOT NULL,
    plazo_meses INTEGER NOT NULL,
    producto TEXT NOT NULL,
    canal_originacion TEXT NOT NULL,
    estado TEXT NOT NULL,

    FOREIGN KEY (id_cliente)
        REFERENCES clientes(id_cliente),

    CHECK (monto > 0),
    CHECK (tasa >= 0),
    CHECK (plazo_meses > 0)
);


CREATE TABLE pagos (
    id_pago INTEGER PRIMARY KEY,
    id_prestamo INTEGER NOT NULL,
    fecha_vencimiento TEXT NOT NULL,
    fecha_pago TEXT,
    monto_cuota REAL NOT NULL,
    monto_pagado REAL NOT NULL,
    dias_atraso INTEGER NOT NULL,
    estado_pago TEXT NOT NULL,

    FOREIGN KEY (id_prestamo)
        REFERENCES prestamos(id_prestamo),

    CHECK (monto_cuota > 0),
    CHECK (monto_pagado >= 0),
    CHECK (dias_atraso >= 0)
);


--carga de clientes

WITH RECURSIVE secuencia(id_cliente) AS (
    SELECT 1

    UNION ALL

    SELECT id_cliente + 1
    FROM secuencia
    WHERE id_cliente < 5000
),

base_clientes AS (
    SELECT
        id_cliente,

        21 + ((id_cliente * 17) % 45) AS edad,

        CASE ((id_cliente * 7) % 10)
            WHEN 0 THEN 'Buenos Aires'
            WHEN 1 THEN 'Buenos Aires'
            WHEN 2 THEN 'Buenos Aires'
            WHEN 3 THEN 'Cordoba'
            WHEN 4 THEN 'Cordoba'
            WHEN 5 THEN 'Santa Fe'
            WHEN 6 THEN 'Mendoza'
            WHEN 7 THEN 'Tucuman'
            WHEN 8 THEN 'Entre Rios'
            ELSE 'Neuquen'
        END AS provincia,

        600000 + ((id_cliente * 7919) % 2400000) AS ingreso,

        date(
            '2024-01-01',
            '+' || ((id_cliente * 13) % 700) || ' days'
        ) AS fecha_alta,

        350 + ((id_cliente * 97) % 501) AS score_crediticio

    FROM secuencia
)

INSERT INTO clientes (
    id_cliente,
    edad,
    provincia,
    ingreso,
    fecha_alta,
    segmento,
    score_crediticio
)

SELECT
    id_cliente,
    edad,
    provincia,
    ingreso,
    fecha_alta,

    CASE
        WHEN ingreso >= 2000000 THEN 'Premium'
        WHEN ingreso >= 1200000 THEN 'Preferencial'
        ELSE 'Masivo'
    END AS segmento,

    score_crediticio

FROM base_clientes;

SELECT
    segmento,
    COUNT(*) AS clientes,
    ROUND(AVG(ingreso), 0) AS ingreso_promedio,
    ROUND(AVG(score_crediticio), 1) AS score_promedio
FROM clientes
GROUP BY segmento
ORDER BY ingreso_promedio DESC;


-- =========================================================
-- REGENERAR PRÉSTAMOS CON RIESGO RECALIBRADO
-- =========================================================

-- Borra los préstamos generados anteriormente
DELETE FROM prestamos;


-- Genera nuevamente 9.000 préstamos
WITH RECURSIVE secuencia(n) AS (

    SELECT 1

    UNION ALL

    SELECT n + 1
    FROM secuencia
    WHERE n < 9000
),

base AS (

    SELECT
        n,

        100000 + n AS id_prestamo,

        1 + (
            (
                n * 37
                + CAST(n / 17 AS INTEGER) * 11
            ) % 5000
        ) AS id_cliente

    FROM secuencia
),

caracteristicas AS (

    SELECT
        b.n,
        b.id_prestamo,
        c.id_cliente,

        -- Fecha posterior al alta del cliente
        date(
            c.fecha_alta,
            '+' || (5 + ((b.n * 13) % 150)) || ' days'
        ) AS fecha_otorgamiento,

        -- Monto relacionado con el ingreso del cliente
        CAST(
            (
                c.ingreso *
                (
                    0.30
                    + ((b.n * 29) % 151) / 100.0
                )
            ) / 1000
            AS INTEGER
        ) * 1000.0 AS monto,

        -- A peor score, mayor tasa aproximadamente
        ROUND(
            82
            - ((c.score_crediticio - 350) * 0.055)
            + ((b.n * 7) % 8),
            1
        ) AS tasa,

        CASE (b.n % 4)
            WHEN 0 THEN 6
            WHEN 1 THEN 12
            WHEN 2 THEN 18
            ELSE 24
        END AS plazo_meses,

        CASE (b.n % 4)
            WHEN 0 THEN 'Personal'
            WHEN 1 THEN 'Consumo'
            WHEN 2 THEN 'Refinanciacion'
            ELSE 'Adelanto'
        END AS producto,

        CASE (b.n % 5)
            WHEN 0 THEN 'Sucursal'
            WHEN 1 THEN 'App'
            WHEN 2 THEN 'Web'
            WHEN 3 THEN 'Televentas'
            ELSE 'Sucursal'
        END AS canal_originacion,

        c.score_crediticio,
        c.ingreso

    FROM base AS b

    INNER JOIN clientes AS c
        ON b.id_cliente = c.id_cliente
),

riesgo AS (

    SELECT
        *,

        -- =================================================
        -- RIESGO BASE SEGÚN SCORE
        -- =================================================
        CASE
            WHEN score_crediticio < 500 THEN 25
            WHEN score_crediticio < 600 THEN 16
            WHEN score_crediticio < 700 THEN 9
            ELSE 4
        END

        +

        -- =================================================
        -- RIESGO ADICIONAL SEGÚN MONTO / INGRESO
        -- =================================================
        CASE
            WHEN monto / ingreso > 1.40 THEN 6
            WHEN monto / ingreso > 1.00 THEN 3
            ELSE 0
        END

        +

        -- =================================================
        -- PEQUEÑO EFECTO DEL CANAL DE ORIGINACIÓN
        -- =================================================
        CASE
            WHEN canal_originacion = 'Web' THEN 3
            WHEN canal_originacion = 'Televentas' THEN 2
            ELSE 0
        END

        AS probabilidad_mora

    FROM caracteristicas
)

INSERT INTO prestamos (
    id_prestamo,
    id_cliente,
    fecha_otorgamiento,
    monto,
    tasa,
    plazo_meses,
    producto,
    canal_originacion,
    estado
)

SELECT
    id_prestamo,
    id_cliente,
    fecha_otorgamiento,
    monto,
    tasa,
    plazo_meses,
    producto,
    canal_originacion,

    CASE

        -- Préstamo vencido según riesgo estimado
        WHEN ((n * 83) % 100) <
            CASE
                WHEN probabilidad_mora > 75 THEN 75
                ELSE probabilidad_mora
            END
        THEN 'vencido'

        -- Parte de los préstamos más antiguos ya fue cancelada
        WHEN fecha_otorgamiento <= '2025-12-31'
             AND ((n * 41) % 100) < 28
        THEN 'cancelado'

        -- El resto permanece activo
        ELSE 'activo'

    END AS estado

FROM riesgo;

SELECT
    estado,
    COUNT(*) AS cantidad,
    ROUND(SUM(monto), 0) AS monto_total,
    ROUND(AVG(monto), 0) AS ticket_promedio
FROM prestamos
GROUP BY estado
ORDER BY cantidad DESC;

DELETE FROM prestamos;

SELECT
    estado,
    COUNT(*) AS cantidad,
    ROUND(SUM(monto), 0) AS monto_total,
    ROUND(AVG(monto), 0) AS ticket_promedio
FROM prestamos
GROUP BY estado


-- =========================================================
-- GENERACIÓN DE HISTORIAL DE PAGOS / CUOTAS
-- Fecha de corte del análisis: 2026-07-31
-- =========================================================

WITH RECURSIVE cuotas(n_cuota) AS (

    SELECT 1

    UNION ALL

    SELECT n_cuota + 1
    FROM cuotas
    WHERE n_cuota < 6
),

base_pagos AS (

    SELECT
        (p.id_prestamo * 10) + q.n_cuota AS id_pago,

        p.id_prestamo,
        p.estado AS estado_prestamo,

        q.n_cuota,

        date(
            p.fecha_otorgamiento,
            '+' || q.n_cuota || ' months'
        ) AS fecha_vencimiento,

        ROUND(
            p.monto / p.plazo_meses,
            2
        ) AS monto_cuota,

        (
            (
                p.id_prestamo * 31
                + q.n_cuota * 17
            ) % 100
        ) AS semilla,

        CAST(
            julianday('2026-07-31')
            -
            julianday(
                date(
                    p.fecha_otorgamiento,
                    '+' || q.n_cuota || ' months'
                )
            )
            AS INTEGER
        ) AS dias_disponibles

    FROM prestamos AS p

    CROSS JOIN cuotas AS q

    WHERE date(
        p.fecha_otorgamiento,
        '+' || q.n_cuota || ' months'
    ) <= '2026-07-31'
),

comportamiento AS (

    SELECT
        *,

        -- Estado de cada cuota/pago
        CASE

            -- Préstamos cancelados:
            -- suponemos cuotas completamente pagadas
            WHEN estado_prestamo = 'cancelado'
                THEN 'pagado'

            -- Préstamos activos:
            -- mayoría pagada normalmente
            WHEN estado_prestamo = 'activo'
                 AND semilla < 92
                THEN 'pagado'

            WHEN estado_prestamo = 'activo'
                 AND semilla < 97
                THEN 'parcial'

            WHEN estado_prestamo = 'activo'
                THEN 'impago'

            -- Préstamos vencidos:
            -- mayor proporción de pagos parciales e impagos
            WHEN estado_prestamo = 'vencido'
                 AND semilla < 45
                THEN 'pagado'

            WHEN estado_prestamo = 'vencido'
                 AND semilla < 70
                THEN 'parcial'

            ELSE 'impago'

        END AS estado_pago

    FROM base_pagos
),

demoras AS (

    SELECT
        *,

        CASE

            -- Cancelados: normalmente sin atraso
            WHEN estado_pago = 'pagado'
                 AND estado_prestamo = 'cancelado'
            THEN
                CASE
                    WHEN semilla < 85 THEN 0
                    ELSE 1 + (semilla % 10)
                END

            -- Activos pagados
            WHEN estado_pago = 'pagado'
                 AND estado_prestamo = 'activo'
            THEN
                CASE
                    WHEN semilla < 80 THEN 0
                    ELSE 1 + (semilla % 20)
                END

            -- Vencidos que eventualmente pagaron
            WHEN estado_pago = 'pagado'
                 AND estado_prestamo = 'vencido'
            THEN
                CASE
                    WHEN semilla < 40 THEN 0
                    ELSE 1 + (semilla % 35)
                END

            -- Pago parcial activo
            WHEN estado_pago = 'parcial'
                 AND estado_prestamo = 'activo'
            THEN
                10 + (semilla % 30)

            -- Pago parcial vencido
            WHEN estado_pago = 'parcial'
                 AND estado_prestamo = 'vencido'
            THEN
                20 + (semilla % 50)

            ELSE 0

        END AS demora_objetivo

    FROM comportamiento
),

resultado AS (

    SELECT
        *,

        CASE

            -- Si nunca pagó, atraso hasta fecha de corte
            WHEN estado_pago = 'impago'
            THEN dias_disponibles

            -- Si pagó, no puede pagar después de nuestra fecha de corte
            WHEN demora_objetivo > dias_disponibles
            THEN dias_disponibles

            ELSE demora_objetivo

        END AS dias_atraso_final

    FROM demoras
)

INSERT INTO pagos (
    id_pago,
    id_prestamo,
    fecha_vencimiento,
    fecha_pago,
    monto_cuota,
    monto_pagado,
    dias_atraso,
    estado_pago
)

SELECT
    id_pago,
    id_prestamo,
    fecha_vencimiento,

    CASE
        WHEN estado_pago = 'impago'
            THEN NULL

        ELSE date(
            fecha_vencimiento,
            '+' || dias_atraso_final || ' days'
        )
    END AS fecha_pago,

    monto_cuota,

    CASE

        WHEN estado_pago = 'pagado'
            THEN monto_cuota

        WHEN estado_pago = 'parcial'
            THEN ROUND(
                monto_cuota *
                (
                    0.40
                    + (semilla % 46) / 100.0
                ),
                2
            )

        ELSE 0

    END AS monto_pagado,

    dias_atraso_final,

    estado_pago

FROM resultado;
ORDER BY cantidad DESC;

SELECT
    estado_pago,
    COUNT(*) AS cantidad,
    ROUND(SUM(monto_cuota), 0) AS monto_exigible,
    ROUND(SUM(monto_pagado), 0) AS monto_pagado,
    ROUND(AVG(dias_atraso), 1) AS atraso_promedio
FROM pagos
GROUP BY estado_pago
ORDER BY cantidad DESC;

SELECT COUNT(*) AS cantidad_pagos
FROM pagos;

DELETE FROM pagos;

-- =========================================================
-- GENERADOR DEFINITIVO DE PAGOS / CUOTAS
-- Fecha de corte: 2026-07-31
-- =========================================================

WITH RECURSIVE cuotas(n_cuota) AS (

    SELECT 1

    UNION ALL

    SELECT n_cuota + 1
    FROM cuotas
    WHERE n_cuota < 6
),

base_pagos AS (

    SELECT
        (p.id_prestamo * 10) + q.n_cuota AS id_pago,

        p.id_prestamo,
        p.estado AS estado_prestamo,
        q.n_cuota,

        date(
            p.fecha_otorgamiento,
            '+' || q.n_cuota || ' months'
        ) AS fecha_vencimiento,

        ROUND(
            p.monto / p.plazo_meses,
            2
        ) AS monto_cuota,

        -- Semilla determinística 0-999 para definir comportamiento
        (
            (
                p.id_prestamo * 31
                + q.n_cuota * 17
            ) % 1000
        ) AS semilla_estado,

        -- Segunda semilla para atrasos y pagos parciales
        (
            (
                p.id_prestamo * 47
                + q.n_cuota * 23
            ) % 100
        ) AS semilla_demora,

        CAST(
            julianday('2026-07-31')
            -
            julianday(
                date(
                    p.fecha_otorgamiento,
                    '+' || q.n_cuota || ' months'
                )
            )
            AS INTEGER
        ) AS dias_disponibles

    FROM prestamos AS p

    CROSS JOIN cuotas AS q

    WHERE date(
        p.fecha_otorgamiento,
        '+' || q.n_cuota || ' months'
    ) <= '2026-07-31'
),

comportamiento AS (

    SELECT
        *,

        CASE

            -- =================================================
            -- PRÉSTAMOS CANCELADOS
            -- =================================================
            WHEN estado_prestamo = 'cancelado'
                THEN 'pagado'


            -- =================================================
            -- PRÉSTAMOS ACTIVOS
            -- =================================================

            -- Cuotas recientes: puede haber mora temprana
            WHEN estado_prestamo = 'activo'
                 AND dias_disponibles < 30
                 AND semilla_estado < 80
                THEN 'impago'

            WHEN estado_prestamo = 'activo'
                 AND dias_disponibles < 30
                 AND semilla_estado < 150
                THEN 'parcial'


            -- 30-59 días
            WHEN estado_prestamo = 'activo'
                 AND dias_disponibles < 60
                 AND semilla_estado < 50
                THEN 'impago'

            WHEN estado_prestamo = 'activo'
                 AND dias_disponibles < 60
                 AND semilla_estado < 130
                THEN 'parcial'


            -- 60-89 días
            WHEN estado_prestamo = 'activo'
                 AND dias_disponibles < 90
                 AND semilla_estado < 30
                THEN 'impago'

            WHEN estado_prestamo = 'activo'
                 AND dias_disponibles < 90
                 AND semilla_estado < 120
                THEN 'parcial'


            -- Cuotas antiguas:
            -- la mayoría ya fue regularizada
            WHEN estado_prestamo = 'activo'
                 AND dias_disponibles >= 90
                 AND semilla_estado < 5
                THEN 'impago'

            WHEN estado_prestamo = 'activo'
                 AND dias_disponibles >= 90
                 AND semilla_estado < 50
                THEN 'parcial'


            -- =================================================
            -- PRÉSTAMOS VENCIDOS
            -- =================================================

            -- Mora temprana
            WHEN estado_prestamo = 'vencido'
                 AND dias_disponibles < 30
                 AND semilla_estado < 550
                THEN 'impago'

            WHEN estado_prestamo = 'vencido'
                 AND dias_disponibles < 30
                 AND semilla_estado < 760
                THEN 'parcial'


            -- Mora 30+
            WHEN estado_prestamo = 'vencido'
                 AND dias_disponibles < 60
                 AND semilla_estado < 450
                THEN 'impago'

            WHEN estado_prestamo = 'vencido'
                 AND dias_disponibles < 60
                 AND semilla_estado < 700
                THEN 'parcial'


            -- Mora 60+
            WHEN estado_prestamo = 'vencido'
                 AND dias_disponibles < 90
                 AND semilla_estado < 350
                THEN 'impago'

            WHEN estado_prestamo = 'vencido'
                 AND dias_disponibles < 90
                 AND semilla_estado < 650
                THEN 'parcial'


            -- Mora 90+:
            -- solo una fracción sigue impaga después de tanto tiempo
            WHEN estado_prestamo = 'vencido'
                 AND dias_disponibles >= 90
                 AND semilla_estado < 25
                THEN 'impago'

            WHEN estado_prestamo = 'vencido'
                 AND dias_disponibles >= 90
                 AND semilla_estado < 180
                THEN 'parcial'


            -- Todo lo demás se considera pagado
            ELSE 'pagado'

        END AS estado_pago

    FROM base_pagos
),

demoras AS (

    SELECT
        *,

        CASE

            -- Cancelados: pagos generalmente puntuales
            WHEN estado_pago = 'pagado'
                 AND estado_prestamo = 'cancelado'
            THEN
                CASE
                    WHEN semilla_demora < 90 THEN 0
                    ELSE 1 + (semilla_demora % 5)
                END


            -- Activos pagados
            WHEN estado_pago = 'pagado'
                 AND estado_prestamo = 'activo'
            THEN
                CASE
                    WHEN semilla_demora < 80 THEN 0
                    ELSE 1 + (semilla_demora % 15)
                END


            -- Vencidos que finalmente pagaron
            WHEN estado_pago = 'pagado'
                 AND estado_prestamo = 'vencido'
            THEN
                CASE
                    WHEN semilla_demora < 55 THEN 0
                    ELSE 1 + (semilla_demora % 45)
                END


            -- Pago parcial activo
            WHEN estado_pago = 'parcial'
                 AND estado_prestamo = 'activo'
            THEN
                5 + (semilla_demora % 20)


            -- Pago parcial vencido
            WHEN estado_pago = 'parcial'
                 AND estado_prestamo = 'vencido'
            THEN
                10 + (semilla_demora % 50)


            -- Impago: el atraso real llega hasta la fecha de corte
            WHEN estado_pago = 'impago'
            THEN dias_disponibles

            ELSE 0

        END AS demora_objetivo

    FROM comportamiento
),

resultado AS (

    SELECT
        *,

        -- Evita fechas de pago posteriores a la fecha de corte
        CASE
            WHEN demora_objetivo > dias_disponibles
                THEN dias_disponibles
            ELSE demora_objetivo
        END AS dias_atraso_final

    FROM demoras
)

INSERT INTO pagos (
    id_pago,
    id_prestamo,
    fecha_vencimiento,
    fecha_pago,
    monto_cuota,
    monto_pagado,
    dias_atraso,
    estado_pago
)

SELECT
    id_pago,
    id_prestamo,
    fecha_vencimiento,

    CASE
        WHEN estado_pago = 'impago'
            THEN NULL

        ELSE date(
            fecha_vencimiento,
            '+' || dias_atraso_final || ' days'
        )
    END AS fecha_pago,

    monto_cuota,

    CASE

        WHEN estado_pago = 'pagado'
            THEN monto_cuota

        WHEN estado_pago = 'parcial'
            THEN ROUND(
                monto_cuota *
                (
                    0.40
                    + (semilla_demora % 46) / 100.0
                ),
                2
            )

        ELSE 0

    END AS monto_pagado,

    dias_atraso_final,

    estado_pago

FROM resultado;

SELECT COUNT(*) AS cantidad_pagos
FROM pagos;

SELECT COUNT(*) AS pagos_mayores_a_cuota
FROM pagos
WHERE monto_pagado > monto_cuota;

SELECT
    strftime('%Y-%m', fecha_vencimiento) AS mes,
    ROUND(SUM(monto_cuota), 2) AS monto_exigible,
    ROUND(SUM(monto_pagado), 2) AS monto_cobrado,
    ROUND(
        SUM(monto_pagado) * 100.0 / SUM(monto_cuota),
        2
    ) AS porcentaje_cobranza
FROM pagos
WHERE strftime('%Y-%m', fecha_vencimiento) = '2024-04'
GROUP BY mes;