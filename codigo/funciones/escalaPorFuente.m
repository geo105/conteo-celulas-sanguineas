function esc = escalaPorFuente(Ttr, infoTr)
% ESCALAPORFUENTE  Calibración de escala con el split de entrenamiento: factor que
% lleva el diámetro típico de un glóbulo rojo (~7,5 um) a 100 px, como en BCCD.
% Equivale a conocer los micrómetros por píxel de cada microscopio.
    fuentes = unique(infoTr.fuente);
    esc = dictionary(string.empty, double.empty);
    for f = fuentes(:)'
        T = Ttr(infoTr.fuente == f, :);
        d = [];
        for i = 1:height(T)
            b = T.RBC{i};
            if ~isempty(b), d = [d; mean(b(:,3:4), 2)]; end %#ok<AGROW>
        end
        esc(f) = 100 / median(d);
    end
end
