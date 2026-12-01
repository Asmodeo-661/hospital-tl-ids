# hospital-tl-ids

**Transfer-learning-based intrusion detection on hospital network flows** — code, data and results of the article
*Evaluating Transfer Learning for Zero-Day Intrusion Detection under Label Scarcity in Hospital Network Traffic *.

> **EN —** Reproducible code and data for adapting the five-stage transfer-learning IDS framework of Rodríguez et al. (2022)
> to a hospital network-flow dataset (`hospital.csv`, 100,000 flows, 5 attack families). Zero-day attacks are evaluated with
> leave-one-family-out validation, label scarcity is varied (100/500/2000 target flows), and results are averaged over 10 seeds.

## Resumen

Se adapta el framework de cinco etapas de Rodríguez et al. (2022) —preprocesamiento y aprendizaje en el dominio origen,
preprocesamiento del dominio objetivo, transferencia con base congelada y detección— a un conjunto de flujos de red
hospitalarios. Cada una de las 5 familias de ataque se trata como *zero-day* (se excluye de todo el entrenamiento), el destino
solo dispone de 100, 500 o 2000 flujos etiquetados, y se comparan cuatro modelos: **TL** (base congelada + cabeza nueva),
**Scratch** (misma arquitectura sin transferencia), **Random Forest** y **Source-only** (modelo base sin adaptar).
Las direcciones IP se **excluyen** de los modelos principales porque revelan la etiqueta (fuga de información); su efecto se
mide en una ablación.

## Estructura del repositorio

```
hospital-tl-ids/
├── data/
│   ├── hospital.csv                      # 100 000 flujos, 13 columnas (ver data/README.md)
│   └── README.md                         # diccionario de datos y advertencias
├── src/
│   ├── tl_ids_hospital.py                # experimento: entrenamiento y evaluación (etapas 1–5)
│   ├── analisis_resultados.py            # tablas, pruebas estadísticas, techo de detectabilidad
│   └── figuras_articulo.py               # figuras del artículo (inglés, 14 pt, 400 ppp)
├── results/
│   ├── resultados_sin_ip.csv             # métricas por semilla, familia, n_t, modelo y prueba
│   ├── resultados_sin_ip_categorias.csv  # detección por categoría (normal / familia de ataque)
│   ├── resultados_con_ip_ablacion.csv    # ablación: modelos que sí usan direcciones IP
│   └── tablas.json                       # tablas agregadas que usa el artículo
├── figures/                              # fig1 … fig6 (PNG, 400 ppp)
├── run_all.sh                            # reproduce todo, de extremo a extremo
├── requirements.txt / requirements-tested.txt
├── CITATION.cff
├── LICENSE
└── README.md
```

## Instalación

Probado con Python 3.12.3 (ver `requirements-tested.txt`; `requirements.txt` fija solo versiones mínimas).

```bash
python3 -m venv .venv && source .venv/bin/activate      # en Windows: .venv\Scripts\activate
pip install -r requirements.txt
```

## Reproducir los resultados

```bash
bash run_all.sh
```

Equivale a:

```bash
python3 src/tl_ids_hospital.py --seeds 10 --out results/resultados_sin_ip.csv                 # ≈ 13 min (1 CPU)
python3 src/tl_ids_hospital.py --seeds 10 --with-ip --out results/resultados_con_ip_ablacion.csv   # ≈ 4 min
python3 src/analisis_resultados.py                                                            # tablas.json
python3 src/figuras_articulo.py                                                               # figures/
```

Los resultados son **deterministas**: repetir una corrida con las mismas semillas reproduce las métricas con diferencia
máxima de 0.0 (verificado). Las semillas controlan la partición origen/destino, el muestreo de las etiquetas y la
inicialización de los modelos.

## Diseño experimental

| Elemento | Valor |
|---|---|
| Datos | `hospital.csv`: 92 % tráfico normal, 8 % ataques (port_scan, brute_force, syn_flood, udp_flood, exfiltracion) |
| Zero-day | *leave-one-family-out*: cada familia se excluye por completo del entrenamiento |
| Origen / destino | partición aleatoria 50 % / 50 % del mismo conjunto |
| Etiquetas del destino | n_t = 100, 500 y 2000 flujos (50/50, solo familias conocidas) |
| Variables | 14 variables de flujo (one-hot, log, estandarización); **sin direcciones IP** |
| Modelos | TL (base 64-32 congelada + cabeza 48-24-12), Scratch, Random Forest (200 árboles), Source-only |
| Repeticiones | 10 semillas; diferencias pareadas, IC 95 %, Wilcoxon, corrección de Holm |
| Evaluación | exactitud, precisión, recall, F1, FPR; precisión ajustada a la prevalencia real (8 %) |

## Resultados principales (n_t = 2000, media de 10 semillas)

**Solo zero-day**

| Modelo | Exactitud | Recall | F1 | FPR |
|---|---|---|---|---|
| Source-only | 0.639 | 0.277 | 0.357 | 0.000 |
| Scratch (sin transferencia) | 0.625 | 0.420 | 0.484 | 0.169 |
| Random Forest | 0.645 | 0.327 | 0.407 | 0.036 |
| **TL (propuesto)** | 0.708 | 0.487 | 0.584 | 0.072 |

**Conocidas + zero-day**

| Modelo | Exactitud | Recall | F1 | FPR |
|---|---|---|---|---|
| Source-only | 0.755 | 0.510 | 0.667 | 0.000 |
| Scratch (sin transferencia) | 0.715 | 0.600 | 0.673 | 0.170 |
| Random Forest | 0.750 | 0.535 | 0.672 | 0.035 |
| **TL (propuesto)** | 0.772 | 0.615 | 0.724 | 0.070 |

- ΔF1 de TL frente a Scratch en zero-day: **+0.100** (IC 95 % [0.034; 0.167]); frente a Random Forest: **+0.177**.
- Con 100 flujos etiquetados no hay ventaja de TL; la ventaja crece con 500 y 2000 flujos.
- **Techo de detectabilidad:** incluso con todas las familias conocidas, un Random Forest alcanza solo 70.9 % de recall (FPR 0.06 %): cerca del 29 % de los ataques es indistinguible del tráfico normal con variables de flujo.
- **Fuga por IP:** al incluir direcciones IP, el F1 zero-day sube a 0.86–0.89 con FPR cero en todos los modelos, sin reflejar detección de comportamiento.

## Limitaciones (resumen)

- Origen y destino provienen del **mismo** conjunto: se mide transferencia bajo escasez de etiquetas, no entre dominios distintos.
- El conjunto parece **sintético o simulado** (ver `data/README.md`); los resultados no deben extrapolarse a redes reales.
- Se usa un **perceptrón multicapa** (scikit-learn) en lugar de la CNN del artículo base.
- No se ajustaron hiperparámetros ni el umbral de decisión (0.5).

## Cómo citar

Si usas este código o estos datos, cita el artículo: **[COMPLETAR: autores, año, título, revista, DOI]**.
Ver también `CITATION.cff`. El framework base es:

> Rodríguez, E., Valls, P., Otero, B., Costa, J. J., Verdú, J., Pajuelo, M. A., & Canal, R. (2022). Transfer-learning-based
> intrusion detection framework in IoT networks. *Sensors, 22*(15), 5621. https://doi.org/10.3390/s22155621

## Licencia

El **código** se distribuye bajo licencia MIT (ver `LICENSE`; ajusta el titular y la licencia si lo prefieres).
La licencia de los **datos** (`data/hospital.csv`) debe definirla el autor: **Jusue Huaman Yauricasa**.
