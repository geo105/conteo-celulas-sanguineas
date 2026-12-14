%% Conteo de glóbulos rojos, blancos y plaquetas en frotis de cuatro microscopios
% *Procesamiento clásico de imágenes frente a deep learning, evaluados con el mismo test*
%
% Grupo 8 · Hideky Edu Garnique Pisfil · George Henry Ramos Astuhuamán
%
% EL5313 Procesamiento de Imágenes Digitales · Prof. Pedro Crisóstomo · UTEC, 2026-2
%
% Este Live Script reproduce el proyecto de principio a fin con los modelos ya
% entrenados (|modelos/|): muestra cada paso del método clásico con su imagen,
% evalúa el método clásico y YOLO v4 en el mismo test de 126 frotis de 4
% microscopios, clasifica los leucocitos con características clásicas y con una
% CNN, y arma el sistema completo hasta la fórmula leucocitaria.
%
% Los experimentos largos están en scripts aparte: |E1_clasico_txl| (conteo y
% ablación), |E2_yolo_entrenar| (62 min en GPU), |E3_yolo_evaluar|,
% |E4_wbc_clasico|, |E5_wbc_cnn|, |E6_sistema_completo|, |E7_imagenes_diagrama| y
% |E8_plaquetas_tophat|. Las funciones están en |codigo/funciones/|.

%% 0. Entorno
clear, close all, clc
aqui = fileparts(mfilename('fullpath'));
if endsWith(aqui, 'live'), aqui = fileparts(aqui); end
if ~isfolder(fullfile(aqui, 'funciones')), aqui = pwd; end           % al exportar, MATLAB ejecuta una copia temporal
if ~isfolder(fullfile(aqui, 'funciones')), aqui = fileparts(pwd); end
cd(aqui), addpath(fullfile(aqui, 'funciones'))
raiz   = fullfile(aqui, '..');
dirTXL = fullfile(raiz, 'datos', 'TXL-PBC');
dirRes = fullfile(raiz, 'resultados');
dirFig = fullfile(raiz, 'figuras', 'paper');
if ~exist(dirFig, 'dir'), mkdir(dirFig); end
guardar  = @(fig, nombre) exportgraphics(fig, fullfile(dirFig, nombre), 'Resolution', 300);
guardarV = @(fig, nombre) exportgraphics(fig, fullfile(dirFig, nombre), 'ContentType', 'vector');
fuentes = ["BCCD", "BCDD", "PBC", "Raabin"];
clases  = ["WBC", "RBC", "PLT"];
tipos   = ["Neutrófilo", "Linfocito", "Monocito", "Eosinófilo", "Basófilo"];
P = parametrosFrotis();
fprintf('MATLAB %s · GPU: %s\n', version, gpuDevice().Name)

%% 1. Datos
% *Frotis completos (contar).* TXL-PBC (Gan et al., _Scientific Data_, 2025)
% reanota con un mismo criterio cuatro bases públicas: BCCD, BCDD, PBC y
% Raabin-WBC. Cada glóbulo rojo (RBC), leucocito (WBC) y plaqueta (PLT) tiene su
% caja. El BCCD original deja muchos glóbulos rojos sin anotar; TXL-PBC los anota
% todos, así que la precisión del conteo sí se puede medir.
[Ttr, Tval, Tte, info] = cargarTXL(dirTXL);
infoTr = info(info.split == "train", :);
infoTe = info(info.split == "test", :);
disp(pivot(info, Rows = "fuente", Columns = "split"))
todas = [Ttr; Tval; Tte];
nCajas = cellfun(@(c) sum(cellfun(@(b) size(b,1), todas.(c))), cellstr(clases));
fprintf('Cajas anotadas: WBC %d | RBC %d | PLT %d | total %d\n', nCajas, sum(nCajas))
%%
% *Leucocitos recortados (clasificar).* 900 leucocitos de 5 tipos: PBC (100 por
% tipo), CellaVision (Dataset 2) y Jiangxi (Dataset 1) de Zheng et al. (2018),
% estos dos con máscaras de núcleo y citoplasma marcadas por expertos.
W = leerTablaWBC(fullfile(raiz, 'datos', 'WBC_tipos.csv'));
W.tipo = categorical(W.clase, 1:5, tipos);
disp(pivot(W, Rows = "tipo", Columns = "fuente"))

%% 2. Preparación: color (Reinhard) y escala por fuente
% Cada laboratorio tiñe y fotografía distinto. Para usar *los mismos umbrales en
% los cuatro microscopios* se normaliza el color en CIELAB (clase 11) con el método
% de Reinhard: cada canal se lleva a la media y desviación de una referencia
% (10 frotis de BCCD):
%
% $$\hat{x}_c = \frac{x_c-\mu_c}{\sigma_c}\,\sigma_c^{\mathrm{ref}} + \mu_c^{\mathrm{ref}}, \qquad c \in \{L^*, a^*, b^*\}$$
%
% Además, la imagen se reescala para que un glóbulo rojo mida unos 100 px, con
% el tamaño mediano de los glóbulos rojos anotados en el split de entrenamiento
% de cada fuente (equivale a conocer los µm/px de cada microscopio):
%
% $$s_f = \frac{100}{\mathrm{mediana}\{d_{\mathrm{RBC}}\}_f}$$
ref = referenciaColor(fullfile(raiz, 'datos', 'BCCD', 'JPEGImages'));
esc = escalaPorFuente(Ttr, infoTr);
disp(table(fuentes', arrayfun(@(f) esc(f), fuentes'), 'VariableNames', {'fuente', 'factorEscala'}))
%%
% Un frotis típico de cada fuente (el de número de glóbulos rojos más cercano a
% la mediana del test), antes y después de la preparación:
idxTipico = zeros(1, 4);
fig = figure('Color', 'w', 'Position', [50 50 1200 600]);
tl = tiledlayout(fig, 2, 4, 'TileSpacing', 'tight', 'Padding', 'tight');
for k = 1:4
    ids = find(infoTe.fuente == fuentes(k));
    nR = cellfun(@(b) size(b,1), Tte.RBC(ids));
    [~, j] = min(abs(nR - median(nR)));  idxTipico(k) = ids(j);
    I = imread(Tte.imageFilename{idxTipico(k)});  I = I(:,:,1:3);
    J = prepararFrotis(I, esc(fuentes(k)), ref, true, true);
    nexttile(tl, k),     imshow(I), title(sprintf('%s · %d×%d px', fuentes(k), size(I,2), size(I,1)), 'FontSize', 14, 'FontWeight', 'normal')
    nexttile(tl, k + 4), imshow(J), title(sprintf('normalizado · ×%.2f', esc(fuentes(k))), 'FontSize', 14, 'FontWeight', 'normal')
end
guardar(fig, 'fig_fuentes.png')

%% 3. Método clásico paso a paso: leucocitos, plaquetas y glóbulos rojos
% Se usa el frotis 410 de BCCD (un neutrófilo, plaquetas y glóbulos rojos que
% se tocan). |segmentarFrotis| devuelve todas las imágenes intermedias.
%
% * *b\* < −18* (umbral fijo): el núcleo violeta tiene b* muy negativo. No se usa
% Otsu porque el violeta es muy poco de la imagen.
% * *Cierre (disco 15) + imfill* (clases 13-14): une los lóbulos del neutrófilo.
% * *Plaquetas*: manchas pequeñas, violeta intenso (b* < −25), solidez ≥ 0,8,
% lejos del leucocito y sobre el fondo.
% * *Otsu en a\** (clase 15): fondo gris (a* ≈ 0) frente a glóbulo rosado (a* > 0).
% * *Cierre + imfill + apertura*: cierra el anillo del glóbulo, rellena su centro
% claro y corta puentes delgados.
% * *Distancia + watershed con marcadores* (clase 16): |imextendedmin| (h = 3)
% deja un marcador por glóbulo e |imimposemin| evita la sobresegmentación.
I0 = imread(fullfile(raiz, 'datos', 'BCCD', 'JPEGImages', 'BloodImage_00410.jpg'));
J0 = normalizarColor(I0, ref);
R0 = segmentarFrotis(J0, P);
mk = imextendedmin(-R0.D, P.h);
gris = @(x) mat2gray(x);
pasos = { I0, '1 Original'; J0, '2 Color normalizado'; gris(R0.bst), '3 Plano b*'; ...
    R0.pur, '4 b* < −18'; labeloverlay(J0, R0.Lw > 0, 'Colormap', [0 0 1], 'Transparency', 0.45), '5 Cierre + imfill (WBC)'; ...
    labeloverlay(J0, imdilate(R0.Lp > 0, strel('disk', 3)), 'Colormap', [0 0.8 0], 'Transparency', 0.1), '6 Plaquetas (4 reglas)'; ...
    gris(R0.ast), '7 Plano a*'; R0.rbc0, '8 Otsu en a*'; R0.rbcMask, '9 Cierre + imfill + apertura'; ...
    ind2rgb(im2uint8(gris(R0.D)), hot(256)), '10 Distancia'; labeloverlay(im2uint8(gris(R0.D)), imdilate(mk, strel('disk', 4)), 'Colormap', [1 0 0], 'Transparency', 0), '11 Marcadores (h = 3)'; ...
    labeloverlay(J0, R0.Lr, 'Transparency', 0.4), '12 Watershed'};
fig = figure('Color', 'w', 'Position', [50 50 1400 800]);
tl = tiledlayout(fig, 3, 5, 'TileSpacing', 'tight', 'Padding', 'tight');
for k = 1:size(pasos, 1)
    nexttile(tl), imshow(pasos{k,1}), title(pasos{k,2}, 'FontSize', 15, 'FontWeight', 'normal')
end
nexttile(tl, [1 3]), dibujarConteo(J0, R0.Lr, R0.Lw, R0.Lp)
title(sprintf('13 Resultado: %d RBC · %d WBC · %d plaquetas', R0.nR, R0.nW, R0.nP), 'FontSize', 15, 'FontWeight', 'normal')
guardar(fig, 'fig_pasos_frotis.png')

%% 4. Evaluación del método clásico en test (126 frotis, 4 fuentes)
% Una detección es correcta si su centroide cae dentro de una caja anotada, con
% emparejamiento uno a uno (|emparejarCajas|; margen de 5 px solo en plaquetas):
%
% $$P = \frac{TP}{\#\,\mathrm{detectadas}},\quad R = \frac{TP}{\#\,\mathrm{anotadas}},\quad F_1 = \frac{2PR}{P+R},\quad \mathrm{MAE} = \frac{1}{N}\sum_i |\hat{n}_i - n_i|$$
n = height(Tte);
Mc = zeros(n, 9);  tCl = zeros(n, 1);
for i = 1:n
    I = imread(Tte.imageFilename{i});
    t0 = tic;
    [J, s] = prepararFrotis(I, esc(infoTe.fuente(i)), ref, true, true);
    R = segmentarFrotis(J, P);
    tCl(i) = toc(t0);
    Mc(i,:) = evaluarFrotis(R.Lw, R.Lr, R.Lp, Tte.WBC{i}, Tte.RBC{i}, Tte.PLT{i}, s);
end
Tcl = resumirMetricas(Mc, infoTe.fuente, "Clásico");
fprintf('Clásico: %.2f s por frotis (CPU)\n', mean(tCl))
disp(Tcl(Tcl.fuente == "Todas", ["clase", "anotados", "detectados", "precision", "recall", "F1", "MAE"]))
%%
% *Ablación* (|E1_clasico_txl|): se quita una pieza de la preparación y se repite
% la evaluación en el mismo test.
A = readtable(fullfile(dirRes, 'clasico_txl_resumen.csv'), 'TextType', 'string');
abl = unstack(A(A.clase == "RBC" | A.clase == "WBC", ["metodo", "fuente", "clase", "F1"]), "F1", "metodo", VariableNamingRule = "preserve");
disp(abl)

%% 5. ¿Ayuda el top-hat a encontrar plaquetas tenues?
% El top-hat negro (clase 14) realza manchas oscuras pequeñas aunque el fondo
% cambie. Se probaron 12 combinaciones en validación (|E8_plaquetas_tophat|) y la
% mejor se aplicó una sola vez en test.
disp(readtable(fullfile(dirRes, 'plaquetas_tophat_validacion.csv'), 'TextType', 'string'))
disp(readtable(fullfile(dirRes, 'plaquetas_tophat_test.csv'), 'TextType', 'string'))

%% 6. Deep learning para contar: YOLO v4 con SqueezeNet
% Detector de una etapa: en una sola pasada predice cajas, confianza y clase.
% Base SqueezeNet preentrenada en ImageNet (incluida en MATLAB), una cabeza sobre
% |fire9-concat|, entrada de 512 × 512 y 6 cajas ancla calculadas con k-means
% sobre los tamaños de las cajas. Entrenamiento (|E2_yolo_entrenar|): 882 frotis,
% 50 épocas, Adam (10^-3 → 10^-4), aumento de color y reflejos.
S = load(fullfile(raiz, 'modelos', 'yolov4_txl.mat'));
det = S.det;
disp('Cajas ancla [alto ancho] en px (entrada 512 × 512):'), disp(det.AnchorBoxes{1})
try
    h = S.infoEntr;
    if istable(h) || isstruct(h), L = h.TrainingLoss; else, L = h.TrainingHistory.Loss; end
    fig = figure('Color', 'w', 'Position', [50 50 700 300]);
    plot(movmean(double(L(:)), 50), 'LineWidth', 1.2), grid on
    xlabel('Iteración'), ylabel('Pérdida (media móvil)'), title('Entrenamiento de YOLO v4')
catch
    disp('Curva de entrenamiento no disponible en este formato.')
end
%%
% El umbral de confianza de cada clase se eligió en validación (máximo F1,
% |E3_yolo_evaluar|). En test se usa la misma regla de acierto que en el método
% clásico (centro de la caja dentro de la caja anotada).
load(fullfile(dirRes, 'yolo_umbral.mat'), 'umbral')
fprintf('Umbral por clase: WBC %.2f | RBC %.2f | PLT %.2f\n', umbral)
My = zeros(n, 9);  tY = zeros(n, 1);
cajas = cell(n, 1);  puntajes = cajas;  etiquetas = cajas;
for i = 1:n
    I = imread(Tte.imageFilename{i});  I = I(:,:,1:3);
    t0 = tic;
    [bb, sc, lab] = detect(det, I, Threshold = 0.1, ExecutionEnvironment = "gpu");
    tY(i) = toc(t0);
    cajas{i} = bb;  puntajes{i} = sc;  etiquetas{i} = lab;
    for c = 1:3
        My(i, 3*c-2:3*c) = evaluarClase(bb, sc, lab, clases(c), umbral(c), Tte.(clases(c)){i}, c);
    end
end
Tyo = resumirMetricas(My, infoTe.fuente, "YOLO v4");
fprintf('YOLO v4: %.3f s por frotis (GPU)\n', mean(tY(2:end)))
disp(Tyo(Tyo.fuente == "Todas", ["clase", "anotados", "detectados", "precision", "recall", "F1", "MAE"]))
%%
% Curvas precisión-recall y AP con IoU ≥ 0,5 (la métrica usual de detección):
met = evaluateObjectDetection(table(cajas, puntajes, etiquetas, 'VariableNames', {'Boxes', 'Scores', 'Labels'}), ...
    boxLabelDatastore(Tte(:, 2:4)), 0.5);
cm = met.ClassMetrics;
AP = cm.AP;  if iscell(AP), AP = cellfun(@(x) x(1), AP); end
fig = figure('Color', 'w', 'Position', [50 50 520 380]);  hold on
col = [0.12 0.44 0.66; 0.70 0.14 0.23; 0.18 0.55 0.34];
nombresC = ["Leucocitos", "Glóbulos rojos", "Plaquetas"];
for c = 1:3
    k = find(string(cm.Properties.RowNames) == clases(c));
    pr = cm.Precision{k};  rc = cm.Recall{k};
    plot(rc(:), pr(:), 'LineWidth', 1.6, 'Color', col(c,:), 'DisplayName', sprintf('%s (AP = %.3f)', nombresC(c), AP(k)))
end
hold off, grid on, box on, axis([0 1 0.5 1.01])
xlabel('Recall'), ylabel('Precisión'), legend('Location', 'southwest'), title('YOLO v4 en test (IoU ≥ 0,5)')
fontsize(fig, 12, 'points')
guardarV(fig, 'fig_pr_yolo.pdf')

%% 7. Clásico frente a YOLO: por fuente y con intervalos de confianza
% Intervalo de confianza del 95 % por _bootstrap_ (2 000 remuestreos de frotis)
% y diferencia pareada YOLO − clásico con los mismos remuestreos.
rng(0)
B = 2000;  idx = randi(n, n, B);
f1 = @(M, c, id) f1de(sum(M(id, 3*c-2)), sum(M(id, 3*c-1)), sum(M(id, 3*c)));
filas = {};
for c = 1:3
    bc = zeros(B, 1);  by = bc;
    for b = 1:B
        bc(b) = f1(Mc, c, idx(:,b));  by(b) = f1(My, c, idx(:,b));
    end
    d = by - bc;
    filas(end+1, :) = {clases(c), f1(Mc, c, 1:n), prctile(bc, 2.5), prctile(bc, 97.5), ...
        f1(My, c, 1:n), prctile(by, 2.5), prctile(by, 97.5), mean(d), prctile(d, 2.5), prctile(d, 97.5)}; %#ok<SAGROW>
end
IC = cell2table(filas, 'VariableNames', {'clase', 'F1_clasico', 'IC_inf_cl', 'IC_sup_cl', 'F1_YOLO', 'IC_inf_yo', 'IC_sup_yo', 'dif', 'dif_inf', 'dif_sup'});
disp(IC), writetable(IC, fullfile(dirRes, 'bootstrap_F1.csv'))
%%
% F1 por fuente (BCDD no tiene plaquetas en test y Raabin solo 2):
fig = figure('Color', 'w', 'Position', [50 50 1100 360]);
tl = tiledlayout(fig, 1, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
for c = 1:3
    nexttile(tl)
    v = zeros(4, 2);
    for k = 1:4
        v(k,1) = Tcl.F1(Tcl.fuente == fuentes(k) & Tcl.clase == clases(c));
        v(k,2) = Tyo.F1(Tyo.fuente == fuentes(k) & Tyo.clase == clases(c));
    end
    if c == 3, v([2 4], :) = NaN; end
    hb = bar(categorical(fuentes, fuentes), v, 'BarWidth', 0.85);
    hb(1).FaceColor = [0.70 0.14 0.23];  hb(2).FaceColor = [0.12 0.44 0.66];
    ylim([0 1.08]), grid on, title(nombresC(c)), ylabel('F1')
    if c == 1, lg = legend('Clásico', 'YOLO v4', 'Orientation', 'horizontal'); lg.Layout.Tile = 'north'; end
end
fontsize(fig, 13, 'points')
guardarV(fig, 'fig_f1_fuentes.pdf')
%%
% Comparación visual en el frotis típico de cada fuente:
fig = figure('Color', 'w', 'Position', [50 50 1400 720]);
tl = tiledlayout(fig, 2, 4, 'TileSpacing', 'tight', 'Padding', 'tight');
coloresY = {'blue', 'red', 'green'};
for k = 1:4
    i = idxTipico(k);
    I = imread(Tte.imageFilename{i});  I = I(:,:,1:3);
    [J, s] = prepararFrotis(I, esc(fuentes(k)), ref, true, true);
    R = segmentarFrotis(J, P);
    nexttile(tl, k), dibujarConteo(J, R.Lr, R.Lw, R.Lp)
    title(sprintf('%s · clásico: %d RBC (anotados %d)', fuentes(k), R.nR, size(Tte.RBC{i}, 1)), 'FontSize', 14, 'FontWeight', 'normal')
    Y = I;  nRy = 0;
    for c = 1:3
        sel = string(etiquetas{i}) == clases(c) & puntajes{i} >= umbral(c);
        if c == 2, nRy = nnz(sel); end
        if any(sel), Y = insertShape(Y, 'rectangle', cajas{i}(sel, :), 'Color', coloresY{c}, 'LineWidth', 2); end
    end
    nexttile(tl, k + 4), imshow(Y), title(sprintf('YOLO v4: %d RBC', nRy), 'FontSize', 14, 'FontWeight', 'normal')
end
guardar(fig, 'fig_cualitativo.png')

%% 8. Tipo de leucocito con el método clásico
% Recorte del leucocito → color normalizado → núcleo con k-means (k = 3) en b*
% (|segmentarNucleo|) → célula completa con k-means (k = 4) en L*a*b* y el grupo
% más frecuente alrededor del núcleo (|segmentarCelula|) → 12 características que
% no dependen de la escala → distancia mínima o SVM lineal (clase 20).
load(fullfile(dirRes, 'wbc_clasico.mat'), 'refW', 'X', 'y', 'nombresF', 'diceN', 'diceC')
load(fullfile(dirRes, 'particion_wbc.mat'), 'entr', 'prueba')
f7 = W(W.archivo == "WBC_Dataset2/007.bmp", :);
[C0, gtN, gtC] = leerRecorteWBC(f7, fullfile(raiz, 'datos'), 300);
C1 = normalizarColor(C0, refW);
labW = rgb2lab(im2double(C1));
bW = suavizar(labW(:,:,3), 1);
rng(1), etB = imsegkmeans(single(bW), 3, 'NumAttempts', 3);
nuc = segmentarNucleo(C1);
rng(1), et4 = imsegkmeans(single(cat(3, suavizar(labW(:,:,1), 1.5), suavizar(labW(:,:,2), 1.5), suavizar(labW(:,:,3), 1.5))), 4, 'NumAttempts', 3);
cel = segmentarCelula(C1, nuc);
pasosW = { C0, '1 Recorte'; C1, '2 Color normalizado'; mat2gray(bW), '3 Plano b*'; label2rgb(etB, 'parula'), '4 k-means b* (k = 3)'; ...
    labeloverlay(C1, nuc, 'Colormap', [0 1 1], 'Transparency', 0.4), sprintf('5 Núcleo (Dice %.2f)', diceCoef(nuc, gtN)); ...
    label2rgb(et4, 'jet'), '6 k-means L*a*b* (k = 4)'; labeloverlay(C1, cel, 'Colormap', [1 1 0], 'Transparency', 0.6), sprintf('7 Célula (Dice %.2f)', diceCoef(cel, gtC)); ...
    labeloverlay(C1, uint8(cel) + uint8(nuc), 'Colormap', [1 0.8 0; 0 0.8 1], 'Transparency', 0.45), '8 Núcleo + citoplasma'};
fig = figure('Color', 'w', 'Position', [50 50 1500 420]);
tl = tiledlayout(fig, 1, 8, 'TileSpacing', 'tight', 'Padding', 'compact');
for k = 1:8, nexttile(tl), imshow(pasosW{k,1}), title(strrep(strrep(pasosW{k,2}, ' (', newline), ')', ''), 'FontSize', 13, 'FontWeight', 'normal'), end
guardar(fig, 'fig_pasos_leucocito.png')
fprintf('Dice medio vs. experto (CellaVision + Jiangxi, n = %d): núcleo %.3f · célula %.3f\n', nnz(~isnan(diceN)), mean(diceN, 'omitnan'), mean(diceC, 'omitnan'))
disp(nombresF)
%%
yP = y(prueba);  fP = W.fuente(prueba);
yDM  = clasificarDistanciaMinima(X(entr,:), y(entr), X(prueba,:));
svm  = fitcecoc(X(entr,:), y(entr), 'Learners', templateSVM('KernelFunction', 'linear', 'Standardize', true));
ySVM = predict(svm, X(prueba,:));
fprintf('Entrenamiento %d · prueba %d leucocitos\n', nnz(entr), nnz(prueba))

%% 9. Tipo de leucocito con deep learning: CNN con transfer learning
% SqueezeNet preentrenada en ImageNet con una nueva capa final de 5 salidas,
% reentrenada 20 épocas con giros de 0 a 360°, reflejos y escala (|E5_wbc_cnn|).
load(fullfile(raiz, 'modelos', 'cnn_wbc.mat'), 'red')
iP = find(prueba);
Xp = zeros(227, 227, 3, numel(iP), 'single');
for j = 1:numel(iP), Xp(:,:,:,j) = single(leerRecorteWBC(W(iP(j),:), fullfile(raiz, 'datos'), 227)); end
yCNN = double(scores2label(minibatchpredict(red, Xp), categorical(1:5)));
filas = {};
for f = ["PBC", "CellaVision", "Jiangxi", "Todas"]
    if f == "Todas", s = true(size(yP)); else, s = fP == f; end
    filas(end+1, :) = {f, nnz(s), mean(yDM(s) == yP(s)), mean(ySVM(s) == yP(s)), mean(yCNN(s) == yP(s))}; %#ok<SAGROW>
end
Tacc = cell2table(filas, 'VariableNames', {'fuente', 'n', 'distanciaMinima', 'SVMlineal', 'CNN'});
disp(Tacc), writetable(Tacc, fullfile(dirRes, 'wbc_exactitud_comparada.csv'))
%%
% Prueba de McNemar (pareada, mismos 267 leucocitos) entre SVM y CNN:
bM = nnz(ySVM == yP & yCNN ~= yP);  cM = nnz(ySVM ~= yP & yCNN == yP);
chi2 = (abs(bM - cM) - 1)^2 / (bM + cM);
fprintf('Solo acierta SVM: %d · solo acierta CNN: %d · chi2 = %.2f · p = %.2g\n', bM, cM, chi2, 1 - chi2cdf(chi2, 1))
fig = figure('Color', 'w', 'Position', [50 50 720 330]);
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
nexttile(tl), confusionchart(categorical(tipos(yP), tipos), categorical(tipos(ySVM), tipos), 'Title', sprintf('Clásico (SVM lineal): %.1f %%', 100*mean(ySVM == yP)), 'FontSize', 11);
nexttile(tl), confusionchart(categorical(tipos(yP), tipos), categorical(tipos(yCNN), tipos), 'Title', sprintf('CNN SqueezeNet: %.1f %%', 100*mean(yCNN == yP)), 'FontSize', 11);
guardar(fig, 'fig_confusion.png')

%% 10. Sistema completo: del frotis a la fórmula leucocitaria
% |E6_sistema_completo| cuenta con el método clásico, recorta cada leucocito y lo
% clasifica con la CNN. Se prueba en los 50 frotis de test de PBC (tipo conocido
% y nunca usados para entrenar), con dos recortes: el de la segmentación clásica y
% el de la caja de YOLO (caja + 20 %, como al entrenar).
Ts = readtable(fullfile(dirRes, 'sistema_completo.csv'), 'TextType', 'string');
pbc = Ts(Ts.fuente == "PBC", :);
fprintf('Tipo correcto: recorte clásico %d/%d · recorte YOLO %d/%d\n', ...
    nnz(pbc.tipoPredicho == pbc.tipoReal), height(pbc), nnz(pbc.tipoYOLO == pbc.tipoReal), height(pbc))
Fm = readtable(fullfile(dirRes, 'formula_leucocitaria.csv'), 'TextType', 'string');
disp(Fm)
fig = figure('Color', 'w', 'Position', [50 50 620 330]);
hb = bar(categorical(Fm.tipo, Fm.tipo), [Fm.realPct Fm.predichoPct Fm.predichoYOLOPct], 'BarWidth', 0.85);
hb(1).FaceColor = [0.72 0.70 0.76];  hb(2).FaceColor = [0.70 0.14 0.23];  hb(3).FaceColor = [0.12 0.44 0.66];
ylabel('% de leucocitos'), grid on, ylim([0 40])
legend('Real', 'Recorte clásico + CNN', 'Recorte YOLO + CNN', 'Location', 'northoutside', 'Orientation', 'horizontal')
fontsize(fig, 12, 'points')
guardarV(fig, 'fig_formula.pdf')
figure('Color', 'w'), imshow(imread(fullfile(raiz, 'imagenes', 'finales', 'sistema_PBC.png')))

%% 11. Conclusiones
% # Con color y escala normalizados, el método clásico usa *un solo conjunto de
% umbrales en cuatro microscopios*: F1 de 0,97 en leucocitos y 0,83 en glóbulos rojos.
% # YOLO v4 gana donde hay ambigüedad (glóbulos encimados y plaquetas tenues):
% F1 de 0,95 y 0,92. La CNN clasifica el 93 % de los leucocitos frente al 82 % del SVM.
% # Lo mejor es combinarlos: la segmentación clásica es interpretable (Dice 0,92
% del núcleo) y la detección más la CNN dan el tipo correcto en 48 de 50 frotis nuevos.
% # El top-hat no mejoró las plaquetas: encuentra más plaquetas tenues pero también
% más manchas falsas.

%% Funciones locales
function v = evaluarClase(bb, sc, lab, clase, umbral, gt, c)
% Aciertos de YOLO para una clase con la misma regla que el método clásico.
    sel = string(lab) == clase & sc >= umbral;
    b = bb(sel, :);
    pts = [b(:,1) + b(:,3)/2, b(:,2) + b(:,4)/2];
    if isempty(gt), gt = zeros(0, 4); end
    cj = [gt(:,1:2), gt(:,1:2) + gt(:,3:4) - 1];
    margen = 0;  if c == 3, margen = 5; end
    v = [size(gt,1), size(pts,1), emparejarCajas(cj, pts, margen)];
end
function F = f1de(gt, de, tp)
    P = tp / max(de, 1);  R = tp / max(gt, 1);  F = 2*P*R / max(P + R, eps);
end
function d = diceCoef(a, b)
    if isempty(b), d = NaN; return, end
    d = 2*nnz(a & b) / (nnz(a) + nnz(b));
end
