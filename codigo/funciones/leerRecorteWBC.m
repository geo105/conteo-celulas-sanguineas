function [I, gtN, gtC] = leerRecorteWBC(fila, dirDatos, lado)
% LEERRECORTEWBC  Devuelve el recorte del leucocito (lado x lado) y, si existen,
% las máscaras expertas de núcleo (255) y célula completa (>0).
    I = imread(fullfile(dirDatos, fila.archivo));
    if size(I,3) > 3, I = I(:,:,1:3); end
    gtN = [];  gtC = [];
    if fila.fuente == "PBC"
        % caja del leucocito + 20 % de margen, recortada como cuadrado
        c = [fila.x + fila.w/2, fila.y + fila.h/2];
        m = 1.2 * max(fila.w, fila.h);
        r = round([c(1) - m/2, c(2) - m/2, m, m]);
        I = imcrop(I, r);
    elseif strlength(fila.mascara) > 0
        M = imread(fullfile(dirDatos, fila.mascara));
        M = M(:,:,1);
        gtN = imresize(M == 255, [lado lado], 'nearest');
        gtC = imresize(M > 0,    [lado lado], 'nearest');
    end
    I = imresize(I, [lado lado]);
end
