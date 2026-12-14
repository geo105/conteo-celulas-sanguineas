function [J, s] = prepararFrotis(I, s, ref, usarColor, usarEscala)
% PREPARARFROTIS  Normaliza color (Reinhard) y escala (calibración por fuente).
    J = I(:,:,1:3);
    if usarColor, J = normalizarColor(J, ref); end
    if ~usarEscala, s = 1; end
    if abs(s - 1) > 0.03, J = imresize(J, s); end
end
