%% E8 — ¿Ayuda el top-hat (clase 14) a encontrar plaquetas tenues?
% Se prueba una rejilla de parámetros del top-hat negro en VALIDACIÓN (252 frotis)
% y la mejor variante se aplica una sola vez en TEST, igual que el resto del proyecto.
clear, clc, close all
aqui = fileparts(mfilename('fullpath'));
if endsWith(aqui, 'live'), aqui = fileparts(aqui); end
cd(aqui), addpath(fullfile(aqui, 'funciones'))
raiz = fullfile(aqui, '..');  dirTXL = fullfile(raiz, 'datos', 'TXL-PBC');  dirRes = fullfile(raiz, 'resultados');
P = parametrosFrotis();
load(fullfile(dirRes, 'calibracion.mat'), 'ref', 'esc')
[~, Tval, Tte, info] = cargarTXL(dirTXL);
infoVal = info(info.split == "val", :);  infoTe = info(info.split == "test", :);

[r, k, b] = ndgrid([7 10], [4 7 10], [-10 -14]);   % b* menos negativo que -18: plaquetas tenues
rejilla = [r(:) k(:) b(:)];                       % 12 variantes
nV = size(rejilla, 1);

%% Validación
Mv = zeros(nV + 1, 3);                           % [anotadas detectadas aciertos]
tic
for i = 1:height(Tval)
    [J, s] = prepararFrotis(imread(Tval.imageFilename{i}), esc(infoVal.fuente(i)), ref, true, true);
    R = segmentarFrotis(J, P);
    gt = Tval.PLT{i};  if isempty(gt), gt = zeros(0, 4); end
    gt = gt * s;  cajas = [gt(:,1:2), gt(:,1:2) + gt(:,3:4) - 1];
    Mv(1,:) = Mv(1,:) + [size(gt,1), R.nP, emparejarCajas(cajas, centroides(R.Lp), 5)];
    for v = 1:nV
        Lp = plaquetasTopHat(R, P, rejilla(v,1), rejilla(v,2), rejilla(v,3));
        c = centroides(Lp);
        Mv(v+1,:) = Mv(v+1,:) + [size(gt,1), size(c,1), emparejarCajas(cajas, c, 5)];
    end
end
fprintf('Validación: %.0f s\n', toc)
prf = @(M) [M(:,3)./max(M(:,2),1), M(:,3)./max(M(:,1),1)];
PR = prf(Mv);  F1 = 2*PR(:,1).*PR(:,2) ./ max(PR(:,1) + PR(:,2), eps);
Tv = table(["Sin top-hat"; compose("Top-hat r=%d, k=%d, b*<%d", rejilla)], Mv(:,1), Mv(:,2), Mv(:,3), PR(:,1), PR(:,2), F1, ...
    'VariableNames', {'variante','anotadas','detectadas','aciertos','precision','recall','F1'});
disp(Tv)
writetable(Tv, fullfile(dirRes, 'plaquetas_tophat_validacion.csv'))
[~, mejor] = max(F1(2:end));
fprintf('Mejor top-hat en validación: %s (F1 %.3f) vs sin top-hat (F1 %.3f)\n', Tv.variante(mejor+1), F1(mejor+1), F1(1))

%% Test (una sola vez, con la mejor variante de validación)
Mt = zeros(2, 3);
for i = 1:height(Tte)
    [J, s] = prepararFrotis(imread(Tte.imageFilename{i}), esc(infoTe.fuente(i)), ref, true, true);
    R = segmentarFrotis(J, P);
    gt = Tte.PLT{i};  if isempty(gt), gt = zeros(0, 4); end
    gt = gt * s;  cajas = [gt(:,1:2), gt(:,1:2) + gt(:,3:4) - 1];
    Lp = plaquetasTopHat(R, P, rejilla(mejor,1), rejilla(mejor,2), rejilla(mejor,3));
    c = centroides(Lp);
    Mt(1,:) = Mt(1,:) + [size(gt,1), R.nP, emparejarCajas(cajas, centroides(R.Lp), 5)];
    Mt(2,:) = Mt(2,:) + [size(gt,1), size(c,1), emparejarCajas(cajas, c, 5)];
end
PRt = prf(Mt);  F1t = 2*PRt(:,1).*PRt(:,2) ./ max(PRt(:,1) + PRt(:,2), eps);
Tt = table(["Sin top-hat"; Tv.variante(mejor+1)], Mt(:,1), Mt(:,2), Mt(:,3), PRt(:,1), PRt(:,2), F1t, ...
    'VariableNames', {'variante','anotadas','detectadas','aciertos','precision','recall','F1'});
disp(Tt)
writetable(Tt, fullfile(dirRes, 'plaquetas_tophat_test.csv'))
disp('E8 listo')
