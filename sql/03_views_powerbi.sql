--VIEWW

CREATE VIEW vw_prestamos_analitica AS

WITH pagos_por_prestamo AS (

    SELECT
        id_prestamo,

        ROUND(SUM(monto_cuota), 2) AS total_exigible,
        ROUND(SUM(monto_pagado), 2) AS total_pagado,

        COUNT(id_pago) AS cantidad_cuotas,

        SUM(
            CASE
                WHEN estado_pago = 'impago' THEN 1
                ELSE 0
            END
        ) AS cuotas_impagas,

        MAX(
            CASE
                WHEN estado_pago = 'impago'
                THEN dias_atraso
                ELSE 0
            END
        ) AS max_dias_mora

    FROM pagos

    GROUP BY id_prestamo
)

SELECT
    p.id_prestamo,
    p.id_cliente,

    c.edad,
    c.provincia,
    c.ingreso,
    c.segmento,
    c.score_crediticio,

    p.fecha_otorgamiento,
    p.monto,
    p.tasa,
    p.plazo_meses,
    p.producto,
    p.canal_originacion,
    p.estado,

    COALESCE(pp.total_exigible, 0) AS total_exigible,
    COALESCE(pp.total_pagado, 0) AS total_pagado,
    COALESCE(pp.cantidad_cuotas, 0) AS cantidad_cuotas,
    COALESCE(pp.cuotas_impagas, 0) AS cuotas_impagas,
    COALESCE(pp.max_dias_mora, 0) AS max_dias_mora,

    CASE
        WHEN COALESCE(pp.max_dias_mora, 0) >= 90 THEN 'Mora 90+'
        WHEN COALESCE(pp.max_dias_mora, 0) >= 60 THEN 'Mora 60+'
        WHEN COALESCE(pp.max_dias_mora, 0) >= 30 THEN 'Mora 30+'
        WHEN COALESCE(pp.max_dias_mora, 0) > 0 THEN 'Mora temprana'
        ELSE 'Sin mora actual'
    END AS bucket_mora,

    CASE
        WHEN c.score_crediticio < 500 THEN 'Riesgo alto'
        WHEN c.score_crediticio < 600 THEN 'Riesgo medio-alto'
        WHEN c.score_crediticio < 700 THEN 'Riesgo medio'
        ELSE 'Riesgo bajo'
    END AS score_banda,

    ROUND(
        p.monto * 1.0 / c.ingreso,
        2
    ) AS ratio_monto_ingreso,

    CASE
        WHEN COALESCE(pp.total_exigible, 0) > 0
        THEN ROUND(
            pp.total_pagado * 100.0 / pp.total_exigible,
            2
        )
        ELSE NULL
    END AS porcentaje_cobranza

FROM prestamos p

INNER JOIN clientes c
    ON p.id_cliente = c.id_cliente

LEFT JOIN pagos_por_prestamo pp
    ON p.id_prestamo = pp.id_prestamo;

SELECT COUNT(*)
FROM vw_prestamos_analitica;

SELECT *
FROM vw_prestamos_analitica
LIMIT 20;


--originacion mensual 
DROP VIEW IF EXISTS vw_originacion_mensual;

CREATE VIEW vw_originacion_mensual AS

SELECT
    strftime('%Y-%m', fecha_otorgamiento) AS mes,

    COUNT(id_prestamo) AS cantidad_prestamos,

    ROUND(SUM(monto), 2) AS monto_originado,

    SUM(
        CASE
            WHEN estado = 'vencido' THEN 1
            ELSE 0
        END
    ) AS cantidad_vencidos,

    ROUND(
        SUM(
            CASE
                WHEN estado = 'vencido' THEN 1
                ELSE 0
            END
        ) * 100.0 / COUNT(id_prestamo),
        2
    ) AS porcentaje_vencidos

FROM prestamos

GROUP BY mes;

DROP VIEW IF EXISTS vw_cobranzas_mensuales;

CREATE VIEW vw_cobranzas_mensuales AS

SELECT
    strftime('%Y-%m', fecha_vencimiento) AS mes,

    COUNT(id_pago) AS cuotas_exigibles,

    ROUND(SUM(monto_cuota), 2) AS monto_exigible,

    ROUND(SUM(monto_pagado), 2) AS monto_cobrado,

    SUM(
        CASE
            WHEN estado_pago = 'impago' THEN 1
            ELSE 0
        END
    ) AS cuotas_impagas,

    ROUND(
        SUM(monto_pagado) * 100.0
        / SUM(monto_cuota),
        2
    ) AS porcentaje_cobranza

FROM pagos

GROUP BY mes;

SELECT SUM(cuotas_exigibles)
FROM vw_cobranzas_mensuales;