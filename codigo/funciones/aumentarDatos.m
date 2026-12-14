function data = aumentarDatos(data)
% AUMENTARDATOS  Aumento de datos para el detector: volteo horizontal/vertical
% aleatorio y pequeña variación de color (las tinciones cambian entre laboratorios).
    I = data{1};
    if size(I,3) > 3, I = I(:,:,1:3); end
    if size(I,3) == 1, I = repmat(I, 1, 1, 3); end
    I = jitterColorHSV(I, Contrast=0.2, Hue=0.03, Saturation=0.15, Brightness=0.15);
    tform = randomAffine2d(XReflection=true, YReflection=true);
    vista = affineOutputView(size(I), tform, BoundsStyle="centerOutput");
    I = imwarp(I, tform, OutputView=vista);
    [b, idx] = bboxwarp(data{2}, tform, vista, OverlapThreshold=0.25);
    data = {I, b, data{3}(idx)};
end
