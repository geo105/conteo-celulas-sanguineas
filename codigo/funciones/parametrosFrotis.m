function P = parametrosFrotis()
% PARAMETROSFROTIS  Parámetros del método clásico (ajustados en BCCD, escala en
% la que un glóbulo rojo mide ~100 px). Las demás bases se llevan a esa escala.
    P.bthr     = -18;   % b* < bthr  -> violeta (núcleo de WBC o plaqueta)
    P.nucMin   = 600;   % área mínima (px) de un trozo de núcleo
    P.pltMin   = 60;    % área mínima de una plaqueta
    P.pltMax   = 700;   % área máxima de una plaqueta
    P.pltB     = -25;   % la plaqueta debe tener algún píxel con b* < pltB
    P.wbcClose = 15;    % radio del cierre que une los lóbulos del núcleo
    P.wbcMin   = 2000;  % área mínima de un WBC
    P.excl     = 30;    % margen alrededor del WBC que no se usa para buscar RBC
    P.openR    = 4;     % radio de la apertura de la máscara RBC
    P.rbcSmall = 400;   % quita trozos de RBC menores a esta área
    P.h        = 3;     % profundidad de los marcadores del watershed
    P.rbcFrac  = 0.35;  % un RBC debe medir al menos 35 % del área mediana
end
