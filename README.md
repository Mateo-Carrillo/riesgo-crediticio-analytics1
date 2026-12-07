# Análisis de Riesgo Crediticio y Cartera

**¿En qué perfiles se concentran los préstamos vencidos y cuánto pesan los atrasos prolongados?** Modelé en SQLite una cartera sintética de 9.000 préstamos y armé un tablero en Power BI. Al corte del 31 de julio de 2026 encontré dos patrones en la simulación.

- En la banda de riesgo alto, el 30,24 % de los préstamos estaba vencido. En la de riesgo bajo, el 6,95 %. La diferencia entre ambas fue de 23,29 puntos porcentuales.
- De las 699 cuotas impagas al corte, 380 acumulaban 90 días de atraso o más (54,4 %).

![Tablero de Power BI con indicadores de vencimiento y riesgo por banda de score y canal](imagenes/resumen_ejecutivo.png)

Proyecto de análisis de una cartera crediticia sintética orientado a identificar patrones de riesgo, mora, exposición y cobranzas mediante **SQL, SQLite, DBeaver y Power BI**.

> **Importante:** el dataset es sintético y fue diseñado para simular relaciones controladas entre perfil crediticio, capacidad de pago y comportamiento. Los resultados describen este escenario simulado y no deben interpretarse como conclusiones causales sobre una cartera real.

## Objetivo de negocio

El proyecto busca analizar una cartera crediticia para identificar cómo se distribuye el riesgo entre distintos perfiles de clientes y características de los préstamos.

Se estudian variables como **score crediticio, segmento, provincia, canal de originación, producto, exposición y comportamiento de pago**, con foco en **mora, vencimiento y cobranza**.

El objetivo es generar información útil para:

- detectar segmentos con mayor riesgo;
- identificar señales de deterioro de cartera;
- analizar exposición por cliente;
- comparar desempeño por canal, producto y segmento;
- monitorear originaciones y cobranzas en el tiempo;
- apoyar decisiones de originación, seguimiento y gestión de cartera.

## Dataset

El modelo contiene tres entidades principales:

| Tabla | Granularidad | Registros |
|---|---|---:|
| `clientes` | 1 fila = 1 cliente | 5.000 |
| `prestamos` | 1 fila = 1 préstamo | 9.000 |
| `pagos` | 1 fila = 1 cuota/pago observado | 53.414 |

Fecha de corte del análisis: **31/07/2026**.

### Modelo relacional

```text
CLIENTES
   1
   │
   │ N
PRÉSTAMOS
   1
   │
   │ N
PAGOS
```

Relaciones:

- `clientes.id_cliente` → `prestamos.id_cliente`
- `prestamos.id_prestamo` → `pagos.id_prestamo`

## Stack utilizado

- **SQL / SQLite**: modelado, generación del dataset, análisis y validaciones.
- **DBeaver**: administración y ejecución de consultas.
- **Power BI**: modelado analítico, medidas, visualización y dashboard.
- **DAX**: construcción de KPIs y medidas de negocio.
- **CSV**: capa de intercambio entre SQLite y Power BI.

## Metodología

El análisis se desarrolló en varias etapas.

### 1. Construcción del modelo

Se diseñó una estructura relacional de clientes, préstamos y pagos con claves primarias, claves foráneas y controles básicos de consistencia.

El dataset sintético fue generado de forma determinística para permitir reproducibilidad y para incorporar relaciones controladas entre variables de riesgo.

### 2. Análisis general de cartera

Se calcularon métricas de volumen y exposición, incluyendo:

- cantidad de préstamos;
- monto total originado;
- ticket promedio;
- distribución por estado;
- monto vencido;
- tasa de préstamos vencidos.

### 3. Segmentación de riesgo

Se analizó el comportamiento de la cartera por:

- banda de score crediticio;
- producto;
- canal de originación;
- segmento de cliente;
- exposición individual.

### 4. Análisis de mora y cobranza

Se construyeron buckets de mora actual:

- mora temprana;
- mora 30+;
- mora 60+;
- mora 90+.

También se analizaron:

- monto exigible;
- monto pagado;
- cuotas impagas;
- porcentaje de cobranza;
- mora máxima actual por préstamo.

### 5. Análisis temporal

Se analizaron:

- originaciones mensuales;
- monto originado por mes;
- cobranzas mensuales;
- porcentaje de cobranza;
- cohortes de originación con un mínimo de 90 días de maduración.

### 6. Validaciones de calidad

Antes de consumir los datos en Power BI se realizaron controles de integridad y reconciliación:

- 0 préstamos huérfanos;
- 0 pagos huérfanos;
- 0 IDs de pago duplicados;
- 9.000 préstamos reconciliados en la vista analítica;
- 53.414 cuotas/pagos reconciliados en la vista mensual de cobranzas.

## KPIs principales

Algunos indicadores generales del escenario simulado:

- **9.000 préstamos** analizados.
- **5.000 clientes**.
- **53.414 cuotas/pagos observados**.
- **17,76%** de los préstamos se encuentran en estado `vencido`.
- El monto vencido representa aproximadamente **18,5%** del monto originado.
- Monto originado total: **16.863.501.000** unidades monetarias simuladas.

## Hallazgos principales

### 1. El score crediticio es la señal de riesgo más fuerte del escenario

La tasa de préstamos vencidos disminuye de forma marcada a medida que mejora el score:

| Banda de score | % préstamos vencidos |
|---|---:|
| Riesgo alto | 30,24% |
| Riesgo medio-alto | 20,65% |
| Riesgo medio | 12,50% |
| Riesgo bajo | 6,95% |

Dentro del escenario simulado, el score presenta una fuerte capacidad para segmentar perfiles de mayor y menor riesgo.

### 2. La mora actual se concentra en los atrasos más severos

Entre las cuotas actualmente impagas se observó la siguiente distribución:

| Bucket de mora | Cuotas impagas |
|---|---:|
| Mora temprana | 99 |
| Mora 30+ | 114 |
| Mora 60+ | 106 |
| Mora 90+ | 380 |

La mora 90+ representa el grupo más grande dentro del stock actual de cuotas impagas, lo que indica una concentración relevante en atrasos severos dentro de la simulación.

### 3. El canal Web presenta una señal de riesgo superior

| Canal | % préstamos vencidos |
|---|---:|
| App | 15,61% |
| Sucursal | 17,44% |
| Televentas | 16,89% |
| Web | 21,39% |

Web muestra la mayor tasa de vencimiento del escenario. Esta relación fue parcialmente incorporada en la lógica de generación sintética, por lo que debe interpretarse como validación del escenario diseñado y no como evidencia causal del mundo real.

### 4. Producto y segmento discriminan menos que el score

Las diferencias de vencimiento entre productos y segmentos son moderadas.

Por producto:

- Personal: **19,02%**
- Adelanto: **17,91%**
- Refinanciación: **17,64%**
- Consumo: **16,44%**

Por segmento:

- Masivo: **17,68%**
- Preferencial: **18,04%**
- Premium: **17,56%**

Esto sugiere que, dentro de la simulación, estas variables aportan menor capacidad discriminante individual que el score crediticio.

### 5. Existen clientes con alta exposición relativa

Se calculó la exposición total por cliente y se comparó contra su ingreso.

Algunos clientes alcanzan una relación de exposición cercana a **7,3 veces su ingreso**.

Esta métrica se utiliza únicamente como **proxy de exposición relativa** y no debe interpretarse como un DTI formal, ya que no representa una relación estándar entre servicio mensual de deuda e ingreso mensual.

## Decisiones técnicas relevantes

### Preservación de granularidad

Una de las decisiones principales fue evitar la multiplicación de filas al relacionar préstamos con pagos.

`pagos` tiene una relación uno-a-muchos respecto de `prestamos`: un préstamo puede tener varias cuotas.

Si se realizara un `JOIN` directo y luego se calculara:

```sql
SUM(p.monto)
```

el monto del mismo préstamo se repetiría una vez por cada cuota y la exposición quedaría inflada.

Por eso, primero se agregaron los pagos a nivel préstamo:

```sql
GROUP BY id_prestamo
```

obteniendo una única fila por préstamo con métricas como:

- total exigible;
- total pagado;
- cantidad de cuotas;
- cuotas impagas;
- mora máxima actual.

Recién después ese resultado se unió con `prestamos`.

Este patrón permite preservar la granularidad correcta y evitar doble contabilización.

### Uso de CTEs

Se utilizaron CTEs para resolver etapas intermedias del análisis y hacer explícita la granularidad de cada resultado.

Por ejemplo, para analizar exposición por cliente se agregaron primero los préstamos a nivel `id_cliente` y luego se enriqueció el resultado con información demográfica y crediticia.

El objetivo no fue utilizar CTEs por complejidad sintáctica, sino separar responsabilidades y reducir errores en consultas con múltiples relaciones.

### Métricas por cantidad y por monto

Siempre que fue relevante se analizaron ambas perspectivas:

- porcentaje de préstamos vencidos;
- porcentaje de monto vencido.

Esto evita concluir únicamente por cantidad de operaciones cuando los tickets pueden ser diferentes.

### `LEFT JOIN` y preservación del universo

Se utilizó `LEFT JOIN` cuando era necesario conservar todos los registros de la tabla principal aunque no existiera una coincidencia en la tabla relacionada.

Por ejemplo, en la vista analítica de préstamos se conservan también préstamos sin pagos observados, asignando valores nulos o cero según corresponda.

### Vistas para Power BI

Se creó una vista principal, `vw_prestamos_analitica`, con granularidad:

> **1 fila = 1 préstamo**

La vista integra información del cliente, características del préstamo y métricas agregadas de pagos.

Esto permite consumir una tabla analítica consistente desde Power BI sin volver a reconstruir joins complejos en la capa de visualización.

También se generaron vistas auxiliares para originaciones y cobranzas mensuales.

## Dashboard de Power BI

El dashboard se divide en tres páginas principales.

### 1. Resumen Ejecutivo

Incluye:

- monto originado;
- total de préstamos;
- tasa de vencimiento;
- mora 30+ actual;
- tasa de cobranza;
- porcentaje de monto vencido;
- riesgo por banda de score;
- riesgo por canal.

![Resumen Ejecutivo](images/resumen_ejecutivo.png)

### 2. Riesgo y Mora

Incluye:

- mora por score;
- distribución por bucket de atraso;
- tasa de vencimiento por segmento;
- tasa de vencimiento por producto.

![Riesgo y Mora](images/riesgo_mora.png)

### 3. Evolución Temporal

Incluye:

- cantidad de originaciones por mes;
- monto originado mensual;
- porcentaje de cobranza mensual;
- análisis de cohortes de originación.

![Evolución Temporal](images/evolucion_temporal.png)

## Limitaciones

El proyecto fue diseñado como un caso de portfolio y presenta limitaciones que deben considerarse al interpretar los resultados.

### Dataset sintético

Los datos no pertenecen a una institución financiera real.

Las relaciones entre algunas variables —por ejemplo score, canal y probabilidad de vencimiento— fueron incorporadas deliberadamente en la generación del dataset.

Por lo tanto, los análisis permiten validar y explorar el escenario diseñado, pero no demostrar relaciones causales reales.

### Comportamiento de pagos simplificado

Se observan hasta seis cuotas por préstamo dentro del generador, incluso cuando el plazo contractual puede ser mayor.

Por eso, el historial no representa el ciclo de vida completo de todas las operaciones.

### Estado del préstamo y comportamiento de pago

Parte del comportamiento de pagos fue generado utilizando información del estado del préstamo. En una implementación más robusta, sería preferible generar primero el historial de pagos y derivar posteriormente el estado crediticio a partir de ese comportamiento.

### Cohortes

El análisis de cohortes utiliza préstamos con al menos 90 días de maduración y observa su mora actual.

No corresponde a un vintage bancario completo, ya que no se dispone de snapshots históricos mensuales del estado de cada operación.

### Exposición / ingreso

La relación `exposición / ingreso` es una métrica proxy diseñada para comparar clientes dentro del escenario.

No equivale a un DTI formal ni a una métrica regulatoria de endeudamiento.

## Estructura del repositorio

```text
riesgo-crediticio-analytics/
│
├── README.md
│
├── data/
│   └── README.md
│
├── sql/
│   ├── 01_generacion_dataset.sql
│   ├── 02_analisis_cartera.sql
│   └── 03_views_powerbi.sql
│
├── powerbi/
│   └── cartera_crediticia.pbix
│
└── images/
    ├── resumen_ejecutivo.png
    ├── riesgo_mora.png
    └── evolucion_temporal.png
```

## Reproducción del proyecto

1. Crear una base SQLite.
2. Ejecutar `sql/01_generacion_dataset.sql` para construir y poblar las tablas.
3. Ejecutar `sql/02_analisis_cartera.sql` para reproducir los principales análisis.
4. Ejecutar `sql/03_views_powerbi.sql` para crear las vistas analíticas.
5. Exportar desde DBeaver las tablas/vistas utilizadas por Power BI a CSV.
6. Importar los archivos en Power BI.
7. Verificar la configuración regional de las columnas decimales para evitar errores de interpretación del separador decimal.
8. Abrir `powerbi/cartera_crediticia.pbix` para explorar el dashboard.

## Qué demuestra este proyecto

El proyecto busca demostrar capacidad para:

- modelar y consultar datos relacionales;
- entender y controlar la granularidad de los datos;
- construir KPIs de negocio con SQL y DAX;
- detectar riesgos de doble contabilización en joins uno-a-muchos;
- analizar riesgo crediticio, mora, exposición y cobranza;
- realizar controles de calidad e integridad;
- transformar resultados técnicos en visualizaciones ejecutivas;
- comunicar hallazgos y limitaciones de forma transparente.

## Próximas mejoras posibles

Con datos más completos, el análisis podría extenderse con:

- snapshots históricos mensuales;
- vintage curves reales;
- roll rates entre buckets de mora;
- ingresos y egresos mensuales para un DTI formal;
- límites crediticios y utilización;
- variables de rentabilidad;
- pérdida esperada mediante PD, LGD y EAD correctamente definidas;
- modelos estadísticos o de machine learning con validación fuera de muestra.

---

**Proyecto desarrollado como caso de portfolio de análisis de datos y riesgo crediticio.**
