# Conteo de glóbulos rojos, leucocitos y plaquetas: procesamiento clásico frente a YOLO

Sistema que recibe un frotis de sangre periférica y entrega el número de glóbulos rojos (RBC), leucocitos (WBC) y plaquetas (PLT), el tipo de cada leucocito y la fórmula leucocitaria. Compara dos ramas con **el mismo protocolo de evaluación** en imágenes de cuatro microscopios distintos:

- **Clásica:** normalización de color de Reinhard en CIELAB, calibración de escala por fuente, umbrales de Otsu en los canales *b\** y *a\**, morfología matemática y *watershed* con marcadores. Para el leucocito, núcleo y citoplasma segmentados con *k-means* y 12 características invariantes a la escala, clasificadas con SVM.
- **Aprendizaje profundo:** detector **YOLO v4** con SqueezeNet (preentrenada en ImageNet) como extractor de características para contar, y una **CNN con *transfer learning*** para clasificar el tipo de leucocito.

Proyecto final del curso EL5313 Procesamiento de Imágenes Digitales (UTEC, 2026-2). Implementado íntegramente en MATLAB.

**Autores:** Hideky Edu Garnique Pisfil · George Henry Ramos Astuhuamán

![Resultado del sistema completo](imagenes/finales/sistema_PBC.png)

## Resultados (conjunto de prueba)

| Métrica | Clásico | Aprendizaje profundo |
|---|---|---|
| F1 leucocitos (126 frotis) | 0,97 | **0,99** (YOLO v4) |
| F1 glóbulos rojos | 0,83 | **0,95** |
| F1 plaquetas | 0,65 | **0,92** |
| Tipo de leucocito (267 células) | 81,6 % (SVM) | **92,9 %** (CNN) |
| Sistema completo: tipo de leucocito en 50 frotis de PBC nunca vistos¹ | 40/50 | **48/50** |

¹ En las dos columnas el tipo lo da la misma CNN; cambia el recorte del leucocito: el de la segmentación clásica (izquierda) o la caja de YOLO (derecha). La CNN se entrenó con la caja del experto, y el recorte de YOLO se le parece más.

YOLO v4 en prueba: AP@0.5 de 0,985 (WBC), 0,964 (RBC) y 0,969 (PLT), con ≈ 0,07 s por imagen en nuestra máquina.

**Qué tan seguras son las diferencias.** Con *bootstrap* por imagen, el F1 de YOLO tiene intervalos de confianza al 95 % de 0,98–1,00 (WBC), 0,94–0,96 (RBC) y 0,84–0,98 (PLT), y su ventaja sobre el método clásico es significativa en las tres clases, incluso en leucocitos (diferencia 0,019, IC 0,004–0,037). El intervalo de plaquetas es ancho porque en prueba solo hay 49 anotadas ([bootstrap_F1.csv](resultados/bootstrap_F1.csv)).

**Cómo se mide.** Una detección cuenta como acierto si su centroide cae dentro de una caja anotada (con 5 px de margen solo para plaquetas, por su tamaño). El emparejamiento es uno a uno: cada centroide toma la primera caja libre que lo contiene. Con eso se obtienen verdaderos positivos, falsos positivos y falsos negativos por clase, y de ahí precisión, *recall*, F1 y el error absoluto medio del conteo por imagen. El umbral de confianza de YOLO se elige por clase en el split de validación (máximo F1) y luego se fija para prueba. Es un criterio más permisivo que IoU ≥ 0,5, adecuado para contar.

**Ablación del método clásico.** La calibración de escala es decisiva en BCDD, cuyos glóbulos rojos son más pequeños: sin ella, su F1 cae de 0,77 a 0,62. La normalización de color ayuda sobre todo a los leucocitos (0,97 → 0,95 en total; 0,98 → 0,93 en Raabin). En plaquetas el efecto se invierte: sin normalizar color el F1 sube de 0,65 a 0,70, con solo 49 plaquetas en prueba ([clasico_txl_resumen.csv](resultados/clasico_txl_resumen.csv)). Detalle completo en el [informe](informe/G8_Informe_Paper.pdf).

## Estructura

```
├── codigo/
│   ├── live/                 Live Scripts (.mlx): principal y experimentos E1–E8
│   ├── E1_clasico_txl.m      Conteo clásico y ablación
│   ├── E2_yolo_entrenar.m    Entrenamiento de YOLO v4 (SqueezeNet) en TXL-PBC
│   ├── E3_yolo_evaluar.m     Umbral por clase en validación, métricas y AP@0.5 en prueba
│   ├── E4_wbc_clasico.m      Leucocito: segmentación k-means + características + SVM
│   ├── E5_wbc_cnn.m          Leucocito: CNN con transfer learning
│   ├── E6_sistema_completo.m Detección + clasificación sobre frotis completos
│   ├── E7_, E8_ …            Figuras del método y plaquetas con top-hat
│   ├── G8_Proyecto_Final.m   Versión en texto del Live Script principal
│   ├── main_avance_preliminar.m  Avance preliminar del curso (solo técnicas clásicas)
│   ├── info_entorno.m        Registra versión de MATLAB, toolboxes y GPU en resultados/entorno.txt
│   ├── R_exportar.m          Genera los Live Scripts y su exportación a HTML/PDF
│   └── funciones/            Segmentación, watershed, emparejamiento de cajas, métricas
├── modelos/                  yolov4_txl.mat y cnn_wbc.mat entrenados
├── resultados/               Tablas CSV de métricas y registros de cada experimento
├── figuras/, imagenes/       Figuras del informe y resultados intermedios y finales
├── informe/                  Informe tipo paper (PDF) y su fuente LaTeX
└── datos/                    Solo los índices CSV; las imágenes se descargan aparte
```

## Cómo reproducir

Requiere MATLAB R2026a con Image Processing, Computer Vision, Deep Learning, Statistics and Machine Learning y Parallel Computing Toolbox (GPU opcional para entrenar YOLO).

1. Descarga los datasets (abajo) dentro de `datos/`, respetando las carpetas de los CSV.
2. Abre `codigo/live/G8_Proyecto_Final.mlx` y ejecútalo (≈ 5 min con los modelos ya entrenados).
3. Para rehacer todo, en orden: `E1` → `E2` (≈ 62 min en GPU) → `E3` → `E4` → `E5` → `E6` → `E7` → `E8`.

## Datos

No se incluyen las imágenes; cada dataset se descarga de su fuente original:

- **TXL-PBC** — Gan, Li y Wang, *Scientific Data* 12, 1694 (2025). https://github.com/lugan113/TXL-PBC_Dataset (licencia MIT) → `datos/TXL-PBC/`
- **BCCD** — https://github.com/Shenggan/BCCD_Dataset (licencia MIT) → `datos/BCCD/`
- **Leucocitos de Zheng et al.**, *Micron* (2018). https://github.com/zxaoyou/segmentation_WBC (licencia GPL-3.0), Dataset 1 y 2 → `datos/WBC_Dataset1/`, `datos/WBC_Dataset2/`

Las figuras de `figuras/`, `imagenes/` e `informe/` muestran frotis y leucocitos de estos datasets (con nuestras anotaciones y resultados encima); los derechos de las fotos originales son de sus autores.

Las tablas `datos/TXL-PBC/*.csv`, `datos/BCCD/anotaciones_BCCD.csv` y `datos/WBC_tipos.csv` son nuestras: indexan las imágenes y sus anotaciones.

## Licencia

El código está bajo licencia [MIT](LICENSE). Las fotos de los datasets que aparecen en las figuras conservan las licencias de sus fuentes (ver Datos).

---

**English summary.** MATLAB pipeline that counts red blood cells, white blood cells and platelets in peripheral blood smears from four microscopes and classifies each white cell. A classical branch (Reinhard color normalization, Otsu thresholds, morphology, marker-controlled watershed, k-means + SVM) is compared with a deep-learning branch (YOLO v4 with a SqueezeNet backbone for detection, transfer-learning CNN for classification) under the same evaluation protocol. On the test set YOLO v4 reaches F1 of 0.99 / 0.95 / 0.92 (WBC / RBC / PLT) and AP@0.5 of 0.985 / 0.964 / 0.969; the CNN classifies 92.9 % of white cells correctly. Code under MIT license.
