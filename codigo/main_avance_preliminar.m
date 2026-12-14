%% EL5313 Procesamiento de Imágenes Digitales 2026-2 — Grupo 8 — Proyecto 3
%  CONTEO DE GLÓBULOS ROJOS Y BLANCOS EN FROTIS DE SANGRE (avance preliminar)
%  Integrantes: Garnique Pisfil, Hideky Edu  |  Ramos Astuhuamán, George Henry
%
%  Todo con técnicas vistas en clase:
%   - Filtro gaussiano con fspecial + imfilter ................ clase 5
%   - Espacio de color CIELAB (planos a* y b*) ................. clase 11
%   - Morfología: imdilate, imclose, imopen, imfill, strel ..... clases 13-14
%   - Otsu (graythresh), k-means (imsegkmeans), regionprops .... clases 15-16
%   - Transformada de distancia + watershed con marcadores ..... clase 16
%   - Reconocimiento de patrones: características, MinMax,
%     clasificador de distancia mínima, leave-one-out,
%     matriz de confusión ...................................... clase 20
%
%  Datos (carpeta ../datos):
%   BCCD        : 364 frotis 640x480 con cajas RBC / WBC / Platelets (licencia MIT)
%   WBC_Dataset2: 100 recortes 300x300 con máscara experta y tipo de leucocito
%                 (Zheng et al., Micron 2018; imágenes del blog de CellaVision)
%   WBC_Dataset1: recortes 120x120 con otra tinción (Jiangxi Tecom)
%   curso       : blood.jpg y blood01.jpg de los scripts de clase
%
%  Salidas: ../figuras (para las diapositivas), ../imagenes/{originales,
%  intermedias, finales} y ../resultados (métricas y conteos).
%  Ejecutar todo con Run (F5) o sección por sección con Ctrl+Enter.

clear, clc, close all
aqui = fileparts(which('main_avance_preliminar.m'));
if isempty(aqui), aqui = pwd; end
cd(aqui)
addpath(fullfile(aqui, 'funciones'))
raiz   = fullfile(aqui, '..');
rutaB  = fullfile(raiz, 'datos', 'BCCD', 'JPEGImages');
rutaA  = fullfile(raiz, 'datos', 'BCCD', 'anotaciones_BCCD.csv');
rutaW2 = fullfile(raiz, 'datos', 'WBC_Dataset2');
rutaW1 = fullfile(raiz, 'datos', 'WBC_Dataset1');
rutaC  = fullfile(raiz, 'datos', 'curso');
dirFig = fullfile(raiz, 'figuras');
dirOri = fullfile(raiz, 'imagenes', 'originales');
dirInt = fullfile(raiz, 'imagenes', 'intermedias');
dirFin = fullfile(raiz, 'imagenes', 'finales');
dirRes = fullfile(raiz, 'resultados');
carpetas = {dirFig, dirOri, dirInt, dirFin, dirRes};
for k = 1:numel(carpetas)
    if ~exist(carpetas{k}, 'dir'), mkdir(carpetas{k}); end
end
exportar = @(fig, nombre) exportgraphics(fig, fullfile(dirFig, nombre), 'Resolution', 150);
leerB = @(n) imread(fullfile(rutaB, sprintf('BloodImage_%05d.jpg', n)));
leerW = @(n) leerRGB(fullfile(rutaW2, sprintf('%03d.bmp', n)));
tiposWBC = ["Neutrófilo", "Linfocito", "Monocito", "Eosinófilo", "Basófilo"];
tiposArch = ["Neutrofilo", "Linfocito", "Monocito", "Eosinofilo", "Basofilo"];   % para nombres de archivo

%% Parámetros
P.bthr     = -18;   % b* < bthr  -> violeta (núcleo de WBC o plaqueta)
P.nucMin   = 600;   % área mínima (px) de un trozo de núcleo
P.pltMin   = 60;    % área mínima de una plaqueta
P.pltMax   = 700;   % área máxima de una plaqueta
P.pltB     = -25;   % la plaqueta debe tener algún píxel con b* < pltB
P.wbcClose = 15;    % radio del cierre que une los lóbulos del núcleo
P.wbcMin   = 2000;  % área mínima de un WBC
P.excl     = 30;    % margen alrededor del WBC que no se usa para buscar RBC
P.openR    = 4;     % radio de la apertura de la máscara RBC
P.rbcSmall = 400;   % quita trozos de RBC menores a esta área
P.h        = 3;     % profundidad de los marcadores del watershed
P.rbcFrac  = 0.35;  % un RBC debe medir al menos 35 % del área mediana

%% 1) Mosaico de imágenes a tomar en cuenta
fig = figure('Color', 'w', 'Position', [40 40 1500 930]);
idsB = [0 410 300 33 100];
titB = ["Neutrófilo + RBC superpuestos", "Plaquetas sueltas", "RBC con palidez central", ...
        "Linfocito, RBC densos", "RBC aislados y en grupo"];
for j = 1:5
    im = leerB(idsB(j));
    subplot(3, 5, j), imshow(im), title(titB(j), 'FontWeight', 'normal')
    imwrite(im, fullfile(dirOri, sprintf('BCCD_%05d.jpg', idsB(j))))
end
idsW = [5 1 11 7 88];                      % un ejemplo de cada tipo (Dataset 2)
for j = 1:5
    im = leerW(idsW(j));
    subplot(3, 5, 5 + j), imshow(im), title(tiposWBC(j))
    imwrite(im, fullfile(dirOri, sprintf('WBC_D2_%03d_%s.png', idsW(j), tiposArch(j))))
end
otros = {fullfile(rutaW1, '002.bmp'), 'Otra tinción (neutrófilo)'; ...
         fullfile(rutaW1, '013.bmp'), 'Otra tinción (monocito)'; ...
         fullfile(rutaC, 'blood.jpg'), 'blood.jpg (clase 15)'; ...
         fullfile(rutaC, 'blood01.jpg'), 'blood01.jpg (clase 5)'};
for j = 1:4
    im = leerRGB(otros{j,1});
    subplot(3, 5, 10 + j), imshow(im), title(otros{j,2}, 'FontWeight', 'normal')
end
subplot(3, 5, 15), axis off
text(0, 0.5, {'Retos:', '• superposición de RBC', '• palidez central (anillos)', ...
     '• plaquetas vs. ruido', '• 5 tipos de leucocito', '• tinción variable'}, 'FontSize', 12)
exportar(fig, 'F1_mosaico.png')

%% 2) Paso a paso en un frotis (BCCD 410)
n  = 410;
im = leerB(n);
R  = segmentarFrotis(im, P);
fig = figure('Color', 'w', 'Position', [40 40 1600 560]);
subplot(2,4,1), imshow(im), title('1. Original')
subplot(2,4,2), imshow(R.bst, []), title('2. Plano b* (CIELAB)')
subplot(2,4,3), imshow(R.pur), title(sprintf('3. b* < %d: núcleos y plaquetas', P.bthr))
subplot(2,4,4), imshow(labeloverlay(im, R.Lw > 0, 'Colormap', [0 0 1], 'Transparency', 0.5))
title(sprintf('4. Cierre + imfill: WBC = %d', R.nW))
subplot(2,4,5), imshow(R.ast, []), title(sprintf('5. Plano a* (Otsu = %.1f)', R.ta))
subplot(2,4,6), imshow(R.rbcMask), title('6. RBC: cierre + imfill + apertura')
subplot(2,4,7), imshow(R.D, []), colormap(gca, hot), title('7. Transformada de distancia')
subplot(2,4,8), imshow(labeloverlay(im, R.Lr)), title(sprintf('8. Watershed: RBC = %d', R.nR))
exportar(fig, 'F2_paso_a_paso.png')
imwrite(mat2gray(R.bst), fullfile(dirInt, 'BCCD_00410_2_plano_b.png'))
imwrite(R.pur,           fullfile(dirInt, 'BCCD_00410_3_violeta.png'))
imwrite(mat2gray(R.ast), fullfile(dirInt, 'BCCD_00410_5_plano_a.png'))
imwrite(R.rbcMask,       fullfile(dirInt, 'BCCD_00410_6_mascara_RBC.png'))
imwrite(mat2gray(R.D),   fullfile(dirInt, 'BCCD_00410_7_distancia.png'))

%% 3) Resultado final: Otsu vs. k-means (BCCD 300) y finales del mosaico
fig = figure('Color', 'w', 'Position', [40 40 1400 540]);
n  = 300;
im = leerB(n);
R  = segmentarFrotis(im, P);
[Lk, nK] = segmentarRBCkmeans(im, R, P);
subplot(1,2,1), dibujarConteo(im, R.Lr, R.Lw, R.Lp)
title(sprintf('Otsu en a* + watershed: RBC %d | WBC %d | Plaq. %d', R.nR, R.nW, R.nP))
subplot(1,2,2), dibujarConteo(im, Lk, R.Lw, R.Lp)
title(sprintf('k-means (k = 3) + watershed: RBC %d', nK))
exportar(fig, 'F3_resultado_final.png')
for j = 1:numel(idsB)
    im = leerB(idsB(j));
    R  = segmentarFrotis(im, P);
    f2 = figure('Color', 'w', 'Visible', 'off');
    dibujarConteo(im, R.Lr, R.Lw, R.Lp)
    title(sprintf('RBC %d | WBC %d | Plaquetas %d', R.nR, R.nW, R.nP))
    exportgraphics(f2, fullfile(dirFin, sprintf('BCCD_%05d_conteo.png', idsB(j))), 'Resolution', 110)
    close(f2)
end

%% 4) Evaluación en las 364 imágenes contra las anotaciones de BCCD
T = readtable(rutaA, 'TextType', 'string');   % filename, cell_type, xmin, xmax, ymin, ymax
archivos = unique(T.filename);
N  = numel(archivos);
gt = zeros(N, 3);      % RBC, WBC, plaquetas anotados
pr = zeros(N, 4);      % RBC Otsu, RBC k-means, WBC, plaquetas detectados
acRo = zeros(N, 1);  acRk = zeros(N, 1);  acP = zeros(N, 1);
tic
for i = 1:N
    im = imread(fullfile(rutaB, archivos(i)));
    R  = segmentarFrotis(im, P);
    [Lk, nK] = segmentarRBCkmeans(im, R, P);
    t  = T(T.filename == archivos(i), :);
    eR = t.cell_type == "RBC";  eW = t.cell_type == "WBC";  eP = t.cell_type == "Platelets";
    gt(i,:) = [sum(eR) sum(eW) sum(eP)];
    pr(i,:) = [R.nR nK R.nW R.nP];
    cajaR = [t.xmin(eR) t.ymin(eR) t.xmax(eR) t.ymax(eR)];
    cajaP = [t.xmin(eP) t.ymin(eP) t.xmax(eP) t.ymax(eP)];
    acRo(i) = emparejarCajas(cajaR, centroides(R.Lr), 0);
    acRk(i) = emparejarCajas(cajaR, centroides(Lk), 0);
    acP(i)  = emparejarCajas(cajaP, centroides(R.Lp), 5);
    if mod(i, 50) == 0, fprintf('%d/%d imágenes (%.0f s)\n', i, N, toc), end
end
M.wbcExacto   = mean(pr(:,3) == gt(:,2));
M.rbcRecallO  = sum(acRo) / sum(gt(:,1));
M.rbcRecallK  = sum(acRk) / sum(gt(:,1));
M.rbcMediaGT  = mean(gt(:,1));
M.rbcMediaO   = mean(pr(:,1));
M.rbcMediaK   = mean(pr(:,2));
M.pltPrec     = sum(acP) / max(1, sum(pr(:,4)));
M.pltRecall   = sum(acP) / sum(gt(:,3));
M.nImagenes   = N;
writetable(table(archivos, gt(:,1), pr(:,1), pr(:,2), gt(:,2), pr(:,3), gt(:,3), pr(:,4), ...
    'VariableNames', {'archivo','RBC_anotados','RBC_otsu','RBC_kmeans','WBC_anotados', ...
    'WBC_detectados','PLT_anotadas','PLT_detectadas'}), fullfile(dirRes, 'conteo_por_imagen.csv'))
fprintf('\n--- Conteo en %d imágenes BCCD ---\n', N)
fprintf('WBC: conteo exacto en %.1f %% de las imágenes\n', 100*M.wbcExacto)
fprintf('RBC anotados encontrados (recall): Otsu %.1f %% | k-means %.1f %%\n', 100*M.rbcRecallO, 100*M.rbcRecallK)
fprintf('RBC por imagen: anotados %.1f | Otsu %.1f | k-means %.1f\n', M.rbcMediaGT, M.rbcMediaO, M.rbcMediaK)
fprintf('Plaquetas: precisión %.1f %% | recall %.1f %%\n', 100*M.pltPrec, 100*M.pltRecall)

%% 5) Leucocitos: segmentación del núcleo (Dataset 2) y Dice contra la máscara experta
C = readmatrix(fullfile(rutaW2, 'Class Labels of Dataset 2.csv'));
C = C(all(~isnan(C), 2), :);
ids = C(:,1);  y = C(:,2);
Nw = numel(ids);
valDice = zeros(Nw, 1);
[~, nombresF] = caracteristicasWBC(leerW(ids(1)), segmentarNucleo(leerW(ids(1))));
X = zeros(Nw, numel(nombresF));
for i = 1:Nw
    im  = leerW(ids(i));
    gtM = imread(fullfile(rutaW2, sprintf('%03d.png', ids(i))));
    gtN = gtM(:,:,1) == 255;                       % núcleo = 255, citoplasma = 128
    nuc = segmentarNucleo(im);
    valDice(i) = 2*nnz(nuc & gtN) / (nnz(nuc) + nnz(gtN));   % coeficiente de Dice
    X(i,:)  = caracteristicasWBC(im, nuc);
end
M.diceMedia   = mean(valDice);
M.diceMediana = median(valDice);
fprintf('\n--- Núcleo del leucocito (%d imágenes) ---\n', Nw)
fprintf('Dice: media %.3f | mediana %.3f\n', M.diceMedia, M.diceMediana)
for c = 1:5, fprintf('  %-11s n = %2d  Dice = %.3f\n', tiposWBC(c), sum(y == c), mean(valDice(y == c))), end

fig = figure('Color', 'w', 'Position', [40 40 1500 560]);
for j = 1:5
    im  = leerW(idsW(j));
    gtM = imread(fullfile(rutaW2, sprintf('%03d.png', idsW(j))));
    nuc = segmentarNucleo(im);
    d   = valDice(ids == idsW(j));
    subplot(2,5,j), imshow(im), title(tiposWBC(j))
    ov = labeloverlay(im, nuc, 'Colormap', [0 1 1], 'Transparency', 0.55);
    subplot(2,5,5+j), imshow(ov), hold on
    contour(double(gtM(:,:,1) == 255), [0.5 0.5], 'y', 'LineWidth', 1.5)
    title(sprintf('Dice = %.2f', d))
    imwrite(ov, fullfile(dirFin, sprintf('WBC_D2_%03d_nucleo.png', idsW(j))))
end
exportar(fig, 'F4_nucleos_WBC.png')

%% 6) Clasificación preliminar en 5 tipos (clase 20): distancia mínima + leave-one-out
yPred = zeros(Nw, 1);
for i = 1:Nw
    entrena = true(Nw, 1);  entrena(i) = false;    % deja una muestra fuera
    yPred(i) = clasificarDistanciaMinima(X(entrena,:), y(entrena), X(i,:));
end
M.exactitud = mean(yPred == y);
fprintf('Exactitud leave-one-out (5 clases, %d características): %.1f %%\n', size(X,2), 100*M.exactitud)
fig = figure('Color', 'w', 'Position', [40 40 620 540]);
cm = confusionchart(categorical(tiposWBC(y), tiposWBC), categorical(tiposWBC(yPred), tiposWBC), ...
    'Title', sprintf('Distancia mínima, leave-one-out: %.0f %%', 100*M.exactitud));
cm.XLabel = 'Clase predicha';
cm.YLabel = 'Clase real';
exportar(fig, 'F5_matriz_confusion.png')

%% 7) Guardar las métricas (las usan las diapositivas)
fid = fopen(fullfile(dirRes, 'metricas.txt'), 'w');
campos = fieldnames(M);
for k = 1:numel(campos), fprintf(fid, '%s = %.4f\n', campos{k}, M.(campos{k})); end
fclose(fid);
writetable(array2table(X, 'VariableNames', cellstr(nombresF)), ...
    fullfile(dirRes, 'caracteristicas_WBC.csv'))
disp('Listo: figuras en ../figuras, imágenes en ../imagenes, métricas en ../resultados')
