function nuc = segmentarNucleo(im)
% SEGMENTARNUCLEO  Núcleo del leucocito en un recorte centrado en la célula.
%   k-means (k = 3) sobre el plano b* de CIELAB: núcleo / RBC y citoplasma / fondo.
%   El núcleo es el clúster con b* más negativo (violeta). Después: apertura,
%   quitar regiones pequeñas y quedarse con los lóbulos cercanos al centro.
    lab = rgb2lab(im2double(im));
    b   = suavizar(lab(:,:,3), 1);
    rng(1)
    et  = imsegkmeans(single(b), 3, 'NumAttempts', 3);
    mb  = zeros(1,3);
    for k = 1:3, mb(k) = mean(b(et == k)); end
    [~, kNuc] = min(mb);

    m = et == kNuc;
    m = imopen(m, strel('disk', 2));
    m = quitarPequenos(m, 100);

    % Semilla: región grande y cercana al centro (el WBC está centrado en el recorte)
    L  = bwlabel(m);
    st = regionprops(L, 'Area', 'Centroid');
    if isempty(st), nuc = m; return, end
    [H, W] = size(m);
    cen  = reshape([st.Centroid], 2, []).';          % [x y]
    area = [st.Area].';
    [~, k0] = min(hypot(cen(:,1) - W/2, cen(:,2) - H/2) - 0.02*area);
    % Lóbulos del mismo núcleo: no muy pequeños y a menos de 85 px de la semilla
    d0   = hypot(cen(:,1) - cen(k0,1), cen(:,2) - cen(k0,2));
    nuc  = ismember(L, find(area >= 0.10*area(k0) & d0 < 85));
    nuc  = ~quitarPequenos(~nuc, 301);               % rellena huecos de hasta 300 px
end
