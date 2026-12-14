function [Lr, nR, D] = separarWatershed(bw, h, fracMin)
% SEPARARWATERSHED  Separa objetos que se tocan con watershed controlado por
% marcadores sobre la transformada de distancia (clase 16).
%   bw      : máscara binaria de glóbulos rojos
%   h       : profundidad mínima de un mínimo regional (marcador)
%   fracMin : se descartan regiones menores que fracMin * área mediana
%   Lr      : etiquetas 1..nR de los glóbulos separados
%   D       : transformada de distancia suavizada (para mostrarla)
    D  = suavizar(bwdist(~bw), 2);          % distancia de cada píxel al borde
    D2 = -D;                                % los centros pasan a ser mínimos
    mk = imextendedmin(D2, h);              % marcadores: mínimos con profundidad >= h
    D2 = imimposemin(D2, mk);               % solo esos mínimos se inundan
    L  = watershed(D2);
    L(~bw) = 0;

    st = regionprops(L, 'Area');
    a  = [st.Area];
    if ~any(a), Lr = zeros(size(bw)); nR = 0; return, end
    keep = find(a >= fracMin*median(a(a > 0)));
    Lr = zeros(size(bw));
    for k = 1:numel(keep)
        Lr(L == keep(k)) = k;               % etiquetas consecutivas
    end
    nR = numel(keep);
end
