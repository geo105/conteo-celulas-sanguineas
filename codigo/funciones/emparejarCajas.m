function nAciertos = emparejarCajas(cajas, puntos, margen)
% EMPAREJARCAJAS  Cuenta cuántas cajas anotadas tienen una detección dentro.
%   cajas  : N-by-4 [xmin ymin xmax ymax] (anotaciones del dataset)
%   puntos : M-by-2 [x y] (centroides detectados)
%   Emparejamiento uno a uno: cada detección se asigna a la primera caja libre
%   que la contiene (con un margen en píxeles).
    nAciertos = 0;
    if isempty(cajas) || isempty(puntos), return, end   % imagen sin anotaciones o sin detecciones
    cajas  = reshape(cajas, [], 4);
    puntos = reshape(puntos, [], 2);
    usada = false(size(cajas, 1), 1);
    for j = 1:size(puntos, 1)
        x = puntos(j,1);  y = puntos(j,2);
        dentro = find(~usada & x >= cajas(:,1) - margen & x <= cajas(:,3) + margen ...
                             & y >= cajas(:,2) - margen & y <= cajas(:,4) + margen, 1);
        if ~isempty(dentro), usada(dentro) = true; end
    end
    nAciertos = sum(usada);
end
