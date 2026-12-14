%% E4 — Tipo de leucocito con el método clásico (900 leucocitos, 3 fuentes)
% PBC (500, 100 por tipo), CellaVision (100) y Jiangxi (300).
% Segmentación: núcleo (k-means en b*) + célula (k-means en L*a*b*), 12
% características invariantes a escala y dos clasificadores de la clase 20:
% distancia mínima y SVM lineal. Hold-out estratificado 70/30 (mismo que la CNN).
clear, clc, close all
aqui = fileparts(mfilename('fullpath'));  if endsWith(aqui, 'live'), aqui = fileparts(aqui); end;  cd(aqui)
addpath(fullfile(aqui, 'funciones'))
raiz = fullfile(aqui, '..');  dirDatos = fullfile(raiz, 'datos');  dirRes = fullfile(raiz, 'resultados');
tipos = ["Neutrófilo", "Linfocito", "Monocito", "Eosinófilo", "Basófilo"];
lado = 300;

T = leerTablaWBC(fullfile(dirDatos, 'WBC_tipos.csv'));
n = height(T);  y = T.clase;
% Partición 70/30: en PBC se respeta el split de TXL-PBC (train -> entrenamiento,
% val + test -> prueba), así los frotis de test del sistema completo (E6) nunca
% se vieron al entrenar. En CellaVision y Jiangxi: hold-out estratificado.
entr = false(n,1);
esPBC = T.fuente == "PBC";
entr(esPBC) = contains(T.archivo(esPBC), "/train/");
rng(0)
idx = find(~esPBC);
cv = cvpartition(y(idx), 'HoldOut', 0.3);
entr(idx(training(cv))) = true;
prueba = ~entr;
fprintf('Entrenamiento %d | prueba %d leucocitos\n', nnz(entr), nnz(prueba))
save(fullfile(dirRes, 'particion_wbc.mat'), 'entr', 'prueba')

% referencia de color: los recortes de CellaVision
refW = struct('media', zeros(1,3), 'desv', zeros(1,3));
ids2 = find(T.fuente == "CellaVision");  ids2 = ids2(1:20);
for k = ids2'
    lab = rgb2lab(im2double(leerRecorteWBC(T(k,:), dirDatos, lado)));
    v = reshape(lab, [], 3);
    refW.media = refW.media + mean(v, 1) / numel(ids2);
    refW.desv  = refW.desv  + std(v, 0, 1) / numel(ids2);
end

X = zeros(n, 12);  diceN = nan(n, 1);  diceC = nan(n, 1);
tic
for i = 1:n
    [I, gtN, gtC] = leerRecorteWBC(T(i,:), dirDatos, lado);
    I = normalizarColor(I, refW);
    nuc = segmentarNucleo(I);
    cel = segmentarCelula(I, nuc);
    X(i,:) = caracteristicasWBC2(I, nuc, cel);
    if ~isempty(gtN)
        diceN(i) = 2*nnz(nuc & gtN) / (nnz(nuc) + nnz(gtN));
        diceC(i) = 2*nnz(cel & gtC) / (nnz(cel) + nnz(gtC));
    end
    if mod(i, 100) == 0, fprintf('%d/%d (%.0f s)\n', i, n, toc), end
end
[~, nombresF] = caracteristicasWBC2(I, nuc, cel);

%% Clasificadores (entrenan solo con el 70 %)
yDM  = clasificarDistanciaMinima(X(entr,:), y(entr), X(prueba,:));
svm  = fitcecoc(X(entr,:), y(entr), 'Learners', templateSVM('KernelFunction', 'linear', 'Standardize', true));
ySVM = predict(svm, X(prueba,:));
yP = y(prueba);  fP = T.fuente(prueba);
accDM = mean(yDM == yP);  accSVM = mean(ySVM == yP);
fprintf('Exactitud en prueba: distancia mínima %.1f %% | SVM lineal %.1f %%\n', 100*accDM, 100*accSVM)

fuentes = ["PBC", "CellaVision", "Jiangxi"];
filas = {};
for m = ["Distancia mínima", "SVM lineal"]
    if m == "SVM lineal", yh = ySVM; else, yh = yDM; end
    for f = [fuentes, "Todas"]
        if f == "Todas", s = true(size(yP)); else, s = fP == f; end
        filas(end+1,:) = {m, f, nnz(s), mean(yh(s) == yP(s))}; %#ok<SAGROW>
    end
end
R = cell2table(filas, 'VariableNames', {'metodo','fuente','n','exactitud'});
writetable(R, fullfile(dirRes, 'wbc_clasico_exactitud.csv'))
writetable(table(mean(diceN,'omitnan'), median(diceN,'omitnan'), mean(diceC,'omitnan'), median(diceC,'omitnan'), ...
    'VariableNames', {'DiceNucleoMedia','DiceNucleoMediana','DiceCelulaMedia','DiceCelulaMediana'}), ...
    fullfile(dirRes, 'wbc_dice.csv'))
fprintf('Dice núcleo %.3f | Dice célula %.3f (CellaVision + Jiangxi)\n', mean(diceN,'omitnan'), mean(diceC,'omitnan'))
save(fullfile(dirRes, 'wbc_clasico.mat'), 'X', 'y', 'nombresF', 'yDM', 'ySVM', 'svm', 'refW', 'diceN', 'diceC', 'T')

fig = figure('Color', 'w', 'Position', [40 40 1100 480]);
tiledlayout(fig, 1, 2);
nexttile, confusionchart(categorical(tipos(yP), tipos), categorical(tipos(yDM), tipos), ...
    'Title', sprintf('Distancia mínima: %.0f %%', 100*accDM), 'FontSize', 9);
nexttile, confusionchart(categorical(tipos(yP), tipos), categorical(tipos(ySVM), tipos), ...
    'Title', sprintf('SVM lineal: %.0f %%', 100*accSVM), 'FontSize', 9);
exportgraphics(fig, fullfile(raiz, 'figuras', 'F_wbc_clasico_confusion.png'), 'Resolution', 150)
disp(R), disp('E4 listo')
