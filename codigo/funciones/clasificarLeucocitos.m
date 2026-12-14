function [tipo, prob, recortes] = clasificarLeucocitos(I, Lw, s, red, tipos)
% CLASIFICARLEUCOCITOS  Recorta cada leucocito detectado y lo clasifica con la CNN.
%   La caja del núcleo (en la imagen normalizada y escalada por s) se lleva a la
%   imagen original, se amplía para incluir el citoplasma y se recorta como cuadrado.
    st = regionprops(Lw, 'BoundingBox', 'Area');
    [~, orden] = sort([st.Area], 'descend');   st = st(orden);
    tipo = strings(0);  prob = [];  recortes = {};
    for k = 1:numel(st)
        b = st(k).BoundingBox / s;
        c = b(1:2) + b(3:4)/2;
        m = 1.8 * max(b(3:4));
        r = imcrop(I(:,:,1:3), round([c(1) - m/2, c(2) - m/2, m, m]));
        r = imresize(r, [227 227]);
        p = minibatchpredict(red, single(r));
        [pmax, idx] = max(p);
        tipo(end+1) = tipos(idx); %#ok<AGROW>
        prob(end+1) = pmax; %#ok<AGROW>
        recortes{end+1} = r; %#ok<AGROW>
    end
end
