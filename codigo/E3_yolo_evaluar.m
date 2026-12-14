%% E3 — Evaluación de YOLO v4 en el mismo test que el método clásico
% 1) Umbral de confianza por clase elegido en el split "val" (máximo F1).
% 2) En "test": las mismas métricas de conteo que el clásico (centroides dentro
%    de las cajas anotadas) y además AP@0.5 por clase.
clear, clc, close all
aqui = fileparts(mfilename('fullpath'));  if endsWith(aqui, 'live'), aqui = fileparts(aqui); end;  cd(aqui)
addpath(fullfile(aqui, 'funciones'))
raiz   = fullfile(aqui, '..');
dirTXL = fullfile(raiz, 'datos', 'TXL-PBC');
dirRes = fullfile(raiz, 'resultados');
load(fullfile(raiz, 'modelos', 'yolov4_txl.mat'), 'det')
[~, Tval, Tte, info] = cargarTXL(dirTXL);
infoTe = info(info.split == "test", :);
clases = ["WBC","RBC","PLT"];
umbrales = 0.1:0.05:0.8;

%% 1) Umbral por clase en validación
detVal = detectarTodo(det, Tval);
umbral = zeros(1,3);
for c = 1:3
    F = zeros(size(umbrales));
    for u = 1:numel(umbrales)
        M = zeros(height(Tval), 3);
        for i = 1:height(Tval)
            M(i,:) = evaluarClase(detVal{i}, clases(c), umbrales(u), Tval.(clases(c)){i}, c);
        end
        Pr = sum(M(:,3)) / max(sum(M(:,2)), 1);  Re = sum(M(:,3)) / max(sum(M(:,1)), 1);
        F(u) = 2*Pr*Re / max(Pr + Re, eps);
    end
    [~, k] = max(F);  umbral(c) = umbrales(k);
end
fprintf('Umbral elegido en val: WBC %.2f | RBC %.2f | PLT %.2f\n', umbral)

%% 2) Test
tic
detTe = detectarTodo(det, Tte);
tYolo = toc / height(Tte);
M = zeros(height(Tte), 9);
cajas = cell(height(Tte), 1);  puntajes = cajas;  etiquetas = cajas;
for i = 1:height(Tte)
    for c = 1:3
        M(i, 3*c-2:3*c) = evaluarClase(detTe{i}, clases(c), umbral(c), Tte.(clases(c)){i}, c);
    end
    d = detTe{i};
    cajas{i} = d.bb;  puntajes{i} = d.sc;  etiquetas{i} = d.lab;
end
T = resumirMetricas(M, infoTe.fuente, "YOLO v4 (SqueezeNet)");
T.segPorImagen = repmat(tYolo, height(T), 1);
writetable(T, fullfile(dirRes, 'yolo_txl_resumen.csv'))
porImagen = [table(infoTe.archivo, infoTe.fuente, 'VariableNames', {'archivo','fuente'}), ...
    array2table(M, 'VariableNames', {'WBC_gt','WBC_det','WBC_tp','RBC_gt','RBC_det','RBC_tp','PLT_gt','PLT_det','PLT_tp'})];
writetable(porImagen, fullfile(dirRes, 'yolo_txl_por_imagen.csv'))

% AP@0.5 por clase
try
    resDet = table(cajas, puntajes, etiquetas, 'VariableNames', {'Boxes','Scores','Labels'});
    met = evaluateObjectDetection(resDet, boxLabelDatastore(Tte(:, 2:4)), 0.5);
    disp(met.ClassMetrics)
    cm = met.ClassMetrics;
    AP = cm.AP;  if iscell(AP), AP = cellfun(@(x) x(1), AP); end
    writetable(table(string(cm.Properties.RowNames), AP, 'VariableNames', {'clase','AP50'}), fullfile(dirRes, 'yolo_txl_AP.csv'))
catch e
    warning('AP no calculado: %s', e.message)
end
save(fullfile(dirRes, 'yolo_umbral.mat'), 'umbral')
disp(T(T.fuente == "Todas", :))
disp('E3 listo')

function D = detectarTodo(det, T)
    D = cell(height(T), 1);
    for i = 1:height(T)
        I = imread(T.imageFilename{i});
        if size(I,3) > 3, I = I(:,:,1:3); end
        [bb, sc, lab] = detect(det, I, Threshold = 0.1, ExecutionEnvironment = "gpu");
        D{i} = struct('bb', bb, 'sc', sc, 'lab', lab);
    end
end

function v = evaluarClase(d, clase, umbral, gt, c)
    sel = string(d.lab) == clase & d.sc >= umbral;
    bb = d.bb(sel, :);
    pts = [bb(:,1) + bb(:,3)/2, bb(:,2) + bb(:,4)/2];
    if isempty(gt), gt = zeros(0,4); end
    cajas = [gt(:,1:2), gt(:,1:2) + gt(:,3:4) - 1];
    margen = 0;  if c == 3, margen = 5; end
    v = [size(gt,1), size(pts,1), emparejarCajas(cajas, pts, margen)];
end
