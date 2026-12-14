function T = resumirMetricas(M, fuentes, metodo)
% RESUMIRMETRICAS  Precisión, recall, F1, error absoluto medio del conteo y error
% relativo, por fuente y por clase. M: N-by-9 [gt det tp] x (WBC, RBC, PLT).
    clases = ["WBC","RBC","PLT"];
    grupos = [unique(fuentes(:))', "Todas"];
    filas = {};
    for g = grupos
        if g == "Todas", sel = true(size(fuentes)); else, sel = fuentes == g; end
        for c = 1:3
            k = 3*(c-1);
            gt = M(sel,k+1);  de = M(sel,k+2);  tp = M(sel,k+3);
            P = sum(tp) / max(sum(de), 1);  R = sum(tp) / max(sum(gt), 1);
            F = 2*P*R / max(P + R, eps);
            mae = mean(abs(de - gt));
            errRel = sum(abs(de - gt)) / max(sum(gt), 1);
            filas(end+1, :) = {metodo, g, clases(c), nnz(sel), sum(gt), sum(de), P, R, F, mae, errRel}; %#ok<AGROW>
        end
    end
    T = cell2table(filas, 'VariableNames', {'metodo','fuente','clase','imagenes','anotados', ...
        'detectados','precision','recall','F1','MAE','errorRelativo'});
end
