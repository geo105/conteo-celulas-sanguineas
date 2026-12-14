function T = leerTablaWBC(archivo)
% LEERTABLAWBC  Lee datos/WBC_tipos.csv con las columnas de texto como string.
    op = detectImportOptions(archivo, 'TextType', 'string');
    op = setvartype(op, {'archivo', 'fuente', 'mascara'}, 'string');
    T = readtable(archivo, op);
    T.mascara(ismissing(T.mascara)) = "";
end
