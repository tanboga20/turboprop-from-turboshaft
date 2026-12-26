function r = figuresStep(C)
%FIGURESSTEP The drawings of the design as pictures, the 3-D view among them, read back.

res = C.got.design;
folder = fullfile(C.folder, 'Resimler');
files = gbd.report.figures(res, folder, C.lang);
items = gbd.accept.item();
for f = files
    [~, name, ext] = fileparts(f{1});
    X = imread(f{1});
    items(end + 1) = readItem([name ext], numel(unique(X)) > 2); %#ok<AGROW>
end
lost = setdiff(gbd.report.figures(res), {dir(fullfile(folder, '*.png')).name});
for name = reshape(lost, 1, [])
    items(end + 1) = gbd.accept.item({name{1}, name{1}}, 'error', ...
        gbd.calc.shared.say('accept_file_missing')); %#ok<AGROW>
end
r = gbd.accept.outcome(items, [], [], files);
end
