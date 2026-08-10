-- =========================================================
-- PROYECTO: ANÁLISIS DE CARTERA CREDITICIA
-- ANÁLISIS SQL
-- =========================================================

--cantidad, promedio, suma total por estado 

select 
	estado,
	count(id_prestamo ) as cantidad_prestamos,
	sum(monto) as monto_total,
	avg(monto) as monto_promedio
from prestamos
group by estado
;

--promedios por riesgo 

SELECT
    CASE
        WHEN c.score_crediticio < 500 THEN 'Riesgo alto'
        WHEN c.score_crediticio < 600 THEN 'Riesgo medio-alto'
        WHEN c.score_crediticio < 700 THEN 'Riesgo medio'
        ELSE 'Riesgo bajo'
    END AS score_banda,

    COUNT(p.id_prestamo) AS cantidad_prestamos,
    SUM(p.monto) AS monto_total,

    SUM(
        CASE
            WHEN p.estado = 'vencido' THEN 1
            ELSE 0
        END
    ) AS cantidad_vencidos,

    SUM(
        CASE
            WHEN p.estado = 'vencido' THEN p.monto
            ELSE 0
        END
    ) AS monto_vencido,
	    SUM(
        CASE
            WHEN p.estado = 'vencido' THEN 1
            ELSE 0
        END
    ) * 100.0 / COUNT(p.id_prestamo) AS porcentaje_vencidos,
    	    SUM(
        CASE
            WHEN p.estado = 'vencido' THEN p.monto
            ELSE 0
        END
    ) * 100.0 / sum(p.monto) AS porcentaje_monto_vencidos
    
    

FROM clientes AS c
INNER JOIN prestamos AS p
    ON c.id_cliente = p.id_cliente

GROUP BY score_banda;
from clientes as c 
	inner join prestamos as p 
		on c.id_cliente = p.id_cliente 
	group by score_banda
;

--mora por días de atraso

SELECT
    CASE
        WHEN dias_atraso < 30 THEN 'Mora temprana'
        WHEN dias_atraso < 60 THEN 'Mora 30+'
        WHEN dias_atraso < 90 THEN 'Mora 60+'
        ELSE 'Mora 90+'
    END AS bucket_mora,

    COUNT(id_pago) AS cantidad_cuotas,
    ROUND(SUM(monto_cuota), 0) AS monto_exigible

FROM pagos

WHERE estado_pago = 'impago'

GROUP BY bucket_mora;

--riesgo por producto

select 
	producto,
	count(id_prestamo) as cantidad_prestamos,
	SUM (
		case
		when estado = 'vencido' then 1
		else 0
		end
	) as cantidad_vencidos,
	sum(monto) as monto_total,
	sum(
		case
		when estado = 'vencido' then monto
		else 0
		end
	) as monto_vencido,
	   SUM(
        CASE
            WHEN estado = 'vencido' THEN 1
            ELSE 0
        END
    ) * 100.0 / COUNT(id_prestamo) AS porcentaje_vencidos,
	    SUM(
        CASE
            WHEN estado = 'vencido' THEN monto
            ELSE 0
        END
    ) * 100.0 / sum(monto) AS porcentaje_monto_vencidos
    	
from prestamos

group by producto;

--riesgo por canal de originación

select 
	canal_originacion,
	
	count(id_prestamo) as cantidad_prestamos,
	
	sum(
		CASE WHEN estado = 'vencido' then 1
		else 0
		end
	) as cantidad_vencidos,
	
	sum(monto) as monto_total, 
	
	sum(
	case when estado = 'vencido' then monto
	else 0
	end
	) as total_vencido,
	
	sum(case
		when estado = 'vencido' then 1
		else 0
		end
	)*100/count(id_prestamo) as porcentaje_vencidos,
	
	sum(case 
	when estado = 'vencido' then monto
	else 0
	end)*100.0/sum(monto) as porcentaje_monto_total
	
	
from prestamos
group by canal_originacion;

--riesgo por segmento
select 
	c.segmento,
		count(p.id_prestamo) as cantidad_prestamos,
	
	sum(
		CASE WHEN p.estado = 'vencido' then 1
		else 0
		end
	) as cantidad_vencidos,
	
	sum(p.monto) as monto_total, 
	
	sum(
	case when p.estado = 'vencido' then p.monto
	else 0
	end
	) as total_vencido,
	
	sum(case
		when p.estado = 'vencido' then 1
		else 0
		end
	)*100.0/count(p.id_prestamo) as porcentaje_vencidos,
	
	sum(case 
	when p.estado = 'vencido' then p.monto
	else 0
	end)*100.0/sum(p.monto) as porcentaje_monto_total

from clientes as c 
inner join prestamos as p 
on c.id_cliente = p.id_cliente 
group by segmento
;

--exposicion por cliente
select 
	id_cliente,
	sum(monto) as monto_total,
	count(id_prestamo) as cantidad_prestamos
from prestamos
group by id_cliente
ORDER BY monto_total DESC
LIMIT 10;

WITH exposicion_clientes AS (

    SELECT
        id_cliente,
        SUM(monto) AS monto_total,
        COUNT(id_prestamo) AS cantidad_prestamos
    FROM prestamos
    GROUP BY id_cliente
)

SELECT
    c.id_cliente,
    c.provincia,
    c.segmento,
    c.score_crediticio,
    c.ingreso,
    e.monto_total,
    e.cantidad_prestamos,

    ROUND(
        e.monto_total * 1.0 / c.ingreso,
        2
    ) AS exposicion_ingreso

FROM exposicion_clientes AS e

INNER JOIN clientes AS c
    ON e.id_cliente = c.id_cliente

ORDER BY exposicion_ingreso DESC

LIMIT 10;



--cobranzas y saldo por préstamo
WITH pagos_por_prestamo AS (

    SELECT
        id_prestamo,
        SUM(monto_pagado) AS total_pagado,
        SUM(monto_cuota) AS total_exigible,
        COUNT(id_pago) AS cantidad_cuotas,
        SUM(
            CASE
                WHEN estado_pago = 'impago' THEN 1
                ELSE 0
            END
        ) AS cuotas_impagas

    FROM pagos

    GROUP BY id_prestamo
)

SELECT
    p.id_prestamo,
    p.id_cliente,
    p.monto AS monto_prestamo,
    pp.total_exigible,
    pp.total_pagado,
    pp.cuotas_impagas,

    ROUND(
        pp.total_pagado * 100.0 / pp.total_exigible,
        2
    ) AS porcentaje_cobranza

FROM prestamos AS p

INNER JOIN pagos_por_prestamo AS pp
    ON p.id_prestamo = pp.id_prestamo

ORDER BY porcentaje_cobranza ASC;


--orientacion mensual

SELECT
    strftime('%Y-%m', fecha_otorgamiento) AS mes,

    COUNT(id_prestamo) AS cantidad_prestamos,

    SUM(monto) AS monto_originado,

    SUM(
        CASE
            WHEN estado = 'vencido' THEN 1
            ELSE 0
        END
    ) AS cantidad_vencidos,

    SUM(
        CASE
            WHEN estado = 'vencido' THEN 1
            ELSE 0
        END
    ) * 100.0 / COUNT(id_prestamo) AS porcentaje_vencidos

FROM prestamos

GROUP BY mes

ORDER BY mes;

--cobranzas mensuales por mes de vencimiento

SELECT
    strftime('%Y-%m', fecha_vencimiento) AS mes,

    COUNT(id_pago) AS cuotas_exigibles,

    ROUND(
        SUM(monto_cuota),
        2
    ) AS monto_exigible,

    ROUND(
        SUM(monto_pagado),
        2
    ) AS monto_cobrado,

    ROUND(
        SUM(monto_pagado) * 100.0
        / SUM(monto_cuota),
        2
    ) AS porcentaje_cobranza

FROM pagos

GROUP BY mes

ORDER BY mes;

--cohortes de originacion


WITH mora_por_prestamo AS (

    SELECT
        id_prestamo,

        MAX(
            CASE
                WHEN estado_pago = 'impago'
                THEN dias_atraso
                ELSE 0
            END
        ) AS max_mora_actual

    FROM pagos

    GROUP BY id_prestamo
)

SELECT
    strftime('%Y-%m', p.fecha_otorgamiento) AS cohorte_originacion,

    COUNT(p.id_prestamo) AS prestamos_maduros,

    SUM(
        CASE
            WHEN COALESCE(m.max_mora_actual, 0) >= 30
            THEN 1
            ELSE 0
        END
    ) AS prestamos_mora_30,

    ROUND(
        SUM(
            CASE
                WHEN COALESCE(m.max_mora_actual, 0) >= 30
                THEN 1
                ELSE 0
            END
        ) * 100.0
        / COUNT(p.id_prestamo),
        2
    ) AS porcentaje_mora_30

FROM prestamos AS p

LEFT JOIN mora_por_prestamo AS m
    ON p.id_prestamo = m.id_prestamo

WHERE date(
    p.fecha_otorgamiento,
    '+90 days'
) <= '2026-07-31'

GROUP BY cohorte_originacion

ORDER BY cohorte_originacion;

-- 1. Préstamos cuyo cliente no existe
SELECT
    COUNT(*) AS prestamos_huerfanos
FROM prestamos p
LEFT JOIN clientes c
    ON p.id_cliente = c.id_cliente
WHERE c.id_cliente IS NULL;

-- 2. Pagos cuyo préstamo no existe
SELECT
    COUNT(*) AS pagos_huerfanos
FROM pagos pg
LEFT JOIN prestamos p
    ON pg.id_prestamo = p.id_prestamo
WHERE p.id_prestamo IS NULL;

-- 3. Duplicados de claves primarias
SELECT
    COUNT(*) - COUNT(DISTINCT id_pago) AS pagos_duplicados
FROM pagos;