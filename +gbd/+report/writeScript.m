function writeScript(res, file)
%WRITESCRIPT Annotated MATLAB script that reproduces a gbd.run result.
%   gbd.report.writeScript(res, file)
%
%   file is the .m file to write (UTF-8; its folder is made when missing). Its name must
%   be a valid MATLAB name, as a script runs by its name (gbd:report:file otherwise).
%   The script calls gbd_setup, sets the independent parameters (every non-derived one
%   of gbd.params.definitions, by step) as fields of the struct S, each with a comment
%   giving its Turkish name, its unit (the choices for a choice) and its source at run
%   time (res.sources; not named when res has no sources), runs res = gbd.run(S) and
%   shows gbd.report.summaryText(res, 'tr'). The derived values appear as comments only:
%   gbd.run ignores derived fields
%   and computes them again. The values are those of res.params, so the script
%   reproduces the result, a failed run included; a run stopped before its values were
%   known (res.params empty) gives an empty S. The script holds no trace references.
%   Every number, in code and in comments, has a decimal point: sprintf('%.10g'), or
%   '%.17g' when ten digits do not give the same double back; a vector as [3 4 5]; NaN
%   for an optional value not given and [] for a blank input.

[folder, name, ext] = fileparts(char(file));
if ~strcmp(ext, '.m') || ~isvarname(name)
    error('gbd:report:file', ['The script file must be a .m file with a valid MATLAB ' ...
        'name (letters, digits and underscores, starting with a letter): %s'], char(file));
end
if ~isempty(folder) && ~isfolder(folder)
    mkdir(folder);
end
defs = gbd.params.definitions();
P = res.params;
src = struct();
if isfield(res, 'sources')
    src = res.sources;
end
steps = {'Adım 1: tasarım sürücüleri', 'Adım 2: ikincil veriler', 'Adım 3: kısıtlar ve hedef'};

head = {
    sprintf('%%%s Turboprop redüksiyon dişli kutusu ön tasarımı (M1): hesabı yeniden üreten betik.', upper(name))
    '%   gbd.report.writeScript ile yazıldı. S, parametre modelinin bağımsız girdilerini'
    '%   tutar; gbd.run(S) türetilen değerleri yeniden hesaplar ve M1 tasarımını hesap'
    '%   iziyle birlikte verir; özet ekrana yazılır. Bir değeri değiştirip betiği yeniden'
    '%   çalıştırarak sonucun nasıl değiştiğini görebilirsiniz.'
    '%   turboprop-gearbox-designer klasörü MATLAB yolunda olmalı ya da betik o klasörden'
    '%   çalıştırılmalı; gbd_setup diğer klasörleri yola ekler.'
    '%   Sayılarda ondalık ayırıcı noktadır.'
    ''
    'gbd_setup;'
    ''
    'S = struct();'
    };
body = {};
for k = 1:numel(steps)
    inStep = defs([defs.step] == k & isfield(P, {defs.id}));
    inputs = inStep(~strcmp({inStep.kind}, 'derived'));
    derived = inStep(strcmp({inStep.kind}, 'derived'));
    if isempty(inputs) && isempty(derived)
        continue
    end
    body{end + 1} = ''; %#ok<AGROW>
    body{end + 1} = ['% ---- ' steps{k}]; %#ok<AGROW>
    code = arrayfun(@(d) sprintf('S.%s = %s;', d.id, codeValue(P.(d.id))), inputs, 'UniformOutput', false);
    width = min(40, max([0, cellfun(@numel, code)]));
    for j = 1:numel(inputs)
        body{end + 1} = sprintf('%-*s  %% %s', width, code{j}, inputComment(inputs(j), src)); %#ok<AGROW>
    end
    if ~isempty(derived)
        body{end + 1} = '% Türetilen değerler (gbd.run bunları yeniden hesaplar; burada yalnızca bilgi için):'; %#ok<AGROW>
        for d = derived
            body{end + 1} = sprintf('%%   %s = %s%s  (%s)', d.id, commentValue(P.(d.id)), ...
                unitText(d.unit), oneLine(d.label_tr)); %#ok<AGROW>
        end
    end
end
tail = {
    ''
    'res = gbd.run(S);'
    'disp(gbd.report.summaryText(res, ''tr''));'
    };
txt = strjoin([head; body(:); tail], newline);

fid = fopen(file, 'w', 'n', 'UTF-8');
if fid < 0
    error('gbd:report:file', 'Cannot write %s.', char(file));
end
closer = onCleanup(@() fclose(fid));
fprintf(fid, '%s\n', txt);
end

function s = inputComment(d, src)
% Turkish name, unit or choices, and source of an input ('verilmedi' for a blank input
% or an optional one not given; left out when the result does not hold the sources).
if strcmp(d.type, 'choice')
    what = sprintf('(seçenekler: %s)', strjoin(d.choices, ', '));
else
    what = sprintf('[%s]', d.unit);
end
s = sprintf('%s %s', oneLine(d.label_tr), what);
if isfield(src, d.id)
    from = oneLine(src.(d.id));
    if isempty(from)
        from = 'verilmedi';
    end
    s = sprintf('%s; kaynak: %s', s, from);
end
end

function s = codeValue(v)
% A value as MATLAB code: a quoted choice, a number or a row of numbers, [] when blank.
if ischar(v) || isstring(v)
    s = ['''' strrep(char(v), '''', '''''') ''''];
elseif isempty(v)
    s = '[]';
elseif isscalar(v)
    s = exactNumber(v);
else
    s = ['[' strjoin(arrayfun(@exactNumber, v, 'UniformOutput', false), ' ') ']'];
end
end

function s = exactNumber(x)
% x with a decimal point, in ten significant digits when they give x back, else in 17.
s = sprintf('%.10g', x);
if ~isnan(x) && str2double(s) ~= x
    s = sprintf('%.17g', x);
end
end

function s = commentValue(v)
% A derived value for a comment: ten significant digits; [] while it cannot be computed.
if isempty(v)
    s = '[]';
elseif isscalar(v)
    s = sprintf('%.10g', v);
else
    s = ['[' strjoin(arrayfun(@(x) sprintf('%.10g', x), v, 'UniformOutput', false), ' ') ']'];
end
end

function u = unitText(unit)
% ' rpm' after a number; nothing for a pure number.
if isempty(unit) || strcmp(unit, '–')
    u = '';
else
    u = [' ' unit];
end
end

function s = oneLine(s)
% Text for a comment: on one line.
s = strtrim(regexprep(char(s), '\s+', ' '));
end
