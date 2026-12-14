function c = centroides(L)
% CENTROIDES  Centroides [x y] de las regiones de una matriz de etiquetas.
    s = regionprops(L, 'Centroid');
    c = cat(1, s.Centroid);
    if isempty(c), c = zeros(0, 2); end
    c = c(all(isfinite(c), 2), :);
end
