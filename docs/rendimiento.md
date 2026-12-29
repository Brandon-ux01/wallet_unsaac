# Rendimiento y observabilidad

- Firestore transmite cambios mediante `snapshots()` y consulta ordenada por fecha.
- La limpieza usa `WriteBatch` y evita commits vacíos.
- Cálculos de indicadores y agrupaciones mensuales se realizan en el dominio fuera de widgets.
- Open-Meteo tiene timeout de 8 segundos configurable y errores de red/HTTP/formato separados.
- Para medir en dispositivo: ejecutar `flutter run --profile`, abrir DevTools Performance y registrar frames, memoria y tiempos de carga. No se incluyen métricas medidas hasta ejecutar la evaluación en dispositivo real.
