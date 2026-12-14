function yPred = clasificarDistanciaMinima(Xtr, ytr, Xte)
% CLASIFICARDISTANCIAMINIMA  Pasos 4 y 7 del reconocimiento de patrones (clase 20).
%   4) Normalización MinMax con los datos de entrenamiento (cada columna a [0,1]).
%   7) Clasificador de distancia mínima: cada clase se representa por su media
%      y una muestra nueva se asigna a la clase cuya media está más cerca.
    mn = min(Xtr, [], 1);
    mx = max(Xtr, [], 1);
    rg = mx - mn;  rg(rg == 0) = 1;
    Ztr = (Xtr - mn) ./ rg;
    Zte = (Xte - mn) ./ rg;

    clases = unique(ytr);
    M = zeros(numel(clases), size(Xtr, 2));
    for c = 1:numel(clases)
        M(c,:) = mean(Ztr(ytr == clases(c), :), 1);
    end
    yPred = zeros(size(Zte, 1), 1);
    for i = 1:size(Zte, 1)
        d = sum((M - Zte(i,:)).^2, 2);
        [~, c] = min(d);
        yPred(i) = clases(c);
    end
end
