function data = redimensionarDatos(data, inputSize)
% REDIMENSIONARDATOS  Lleva imagen y cajas al tamaño de entrada de la red.
%   data = {I, cajas, etiquetas}
    I = data{1};
    if size(I,3) == 1, I = repmat(I, 1, 1, 3); end
    if size(I,3) > 3,  I = I(:,:,1:3); end
    escala = inputSize(1:2) ./ [size(I,1) size(I,2)];
    data{1} = im2single(imresize(I, inputSize(1:2)));
    if ~isempty(data{2})
        b = bboxresize(data{2}, escala);
        b(:,1:2) = max(b(:,1:2), 1);
        b(:,3) = min(b(:,3), inputSize(2) - b(:,1) + 1);
        b(:,4) = min(b(:,4), inputSize(1) - b(:,2) + 1);
        ok = b(:,3) >= 1 & b(:,4) >= 1;
        data{2} = b(ok,:);  data{3} = data{3}(ok);
    end
end
