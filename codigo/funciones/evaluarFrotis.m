function fila = evaluarFrotis(Lw, Lr, Lp, gtW, gtR, gtP, s)
% EVALUARFROTIS  Compara detecciones (centroides) con las cajas anotadas.
%   Devuelve [anotados detectados aciertos] para WBC, RBC y PLT (1x9).
%   Las cajas se llevan a la misma escala s que la imagen procesada.
    esc = @(b) [b(:,1:2)*s, b(:,3:4)*s];
    fila = [contar(gtW, Lw, 0) contar(gtR, Lr, 0) contar(gtP, Lp, 5)];
    function v = contar(gt, L, margen)
        if isempty(gt), gt = zeros(0,4); end
        gt = esc(gt);
        c = centroides(L);
        cajas = [gt(:,1:2), gt(:,1:2) + gt(:,3:4) - 1];
        v = [size(gt,1), size(c,1), emparejarCajas(cajas, c, margen)];
    end
end
