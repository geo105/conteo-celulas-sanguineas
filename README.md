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
| Sistema completo (50 frotis PBC nunca vistos) | 40/50 | **48/50** |

YOLO v4 en prueba: AP@0.5 de 0,985 (WBC), 0,964 (RBC) y 0,969 (PLT), con ≈ 0,07 s por imagen en nuestra máquina.

**Cómo se mide.** Una detección cuenta como acierto si su centroide cae dentro de una caja anotada (emparejamiento uno a uno). Con eso se obtienen verdaderos positivos, falsos positivos y falsos negativos por clase, y de ahí precisión, *recall*, F1 y el error absoluto medio del conteo por imagen. El umbral de confianza de YOLO se elige por clase en el split de validación (máximo F1) y luego se fija para prueba. La ablación muestra que la normalización de color y de escala es lo que permite generalizar entre microscopios. Detalle completo en el [informe](informe/G8_Informe_Paper.pdf).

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
- **Leucocitos de Zheng et al.**, *Micron* (2018), Dataset 1 y 2 → `datos/WBC_Dataset1/`, `datos/WBC_Dataset2/`

Las tablas `datos/TXL-PBC/*.csv`, `datos/BCCD/anotaciones_BCCD.csv` y `datos/WBC_tipos.csv` son nuestras: indexan las imágenes y sus anotaciones.

---

**English summary.** MATLAB pipeline that counts red blood cells, white blood cells and platelets in peripheral blood smears from four microscopes and classifies each white cell. A classical branch (Reinhard color normalization, Otsu thresholds, morphology, marker-controlled watershed, k-means + SVM) is compared with a deep-learning branch (YOLO v4 with a SqueezeNet backbone for detection, transfer-learning CNN for classification) under the same evaluation protocol. On the test set YOLO v4 reaches F1 of 0.99 / 0.95 / 0.92 (WBC / RBC / PLT) and AP@0.5 of 0.985 / 0.964 / 0.969; the CNN classifies 92.9 % of white cells correctly.
