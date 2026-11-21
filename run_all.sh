#!/usr/bin/env bash
# Reproduce los resultados, tablas y figuras del artículo (≈ 17 minutos en 1 CPU).
set -euo pipefail
cd "$(dirname "$0")"

python3 src/tl_ids_hospital.py --seeds 10 --out results/resultados_sin_ip.csv
python3 src/tl_ids_hospital.py --seeds 10 --with-ip --out results/resultados_con_ip_ablacion.csv
python3 src/analisis_resultados.py
python3 src/figuras_articulo.py
echo "Listo: results/ y figures/ actualizados."
