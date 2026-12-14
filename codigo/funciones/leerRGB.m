function im = leerRGB(ruta)
% LEERRGB  imread que devuelve siempre 3 canales (algunos BMP traen un 4.º canal).
    im = imread(ruta);
    if size(im, 3) > 3, im = im(:,:,1:3); end
end
