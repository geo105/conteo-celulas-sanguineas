%% E5 — Tipo de leucocito con deep learning: transfer learning de SqueezeNet
% Clase 21 / Lab IA: red preentrenada en ImageNet a la que se le cambia la última
% capa (5 tipos) y se reentrena con los recortes. Misma partición 70/30 que E4.
clear, clc, close all
aqui = fileparts(mfilename('fullpath'));  if endsWith(aqui, 'live'), aqui = fileparts(aqui); end;  cd(aqui)
addpath(fullfile(aqui, 'funciones'))
raiz = fullfile(aqui, '..');  dirDatos = fullfile(raiz, 'datos');  dirRes = fullfile(raiz, 'resultados');
dirMod = fullfile(raiz, 'modelos');
tipos = ["Neutrófilo", "Linfocito", "Monocito", "Eosinófilo", "Basófilo"];
T = leerTablaWBC(fullfile(dirDatos, 'WBC_tipos.csv'));
load(fullfile(dirRes, 'particion_wbc.mat'), 'entr', 'prueba')
y = categorical(T.clase, 1:5, tipos);

lado = 227;  n = height(T);
X = zeros(lado, lado, 3, n, 'uint8');
for i = 1:n, X(:,:,:,i) = leerRecorteWBC(T(i,:), dirDatos, lado); end

net = imagePretrainedNetwork("squeezenet", NumClasses = 5);
aumento = imageDataAugmenter(RandRotation = [-180 180], RandXReflection = true, RandYReflection = true, ...
    RandScale = [0.9 1.1]);
dsEntr = augmentedImageDatastore([lado lado 3], X(:,:,:,entr), y(entr), DataAugmentation = aumento);
opciones = trainingOptions("adam", InitialLearnRate = 1e-4, MaxEpochs = 20, MiniBatchSize = 32, ...
    Shuffle = "every-epoch", ExecutionEnvironment = "gpu", Plots = "none", Verbose = true, VerboseFrequency = 20);
tic
red = trainnet(dsEntr, net, "crossentropy", opciones);
tEntr = toc;
puntajes = minibatchpredict(red, single(X(:,:,:,prueba)));
yCNN = scores2label(puntajes, categories(y));
yP = y(prueba);  fP = T.fuente(prueba);
acc = mean(yCNN == yP);
fprintf('CNN (SqueezeNet, transfer learning): exactitud en prueba %.1f %% | entrenamiento %.1f min\n', 100*acc, tEntr/60)
filas = {};
for f = ["PBC", "CellaVision", "Jiangxi", "Todas"]
    if f == "Todas", s = true(size(yP)); else, s = fP == f; end
    filas(end+1,:) = {"CNN SqueezeNet", f, nnz(s), mean(yCNN(s) == yP(s))}; %#ok<SAGROW>
end
R = cell2table(filas, 'VariableNames', {'metodo','fuente','n','exactitud'});
writetable(R, fullfile(dirRes, 'wbc_cnn_exactitud.csv'))
save(fullfile(dirMod, 'cnn_wbc.mat'), 'red', 'tEntr', 'tipos')
save(fullfile(dirRes, 'wbc_cnn.mat'), 'yCNN', 'yP', 'acc')
fig = figure('Color', 'w', 'Position', [40 40 560 480]);
confusionchart(yP, yCNN, 'Title', sprintf('CNN SqueezeNet: %.0f %%', 100*acc), 'FontSize', 9);
exportgraphics(fig, fullfile(raiz, 'figuras', 'F_wbc_cnn_confusion.png'), 'Resolution', 150)
disp(R), disp('E5 listo')
