function Lp = plaquetasTopHat(R, P, r, k, bmin)
% PLAQUETASTOPHAT  Variante de la búsqueda de plaquetas con top-hat negro (clase 14).
%   El top-hat negro de b* (cierre - imagen) realza manchas oscuras más pequeñas que
%   el disco de radio r, aunque el fondo cambie. Se agregan como candidatas las
%   manchas con top-hat > k y b* < bmin (plaquetas tenues) y se aplican las mismas
%   reglas que en segmentarFrotis, con el umbral de intensidad relajado a bmin.
    th   = imbothat(R.bst, strel('disk', r));
    cand = quitarPequenos((th > k & R.bst < bmin) | (R.bst < P.bthr), P.pltMin);
    L    = bwlabel(cand);
    s    = regionprops(L, R.bst, 'Area', 'MinIntensity', 'Solidity', 'Centroid');
    cerca = imdilate(R.Lw > 0, strel('disk', 25));
    plt = false(size(cand));
    for j = find([s.Area] <= P.pltMax)
        c = round(s(j).Centroid);
        if cerca(c(2), c(1)),            continue, end
        if s(j).MinIntensity > bmin,     continue, end
        if s(j).Solidity < 0.8,          continue, end
        sl   = L == j;
        anil = imdilate(sl, strel('disk', 14)) & ~imdilate(sl, strel('disk', 7));
        if mean(R.rbc0(anil)) > 0.3,     continue, end
        plt = plt | sl;
    end
    Lp = bwlabel(plt);
end
