function ref = referenciaColor(carpetaBCCD)
% REFERENCIACOLOR  Media y desviación estándar de L*, a*, b* (CIELAB) de 10
% frotis de BCCD. Es la "tinción de referencia" a la que se llevan las demás bases.
    ids = [0 7 11 33 100 150 200 250 300 410];
    M = zeros(numel(ids), 3);  S = M;
    for k = 1:numel(ids)
        lab = rgb2lab(im2double(imread(fullfile(carpetaBCCD, sprintf('BloodImage_%05d.jpg', ids(k))))));
        v = reshape(lab, [], 3);
        M(k,:) = mean(v, 1);  S(k,:) = std(v, 0, 1);
    end
    ref.media = mean(M, 1);
    ref.desv  = mean(S, 1);
end
