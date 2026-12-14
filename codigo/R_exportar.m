function R_exportar()
%% R_exportar — Live Scripts (.mlx), su exportación a HTML/PDF y el HTML del código
% Ejecutar una vez al final. Crea codigo/live/*.mlx e informe/ (HTML y PDF).
aqui = fileparts(mfilename('fullpath'));  cd(aqui)
raiz    = fullfile(aqui, '..');
dirLive = fullfile(aqui, 'live');                 if ~exist(dirLive, 'dir'), mkdir(dirLive); end
dirInf  = fullfile(raiz, 'informe');              if ~exist(dirInf, 'dir'), mkdir(dirInf); end
dirCod  = fullfile(dirInf, 'codigo_html');        if ~exist(dirCod, 'dir'), mkdir(dirCod); end
scripts = ["G8_Proyecto_Final", "E1_clasico_txl", "E2_yolo_entrenar", "E3_yolo_evaluar", "E4_wbc_clasico", ...
           "E5_wbc_cnn", "E6_sistema_completo", "E7_imagenes_diagrama", "E8_plaquetas_tophat"];

%% 1) Scripts .m -> Live Scripts .mlx
for f = scripts
    matlab.internal.liveeditor.openAndSave(char(fullfile(aqui, f + ".m")), char(fullfile(dirLive, f + ".mlx")));
    fprintf('Live Script: %s.mlx\n', f)
end

%% 2) Ejecutar el Live Script principal y exportarlo con sus resultados
principal = char(fullfile(dirLive, "G8_Proyecto_Final.mlx"));
ejecutado = false;
try
    matlab.internal.liveeditor.executeAndSave(principal);
    ejecutado = true;
    disp('Live Script principal ejecutado y guardado con resultados.')
catch e
    disp(['executeAndSave no disponible: ' e.message])
end
cd(aqui)
export(principal, char(fullfile(dirInf, "G8_Proyecto_Final.html")), Run = ~ejecutado);
cd(aqui)
export(principal, char(fullfile(dirInf, "G8_Proyecto_Final.pdf")), Run = ~ejecutado);
cd(aqui)
disp('Exportado: informe/G8_Proyecto_Final.html y .pdf')

%% 3) HTML del código (publish sin ejecutar)
op = struct('format', 'html', 'evalCode', false, 'showCode', true, 'outputDir', dirCod);
archivos = [fullfile(aqui, scripts + ".m"), string(fullfile(aqui, 'funciones', {dir(fullfile(aqui, 'funciones', '*.m')).name}))];
nombres = strings(size(archivos));
for k = 1:numel(archivos)
    publish(char(archivos(k)), op);
    [~, nombres(k)] = fileparts(archivos(k));
end
cd(aqui)
% índice
fid = fopen(fullfile(dirCod, 'index.html'), 'w', 'n', 'UTF-8');
fprintf(fid, '<!DOCTYPE html><html lang="es"><head><meta charset="utf-8"><title>Código G8</title>');
fprintf(fid, '<style>body{font-family:Arial,sans-serif;max-width:900px;margin:40px auto;color:#222}h1{color:#3A0F1C}li{margin:4px 0}a{color:#1F6FA8}</style></head><body>');
fprintf(fid, '<h1>Código MATLAB — Grupo 8 · Conteo de glóbulos</h1><p>Scripts en orden de ejecución y funciones reutilizables. El Live Script principal con resultados está en <a href="../G8_Proyecto_Final.html">G8_Proyecto_Final.html</a>.</p><h2>Scripts</h2><ul>');
for k = 1:numel(scripts), fprintf(fid, '<li><a href="%s.html">%s.m</a></li>', nombres(k), nombres(k)); end
fprintf(fid, '</ul><h2>Funciones (codigo/funciones)</h2><ul>');
for k = numel(scripts)+1:numel(nombres), fprintf(fid, '<li><a href="%s.html">%s.m</a></li>', nombres(k), nombres(k)); end
fprintf(fid, '</ul></body></html>');
fclose(fid);
disp('R_exportar listo')
end
