%% E1 — Método clásico en 4 bases (TXL-PBC: BCCD, BCDD, PBC, Raabin-WBC)
% Mismo segmentador que el avance (CIELAB + Otsu + morfología + watershed),
% ahora con normalización de color (Reinhard) y de escala (calibración por fuente).
% Se evalúa en el split "test" (126 frotis con TODAS las células anotadas) y se
% mide cuánto aporta cada normalización (ablación).
clear, clc, close all
aqui = fileparts(mfilename('fullpath'));  if endsWith(aqui, 'live'), aqui = fileparts(aqui); end;  cd(aqui)
addpath(fullfile(aqui, 'funciones'))
raiz   = fullfile(aqui, '..');
dirTXL = fullfile(raiz, 'datos', 'TXL-PBC');
dirRes = fullfile(raiz, 'resultados');
P = parametrosFrotis();

[Ttr, ~, Tte, info] = cargarTXL(dirTXL);
infoTr = info(info.split == "train", :);
infoTe = info(info.split == "test", :);
ref = referenciaColor(fullfile(raiz, 'datos', 'BCCD', 'JPEGImages'));
esc = escalaPorFuente(Ttr, infoTr);
disp('Factor de escala por fuente:'), disp(esc)
save(fullfile(dirRes, 'calibracion.mat'), 'ref', 'esc')

variantes = ["completo", "sin color", "sin escala"];
usaColor  = [true, false, true];
usaEscala = [true, true, false];
n = height(Tte);
todo = table();
tic
for v = 1:numel(variantes)
    M = zeros(n, 9);  tiempo = zeros(n, 1);
    for i = 1:n
        I = imread(Tte.imageFilename{i});
        t0 = tic;
        [J, s] = prepararFrotis(I, esc(infoTe.fuente(i)), ref, usaColor(v), usaEscala(v));
        R = segmentarFrotis(J, P);
        tiempo(i) = toc(t0);
        M(i,:) = evaluarFrotis(R.Lw, R.Lr, R.Lp, Tte.WBC{i}, Tte.RBC{i}, Tte.PLT{i}, s);
    end
    T = resumirMetricas(M, infoTe.fuente, "Clásico (" + variantes(v) + ")");
    T.segPorImagen = repmat(mean(tiempo), height(T), 1);
    todo = [todo; T]; %#ok<AGROW>
    if v == 1
        porImagen = [table(infoTe.archivo, infoTe.fuente, 'VariableNames', {'archivo','fuente'}), ...
            array2table(M, 'VariableNames', {'WBC_gt','WBC_det','WBC_tp','RBC_gt','RBC_det','RBC_tp','PLT_gt','PLT_det','PLT_tp'})];
        writetable(porImagen, fullfile(dirRes, 'clasico_txl_por_imagen.csv'))
    end
    fprintf('%s listo (%.0f s)\n', variantes(v), toc)
end
writetable(todo, fullfile(dirRes, 'clasico_txl_resumen.csv'))
disp(todo(todo.fuente == "Todas", :))
disp('E1 listo')
