function [Ttr, Tval, Tte, info] = cargarTXL(dirTXL)
% CARGARTXL  Lee TXL-PBC (Gan et al., Sci Data 2025) y devuelve una tabla por split.
%   Cada tabla tiene imageFilename y una columna de cajas [x y w h] por clase
%   (WBC, RBC, PLT), lista para boxLabelDatastore. info: archivo, split, fuente.
    info = readtable(fullfile(dirTXL, 'imagenes_txl.csv'), 'TextType', 'string');
    A    = readtable(fullfile(dirTXL, 'anotaciones_txl.csv'), 'TextType', 'string');
    n = height(info);
    WBC = cell(n,1);  RBC = cell(n,1);  PLT = cell(n,1);  img = strings(n,1);
    for i = 1:n
        img(i) = fullfile(dirTXL, 'images', info.split(i), info.archivo(i));
        a = A(A.archivo == info.archivo(i), :);
        W = info.ancho(i);  H = info.alto(i);
        WBC{i} = recortarCajas(a{a.clase=="WBC", ["x","y","w","h"]}, W, H);
        RBC{i} = recortarCajas(a{a.clase=="RBC", ["x","y","w","h"]}, W, H);
        PLT{i} = recortarCajas(a{a.clase=="PLT", ["x","y","w","h"]}, W, H);
    end
    T = table(cellstr(img), WBC, RBC, PLT, 'VariableNames', {'imageFilename','WBC','RBC','PLT'});
    Ttr  = T(info.split == "train", :);
    Tval = T(info.split == "val", :);
    Tte  = T(info.split == "test", :);
end

function b = recortarCajas(b, W, H)
% Recorta las cajas al borde de la imagen y descarta las degeneradas.
    if isempty(b), b = zeros(0,4); return, end
    x1 = max(b(:,1), 1);  y1 = max(b(:,2), 1);
    x2 = min(b(:,1) + b(:,3) - 1, W);  y2 = min(b(:,2) + b(:,4) - 1, H);
    b = [x1, y1, x2 - x1 + 1, y2 - y1 + 1];
    b = b(b(:,3) >= 2 & b(:,4) >= 2, :);
end
