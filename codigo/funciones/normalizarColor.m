function J = normalizarColor(I, ref)
% NORMALIZARCOLOR  Normalización de tinción de Reinhard (2001) en CIELAB (clase 11):
% cada canal L*, a*, b* se centra y escala para tener la media y la desviación de
% la referencia. Así un mismo umbral sirve para frotis de distintos laboratorios.
    lab = rgb2lab(im2double(I(:,:,1:3)));
    for c = 1:3
        x = lab(:,:,c);
        lab(:,:,c) = (x - mean(x(:))) / (std(x(:)) + eps) * ref.desv(c) + ref.media(c);
    end
    J = im2uint8(lab2rgb(lab));
end
