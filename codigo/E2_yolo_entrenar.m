%% E2 — Detector de deep learning: YOLO v4 entrenado en TXL-PBC
% Clase 21 (deep learning): CNN preentrenada en ImageNet (SqueezeNet) como
% extractor de características + cabeza de detección YOLO v4.
% Entrena con el split "train" de TXL-PBC (882 frotis de BCCD, BCDD, PBC y
% Raabin-WBC). La evaluación (E3) usa el mismo split "test" que el método clásico.
clear, clc, close all
aqui = fileparts(mfilename('fullpath'));  if endsWith(aqui, 'live'), aqui = fileparts(aqui); end;  cd(aqui)
addpath(fullfile(aqui, 'funciones'))
raiz = fullfile(aqui, '..');
dirTXL = fullfile(raiz, 'datos', 'TXL-PBC');
dirMod = fullfile(raiz, 'modelos');  if ~exist(dirMod, 'dir'), mkdir(dirMod); end
rng(0)

[Ttr, Tval] = cargarTXL(dirTXL);
clases = ["WBC", "RBC", "PLT"];
inputSize = [512 512 3];

dsTr  = combine(imageDatastore(Ttr.imageFilename),  boxLabelDatastore(Ttr(:, 2:4)));
dsVal = combine(imageDatastore(Tval.imageFilename), boxLabelDatastore(Tval(:, 2:4)));

%% Cajas ancla (k-means sobre el tamaño de las cajas, ya redimensionadas)
dsAncla = transform(dsTr, @(d) redimensionarDatos(d, inputSize));
[anclas, iouMedio] = estimateAnchorBoxes(dsAncla, 6);
[~, orden] = sort(anclas(:,1) .* anclas(:,2), 'descend');
anclas = anclas(orden, :);
cajasAncla = {anclas};   % una cabeza de detección (stride 16) con 6 anclas
fprintf('IoU medio de las anclas: %.2f\n', iouMedio)

%% Red: SqueezeNet (ImageNet) + cabeza YOLO v4
% SqueezeNet reduce el tamaño con pooling sin relleno, así que sus mapas de 1/8 y
% 1/16 no calzan para dos escalas; usamos una cabeza en fire9 (1/16) con entrada 512.
base = imagePretrainedNetwork("squeezenet");
det = yolov4ObjectDetector(base, clases, cajasAncla, ...
    DetectionNetworkSource = "fire9-concat", InputSize = inputSize);

%% Entrenamiento en la GPU
dsEntr = transform(transform(dsTr, @aumentarDatos), @(d) redimensionarDatos(d, inputSize));
opciones = trainingOptions("adam", ...
    InitialLearnRate = 1e-3, LearnRateSchedule = "piecewise", ...
    LearnRateDropPeriod = 35, LearnRateDropFactor = 0.1, ...
    MiniBatchSize = 8, MaxEpochs = 50, ...
    BatchNormalizationStatistics = "moving", ExecutionEnvironment = "gpu", ...
    Shuffle = "every-epoch", VerboseFrequency = 50, Plots = "none", ...
    CheckpointPath = tempdir);
tic
[det, infoEntr] = trainYOLOv4ObjectDetector(dsEntr, det, opciones);
tEntr = toc;
fprintf('Entrenamiento: %.1f min\n', tEntr/60)
save(fullfile(dirMod, 'yolov4_txl.mat'), 'det', 'infoEntr', 'cajasAncla', 'inputSize', 'tEntr')
disp('Modelo guardado en ../modelos/yolov4_txl.mat')
