function [f, nombres] = caracteristicasWBC(im, nuc)
% CARACTERISTICASWBC  Paso 3 del reconocimiento de patrones (clase 20):
% extracción de características de forma, color y textura del leucocito.
    nombres = ["Área núcleo", "Solidez", "Nº lóbulos", "Excentricidad", ...
               "a* citoplasma", "b* citoplasma", "b* núcleo", "L* núcleo", ...
               "Circularidad", "Textura citoplasma", "Textura núcleo", "L* citoplasma"];
    if ~any(nuc(:)), f = zeros(1, numel(nombres)); return, end
    lab = rgb2lab(im2double(im));
    Lc = lab(:,:,1);  ac = lab(:,:,2);  bc = lab(:,:,3);

    s = regionprops(double(nuc), 'Area', 'Solidity', 'Eccentricity', 'Perimeter');
    nLob = max(max(bwlabel(nuc)));                        % lóbulos separados
    circ = 4*pi*s(1).Area / (s(1).Perimeter^2 + eps);

    % Anillo de citoplasma alrededor del núcleo (gránulos de eosinófilos y basófilos)
    cel  = imfill(imclose(nuc, strel('disk', 10)), 'holes');
    anil = imdilate(cel, strel('disk', 12)) & ~imdilate(cel, strel('disk', 2));

    f = [s(1).Area, s(1).Solidity, nLob, s(1).Eccentricity, ...
         mean(ac(anil)), mean(bc(anil)), mean(bc(nuc)), mean(Lc(nuc)), ...
         circ, std(Lc(anil)), std(Lc(nuc)), mean(Lc(anil))];
end
