%% E6 — Sistema completo: frotis -> conteo de RBC, WBC y plaquetas + tipo de cada
% leucocito (CNN) + fórmula leucocitaria. Se prueba en los frotis de test de
% TXL-PBC; en los de PBC se conoce el tipo real del leucocito (nombre original).
clear, clc, close all
aqui = fileparts(mfilename('fullpath'));  if endsWith(aqui, 'live'), aqui = fileparts(aqui); end;  cd(aqui)
addpath(fullfile(aqui, 'funciones'))
raiz = fullfile(aqui, '..');  dirTXL = fullfile(raiz, 'datos', 'TXL-PBC');
dirRes = fullfile(raiz, 'resultados');  dirFin = fullfile(raiz, 'imagenes', 'finales');
P = parametrosFrotis();
load(fullfile(dirRes, 'calibracion.mat'), 'ref', 'esc')
load(fullfile(raiz, 'modelos', 'cnn_wbc.mat'), 'red', 'tipos')
load(fullfile(raiz, 'modelos', 'yolov4_txl.mat'), 'det')
load(fullfile(dirRes, 'yolo_umbral.mat'), 'umbral')
[~, ~, Tte, info] = cargarTXL(dirTXL);
infoTe = info(info.split == "test", :);
prefijo = ["BNE", "LY", "MO", "EO", "BA"];      % tipos en los nombres de PBC

n = height(Tte);
reg = table('Size', [0 8], 'VariableTypes', {'string','string','double','double','double','string','string','string'}, ...
    'VariableNames', {'archivo','fuente','RBC','WBC','PLT','tipoPredicho','tipoReal','tipoYOLO'});
tic
for i = 1:n
    I = imread(Tte.imageFilename{i});
    [J, s] = prepararFrotis(I, esc(infoTe.fuente(i)), ref, true, true);
    R = segmentarFrotis(J, P);
    [tipo, ~, recortes] = clasificarLeucocitos(I, R.Lw, s, red, tipos);
    real = "";
    if infoTe.fuente(i) == "PBC"
        p = extractBefore(infoTe.original(i), "_");
        real = tipos(prefijo == p);
    end
    tp = "";  if ~isempty(tipo), tp = tipo(1); end
    % Variante: caja del leucocito de YOLO (recorte igual al del entrenamiento: caja + 20 %)
    ty = "";
    [bb, sc, lab] = detect(det, I(:,:,1:3), Threshold = umbral(1), ExecutionEnvironment = "gpu");
    sel = find(string(lab) == "WBC");
    if ~isempty(sel)
        [~, k] = max(sc(sel));  b = bb(sel(k), :);
        c = b(1:2) + b(3:4)/2;  m = 1.2 * max(b(3:4));
        r = imresize(imcrop(I(:,:,1:3), round([c(1) - m/2, c(2) - m/2, m, m])), [227 227]);
        [~, idx] = max(minibatchpredict(red, single(r)));
        ty = tipos(idx);
    end
    reg(end+1, :) = {infoTe.archivo(i), infoTe.fuente(i), R.nR, R.nW, R.nP, tp, real, ty}; %#ok<SAGROW>
    if any(i == [find(infoTe.fuente=="PBC",1), find(infoTe.fuente=="BCCD",1), find(infoTe.fuente=="Raabin",1), find(infoTe.fuente=="BCDD",1)])
        fig = figure('Color', 'w', 'Visible', 'off', 'Position', [40 40 1100 460]);
        subplot(1,2,1), dibujarConteo(J, R.Lr, R.Lw, R.Lp)
        title(sprintf('%s | RBC %d · WBC %d · Plaquetas %d', infoTe.fuente(i), R.nR, R.nW, R.nP))
        if ~isempty(recortes)
            subplot(1,2,2), imshow(recortes{1}), title("Leucocito → " + tipo(1))
        end
        exportgraphics(fig, fullfile(dirFin, "sistema_" + infoTe.fuente(i) + ".png"), 'Resolution', 130)
        close(fig)
    end
end
fprintf('Sistema completo: %.2f s por frotis\n', toc/n)
writetable(reg, fullfile(dirRes, 'sistema_completo.csv'))

% Exactitud de punta a punta (frotis de PBC: detectar + recortar + clasificar)
pbc = reg(reg.fuente == "PBC" & reg.tipoPredicho ~= "", :);
accSist = mean(pbc.tipoPredicho == pbc.tipoReal);
fprintf('Tipo correcto en %d de %d frotis de PBC (%.1f %%)\n', sum(pbc.tipoPredicho == pbc.tipoReal), height(pbc), 100*accSist)
pbcY = reg(reg.fuente == "PBC" & reg.tipoYOLO ~= "", :);
accYOLO = mean(pbcY.tipoYOLO == pbcY.tipoReal);
fprintf('Con la caja de YOLO: tipo correcto en %d de %d frotis de PBC (%.1f %%)\n', sum(pbcY.tipoYOLO == pbcY.tipoReal), height(pbcY), 100*accYOLO)

% Fórmula leucocitaria (porcentaje de cada tipo) predicha vs real en PBC
pr = zeros(1,5);  re = zeros(1,5);
for k = 1:5
    pr(k) = 100*mean(pbc.tipoPredicho == tipos(k));
    re(k) = 100*mean(pbc.tipoReal == tipos(k));
end
writetable(table(tipos', re', pr', 'VariableNames', {'tipo','realPct','predichoPct'}), fullfile(dirRes, 'formula_leucocitaria.csv'))
fig = figure('Color', 'w', 'Position', [40 40 640 380]);
bar(categorical(tipos, tipos), [re; pr]'), ylabel('% de leucocitos'), grid on
legend('Real', 'Sistema', 'Location', 'northoutside', 'Orientation', 'horizontal')
title(sprintf('Fórmula leucocitaria en %d frotis de PBC (tipo correcto: %.0f %%)', height(pbc), 100*accSist))
exportgraphics(fig, fullfile(raiz, 'figuras', 'F_formula_leucocitaria.png'), 'Resolution', 150)
prY = zeros(1,5);
for k = 1:5, prY(k) = 100*mean(pbcY.tipoYOLO == tipos(k)); end
writetable(table(tipos', re', pr', prY', 'VariableNames', {'tipo','realPct','predichoPct','predichoYOLOPct'}), fullfile(dirRes, 'formula_leucocitaria.csv'))
save(fullfile(dirRes, 'sistema_completo.mat'), 'reg', 'accSist', 'accYOLO', 'pr', 'prY', 're')
disp('E6 listo')
