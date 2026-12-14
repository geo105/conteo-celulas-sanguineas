function J = suavizar(I, sigma)
% SUAVIZAR  Filtro gaussiano espacial (clase 5): fspecial + imfilter.
%   J = suavizar(I, sigma)
    n = 2*ceil(3*sigma) + 1;                 % tamaño del kernel (cubre ±3 sigma)
    h = fspecial('gaussian', n, sigma);
    J = imfilter(I, h, 'replicate');
end
