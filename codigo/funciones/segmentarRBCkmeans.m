function [Lk, nK, etiquetas, kRBC] = segmentarRBCkmeans(im, R, P)
% SEGMENTARRBCKMEANS  Variante 2 para los glóbulos rojos: agrupamiento k-means
% (k = 3) sobre los planos a* y b* (clases 11 y 16), en vez del umbral de Otsu.
%   Clúster con b* mínimo  -> núcleos (violeta)
%   De los otros dos, el de mayor a* -> glóbulos rojos; el restante -> fondo
%   Luego la misma morfología y el mismo watershed que la variante 1.
    lab = rgb2lab(im2double(im));
    ab  = single(lab(:,:,2:3));
    rng(1)                                               % resultado repetible
    etiquetas = imsegkmeans(ab, 3, 'NumAttempts', 3);

    a = lab(:,:,2);  b = lab(:,:,3);
    ma = zeros(1,3);  mb = zeros(1,3);
    for k = 1:3
        ma(k) = mean(a(etiquetas == k));
        mb(k) = mean(b(etiquetas == k));
    end
    [~, kNuc] = min(mb);
    otros = setdiff(1:3, kNuc);
    [~, i] = max(ma(otros));
    kRBC = otros(i);

    rbc = etiquetas == kRBC & ~R.excl & ~R.pur & ~imdilate(R.Lp > 0, strel('disk', 6));
    rbc = imclose(rbc, strel('disk', 3));
    rbc = imfill(rbc, 'holes');
    rbc = imopen(rbc, strel('disk', P.openR));
    rbc = quitarPequenos(rbc, P.rbcSmall);
    [Lk, nK] = separarWatershed(rbc, P.h, P.rbcFrac);
end
