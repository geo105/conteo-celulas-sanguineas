function cel = segmentarCelula(I, nuc)
% SEGMENTARCELULA  Leucocito completo (núcleo + citoplasma).
%   k-means (k = 4) sobre L*, a*, b* (clases 11 y 16). El clúster del núcleo es el
%   más frecuente dentro del núcleo; el del citoplasma, el más frecuente en un
%   anillo alrededor del núcleo. Luego se conserva solo lo conectado al núcleo,
%   dentro de un radio razonable, y se cierra y rellena (clases 13-14).
    if ~any(nuc(:)), cel = nuc; return, end
    lab = rgb2lab(im2double(I));
    X = cat(3, suavizar(lab(:,:,1), 1.5), suavizar(lab(:,:,2), 1.5), suavizar(lab(:,:,3), 1.5));
    rng(1)
    et = imsegkmeans(single(X), 4, 'NumAttempts', 3);
    kn = mode(double(et(nuc)));
    req = sqrt(nnz(nuc) / pi);                       % radio equivalente del núcleo
    anillo = imdilate(nuc, strel('disk', max(6, round(0.35*req)))) & ~nuc;
    cnt = histcounts(double(et(anillo)), 0.5:1:4.5);  cnt(kn) = 0;
    [~, kc] = max(cnt);
    cito = (et == kc) | (et == kn);
    cito = imopen(cito, strel('disk', 2));
    limite = imdilate(nuc, strel('disk', round(1.6*req) + 5));
    L = bwlabel((cito & limite) | nuc);
    ids = unique(L(nuc));  ids(ids == 0) = [];
    cel = ismember(L, ids);
    cel = imfill(imclose(cel, strel('disk', 3)), 'holes');
end
