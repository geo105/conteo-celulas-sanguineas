function [f, nombres] = caracteristicasWBC2(I, nuc, cel)
% CARACTERISTICASWBC2  12 características que no dependen de la escala de la imagen
% (sirven para recortes de distintos microscopios). Clase 20, paso 3.
    nombres = ["Núcleo/célula", "Solidez núcleo", "Nº lóbulos", "Excentricidad", ...
               "Circularidad", "a* citoplasma", "b* citoplasma", "L* citoplasma", ...
               "Textura citoplasma", "b* núcleo", "L* núcleo", "Textura núcleo"];
    f = zeros(1, numel(nombres));
    if ~any(nuc(:)), return, end
    lab = rgb2lab(im2double(I));
    Lc = lab(:,:,1);  ac = lab(:,:,2);  bc = lab(:,:,3);
    cito = cel & ~nuc;
    if nnz(cito) < 20, cito = imdilate(nuc, strel('disk', 8)) & ~nuc; end
    s = regionprops(double(nuc), 'Area', 'Solidity', 'Eccentricity', 'Perimeter');
    f(1)  = nnz(nuc) / max(nnz(cel | nuc), 1);
    f(2)  = s(1).Solidity;
    f(3)  = max(max(bwlabel(nuc)));
    f(4)  = s(1).Eccentricity;
    f(5)  = 4*pi*s(1).Area / (s(1).Perimeter^2 + eps);
    f(6)  = mean(ac(cito));  f(7) = mean(bc(cito));  f(8) = mean(Lc(cito));
    f(9)  = std(Lc(cito));
    f(10) = mean(bc(nuc));  f(11) = mean(Lc(nuc));  f(12) = std(Lc(nuc));
    f(~isfinite(f)) = 0;
end
