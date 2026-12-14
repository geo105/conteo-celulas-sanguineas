% Diagnóstico del entorno MATLAB (toolboxes, GPU, add-ons) -> ../resultados/entorno.txt
fid = fopen(fullfile('..','resultados','entorno.txt'), 'w');
fprintf(fid, '%s\n', evalc('ver'));
try
    g = gpuDevice;  fprintf(fid, 'GPU: %s | memoria %.1f GB | compute %s\n', g.Name, g.TotalMemory/1e9, g.ComputeCapability);
catch e
    fprintf(fid, 'GPU: no disponible (%s)\n', e.message);
end
try
    sp = matlabshared.supportpkg.getInstalled;
    for k = 1:numel(sp), fprintf(fid, 'SUPPORTPKG: %s | %s\n', sp(k).Name, sp(k).InstalledVersion); end
catch e
    fprintf(fid, 'SUPPORTPKG: error (%s)\n', e.message);
end
try
    ad = matlab.addons.installedAddons;
    for k = 1:height(ad), fprintf(fid, 'ADDON: %s | %s | %s\n', ad.Name(k), ad.Version(k), ad.Identifier(k)); end
catch e
    fprintf(fid, 'ADDON: error (%s)\n', e.message);
end
fn = {'yolov8ObjectDetector','trainYOLOv8ObjectDetector','yolov4ObjectDetector','trainYOLOv4ObjectDetector', ...
      'yoloxObjectDetector','trainYOLOXObjectDetector','trainYOLOv2ObjectDetector','imagePretrainedNetwork', ...
      'squeezenet','resnet18','mobilenetv2','googlenet','imsegsam','segmentAnythingModel','trainnet','trainNetwork', ...
      'fitcecoc','fitcsvm','evaluateObjectDetection','bboxOverlapRatio'};
for k = 1:numel(fn), fprintf(fid, 'FUNC %-28s %s\n', fn{k}, which(fn{k})); end
fprintf(fid, 'CPU cores: %d\n', feature('numcores'));
fclose(fid);
disp('entorno listo')
