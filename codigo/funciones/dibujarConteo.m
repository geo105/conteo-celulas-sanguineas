function dibujarConteo(im, Lr, Lw, Lp)
% DIBUJARCONTEO  Muestra el resultado: RBC coloreados con labeloverlay y una
% cruz roja en su centroide, WBC en un recuadro azul, plaquetas en círculo verde.
    imshow(labeloverlay(im, Lr, 'Transparency', 0.6)), hold on
    c = centroides(Lr);
    if ~isempty(c), plot(c(:,1), c(:,2), 'r+', 'MarkerSize', 9, 'LineWidth', 2), end
    sw = regionprops(Lw, 'BoundingBox');
    for k = 1:numel(sw)
        rectangle('Position', sw(k).BoundingBox, 'EdgeColor', 'b', 'LineWidth', 2.5)
    end
    c = centroides(Lp);
    if ~isempty(c), plot(c(:,1), c(:,2), 'go', 'MarkerSize', 13, 'LineWidth', 2.5), end
    hold off
end
