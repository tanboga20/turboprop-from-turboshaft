function [out, layouts] = library(what, folder)
%LIBRARY The finite element results of the library engines, which come with the app.
%   T = gbd.fea.library('results')   every stored result, a table with the columns engine,
%        arch, analysis, part, label_tr, label_en, key (gbd.fea.fingerprint), state, the check
%        that decides, its value, limit and unit (gbd.fea.verdict), and seconds
%   [R, L] = gbd.fea.library(engine)   the results themselves of one engine, a struct array as
%        gbd.fea.compute gives it with the field arch, and the layouts of the engine
%        (gbd.fea.libraryRuns); both empty when there are none
%   gbd.fea.library(what, folder) reads another folder than data/fea. make_fea_results.m
%   writes the files <engine>.csv and <engine>.mat.

if nargin < 2 || isempty(folder)
    folder = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'fea');
end
layouts = gbd.fea.layoutsOf(struct('candidates', []));
if ~strcmp(what, 'results')
    file = fullfile(folder, [char(what) '.mat']);
    out = [];
    if isfile(file)
        q = load(file, 'records', 'layouts');
        [out, layouts] = deal(q.records, q.layouts);
        if ~isfield(layouts, 'left')           % a file from before gbd.fea.layoutsOf gave the field
            [layouts.left] = deal('');
        end
    end
    return
end
names = {'engine', 'arch', 'analysis', 'part', 'label_tr', 'label_en', 'key', 'state', 'check', 'value', 'limit', ...
    'unit', 'seconds'};
numeric = ismember(names, {'part', 'value', 'limit', 'seconds'});
kinds = repmat({'string'}, 1, numel(names));
kinds(numeric) = {'double'};
out = table('Size', [0, numel(names)], 'VariableNames', names, 'VariableTypes', kinds);
files = dir(fullfile(folder, '*.csv'));
for f = reshape(files(~strcmp({files.name}, 'code.csv')), 1, [])
    opts = delimitedTextImportOptions('Delimiter', ';', 'VariableNames', names, 'VariableTypes', kinds, 'DataLines', 2, ...
        'Encoding', 'UTF-8');
    out = [out; readtable(fullfile(folder, f.name), opts)]; %#ok<AGROW>
end
for n = names(~numeric)
    out.(n{1})(ismissing(out.(n{1}))) = "";
end
end
