function bw = quitarPequenos(bw, areaMin)
% QUITARPEQUENOS  Elimina las regiones con área menor que areaMin (clase 15):
%   bwlabel + regionprops('Area') + ismember.
    L  = bwlabel(bw);
    st = regionprops(L, 'Area');
    bw = ismember(L, find([st.Area] >= areaMin));
end
