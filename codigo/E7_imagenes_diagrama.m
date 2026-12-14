%% E7 — Imágenes de cada paso para los diagramas (frotis y leucocito)
clear, clc, close all
aqui = fileparts(mfilename('fullpath'));  if endsWith(aqui, 'live'), aqui = fileparts(aqui); end;  cd(aqui)
addpath(fullfile(aqui, 'funciones'))
raiz = fullfile(aqui, '..');  dirInt = fullfile(raiz, 'imagenes', 'intermedias', 'diagrama');
if ~exist(dirInt, 'dir'), mkdir(dirInt); end
P = parametrosFrotis();
load(fullfile(raiz, 'resultados', 'calibracion.mat'), 'ref')
g = @(nombre, img) imwrite(img, fullfile(dirInt, nombre + ".png"));
gris = @(x) im2uint8(mat2gray(x));

%% Frotis (BCCD 410: leucocito, plaquetas y glóbulos rojos)
I = imread(fullfile(raiz, 'datos', 'BCCD', 'JPEGImages', 'BloodImage_00410.jpg'));
J = normalizarColor(I, ref);
R = segmentarFrotis(J, P);
lab = rgb2lab(im2double(J));
g("F01_original", I);
g("F02_color_normalizado", J);
g("F03_plano_b", gris(R.bst));
g("F04_violeta_umbral", R.pur);
g("F05_leucocito_cierre_imfill", labeloverlay(J, R.Lw > 0, 'Colormap', [0 0 1], 'Transparency', 0.45));
g("F06_plaquetas", labeloverlay(J, R.Lp > 0, 'Colormap', [0 0.8 0], 'Transparency', 0.2));
g("F07_plano_a", gris(R.ast));
g("F08_otsu_a", R.rbc0);
g("F09_cierre_imfill_apertura", R.rbcMask);
g("F10_distancia", im2uint8(ind2rgb(gris(R.D), hot(256))));
mk = imextendedmin(-R.D, P.h);
g("F11_marcadores", labeloverlay(gris(R.D), imdilate(mk, strel('disk', 3)), 'Colormap', [1 0 0], 'Transparency', 0));
g("F12_watershed", labeloverlay(J, R.Lr, 'Transparency', 0.4));
fig = figure('Color', 'w', 'Visible', 'off');  dibujarConteo(J, R.Lr, R.Lw, R.Lp);
exportgraphics(fig, fullfile(dirInt, "F13_resultado.png"), 'Resolution', 110);  close(fig)
fprintf('Frotis 410: RBC %d, WBC %d, plaquetas %d\n', R.nR, R.nW, R.nP)

%% Leucocito (CellaVision 007, eosinófilo)
T = leerTablaWBC(fullfile(raiz, 'datos', 'WBC_tipos.csv'));
load(fullfile(raiz, 'resultados', 'wbc_clasico.mat'), 'refW')
fila = T(T.archivo == "WBC_Dataset2/007.bmp", :);
W0 = leerRecorteWBC(fila, fullfile(raiz, 'datos'), 300);
W = normalizarColor(W0, refW);
labW = rgb2lab(im2double(W));
b = suavizar(labW(:,:,3), 1);
rng(1), etB = imsegkmeans(single(b), 3, 'NumAttempts', 3);
nuc = segmentarNucleo(W);
rng(1), X3 = cat(3, suavizar(labW(:,:,1),1.5), suavizar(labW(:,:,2),1.5), suavizar(labW(:,:,3),1.5));
et4 = imsegkmeans(single(X3), 4, 'NumAttempts', 3);
cel = segmentarCelula(W, nuc);
g("W01_recorte", W0);
g("W02_color_normalizado", W);
g("W03_plano_b", gris(b));
g("W04_kmeans_b_3grupos", label2rgb(etB, 'parula'));
g("W05_nucleo", labeloverlay(W, nuc, 'Colormap', [0 1 1], 'Transparency', 0.4));
g("W06_kmeans_Lab_4grupos", label2rgb(et4, 'jet'));
g("W07_celula", labeloverlay(W, cel, 'Colormap', [1 1 0], 'Transparency', 0.6));
g("W08_nucleo_y_citoplasma", labeloverlay(W, uint8(cel) + uint8(nuc), 'Colormap', [1 0.8 0; 0 0.8 1], 'Transparency', 0.45));
disp('E7 listo')

%% Comparación por fuente: original, normalizado, clásico y YOLO (test)
load(fullfile(raiz, 'resultados', 'calibracion.mat'), 'esc')
load(fullfile(raiz, 'modelos', 'yolov4_txl.mat'), 'det')
load(fullfile(raiz, 'resultados', 'yolo_umbral.mat'), 'umbral')
[~, ~, Tte, info] = cargarTXL(fullfile(raiz, 'datos', 'TXL-PBC'));
infoTe = info(info.split == "test", :);
fuentes = ["BCCD", "BCDD", "PBC", "Raabin"];
dirFin = fullfile(raiz, 'imagenes', 'finales');
colores = {'blue', 'red', 'green'};  clases = ["WBC", "RBC", "PLT"];
for f = fuentes
    ids = find(infoTe.fuente == f);
    % frotis típico: el de número de glóbulos rojos anotados más cercano a la mediana
    nR = cellfun(@(b) size(b,1), Tte.RBC(ids));
    [~, k] = min(abs(nR - median(nR)));  i = ids(k);
    I = imread(Tte.imageFilename{i});  I = I(:,:,1:3);
    [J, s] = prepararFrotis(I, esc(f), ref, true, true);
    R = segmentarFrotis(J, P);
    g("C_" + f + "_1_original", I);
    g("C_" + f + "_2_normalizado", J);
    fig = figure('Color', 'w', 'Visible', 'off');  dibujarConteo(J, R.Lr, R.Lw, R.Lp);
    title(sprintf('Clásico: RBC %d · WBC %d · PLT %d', R.nR, R.nW, R.nP), 'FontSize', 9)
    exportgraphics(fig, fullfile(dirInt, "C_" + f + "_3_clasico.png"), 'Resolution', 110);  close(fig)
    [bb, sc, lab] = detect(det, I, Threshold = 0.1, ExecutionEnvironment = "gpu");
    Y = I;  cuenta = zeros(1,3);
    for c = 1:3
        sel = string(lab) == clases(c) & sc >= umbral(c);
        cuenta(c) = nnz(sel);
        if any(sel), Y = insertShape(Y, 'rectangle', bb(sel,:), 'Color', colores{c}, 'LineWidth', 2); end
    end
    g("C_" + f + "_4_yolo", Y);
    fprintf('%s (%s): anotado RBC %d WBC %d PLT %d | clásico %d %d %d | YOLO %d %d %d\n', f, infoTe.archivo(i), ...
        size(Tte.RBC{i},1), size(Tte.WBC{i},1), size(Tte.PLT{i},1), R.nR, R.nW, R.nP, cuenta(2), cuenta(1), cuenta(3))
end
disp('E7b listo')
