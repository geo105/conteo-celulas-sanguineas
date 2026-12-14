function R = segmentarFrotis(im, P)
% SEGMENTARFROTIS  Segmenta y cuenta glóbulos blancos (WBC), plaquetas y
% glóbulos rojos (RBC) en un frotis de sangre teñido.
%   1) Espacio CIELAB (clase 11): el núcleo violeta tiene b* muy negativo,
%      el glóbulo rojo tiene a* positivo (rojo).
%   2) Umbral en b* + cierre + imfill  -> WBC (clases 13-15)
%   3) Manchas violetas pequeñas, compactas y sobre el fondo -> plaquetas
%   4) Otsu en a* (clase 15) + cierre + imfill + apertura -> máscara RBC
%   5) Transformada de distancia + watershed con marcadores (clase 16) -> conteo
%
%   R: estructura con las imágenes intermedias y los conteos nW, nP, nR.

    lab   = rgb2lab(im2double(im));
    R.ast = suavizar(lab(:,:,2), 1.5);      % a*: verde(-) .. rojo(+)
    R.bst = suavizar(lab(:,:,3), 1);        % b*: azul(-) .. amarillo(+)

    %% 1) Núcleos y plaquetas: píxeles violetas
    pur   = quitarPequenos(R.bst < P.bthr, P.pltMin);
    R.pur = pur;
    Lv = bwlabel(pur);
    sv = regionprops(Lv, R.bst, 'Area', 'MinIntensity', 'Solidity', 'Centroid');
    areaV = [sv.Area];

    %% 2) Glóbulos blancos: une los lóbulos del núcleo con un cierre
    nucleo = ismember(Lv, find(areaV >= P.nucMin));
    wbc = imclose(nucleo, strel('disk', P.wbcClose));
    wbc = imfill(wbc, 'holes');
    wbc = quitarPequenos(wbc, P.wbcMin);
    R.Lw = bwlabel(wbc);
    R.nW = max(R.Lw(:));

    %% 3) Glóbulos rojos: Otsu en a* sin la zona de los WBC
    R.excl = imdilate(wbc, strel('disk', P.excl));
    v  = R.ast(~R.excl);
    lo = min(v);  hi = max(v);
    R.ta = lo + graythresh((v - lo) / (hi - lo)) * (hi - lo);   % Otsu en la escala de a*
    rbc0 = R.ast > R.ta & ~R.excl & ~pur;
    R.rbc0 = rbc0;

    %% 4) Plaquetas: pequeñas, violeta intenso, compactas y rodeadas de fondo
    cerca = imdilate(wbc, strel('disk', 25));
    plt = false(size(pur));
    for k = find(areaV <= P.pltMax)
        c = round(sv(k).Centroid);                       % [x y]
        if cerca(c(2), c(1)),               continue, end   % pegada a un WBC
        if sv(k).MinIntensity > P.pltB,     continue, end   % violeta poco intenso
        if sv(k).Solidity < 0.8,            continue, end   % forma irregular
        sl   = Lv == k;
        anil = imdilate(sl, strel('disk', 14)) & ~imdilate(sl, strel('disk', 7));
        if mean(rbc0(anil)) > 0.3,          continue, end   % está sobre un RBC
        plt = plt | sl;
    end
    R.Lp = bwlabel(plt);
    R.nP = max(R.Lp(:));

    %% 5) Máscara final de RBC
    rbc = rbc0 & ~imdilate(plt, strel('disk', 6));
    rbc = imclose(rbc, strel('disk', 3));                % cierra los anillos
    rbc = imfill(rbc, 'holes');                          % rellena la palidez central
    rbc = imopen(rbc, strel('disk', P.openR));
    rbc = quitarPequenos(rbc, P.rbcSmall);
    R.rbcMask = rbc;

    %% 6) Separar los RBC que se tocan y contarlos
    [R.Lr, R.nR, R.D] = separarWatershed(rbc, P.h, P.rbcFrac);
end
