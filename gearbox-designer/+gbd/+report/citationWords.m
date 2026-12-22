function [s, found] = citationWords(s, lang)
%CITATIONWORDS A text with each file of the earlier T700 study named in words.
%   [s, found] = gbd.report.citationWords(s, lang)
%
%   A file of the earlier study (turboprop-from-turboshaft) whose name holds an
%   underscore is cited as a file only in a source column or a source line (the inputs'
%   sources, the reference of a step, the source notes of the FEA tool). Every other text
%   a reader sees (a guide, a note, a caption, a reason) names it in words, in lang
%   ('tr' or 'en'), from the dictionary rows earlier_file_<name> (data/strings):
%   "rgb_layout.m:49-50, 114" reads "önceki T700 çalışmasının yerleşim betiği" / "the
%   earlier T700 study's layout script"; a file without a row of its own reads
%   earlier_file, "önceki T700 çalışmasının bir dosyası". Its folder, its lines and a
%   "legacy " before it go with it; a name repeated next to itself ("X; X") is kept once.
%   A Turkish case ending after an apostrophe (rgb_inputs.m'deki, tooth_sets'in) is
%   joined to the words by their vowel harmony: "girdi dosyasındaki", "betiğinin"; the
%   trace's own texts keep their form, which the fixtures of the study record.
%   A file of this app (its data, its outputs: bearing_ec.csv, gearbox_design.m) stays
%   a citation. found lists the citations replaced, in order: the guard of the tests
%   (NotationTest) calls a text that still holds one, outside a source place, a leak.

persistent own repeats
if isempty(own)
    root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    files = [dir(fullfile(root, 'data', '*.csv')); dir(fullfile(root, 'data', 'strings', '*.csv'))];
    own = [{files.name}, {'gearbox_design.m', 'gearbox_workbook.xlsx', 'gearbox_3d.png', ...
        'mass_breakdown.png', 'safety_factors.png', 'architectures.png', 'settings.json'}];
    repeats = struct();
end
T = gbd.ui.str(lang);
if ~isfield(repeats, lang)                      % the words of the earlier files, twice in a row
    w = reshape(struct2cell(T), 1, []);
    w = w(startsWith(w, {'önceki T700 çalışmasının', 'the earlier T700 study'''}) | ...
        strcmp(w, T.earlier_file));
    repeats.(lang) = cellfun(@(x) ['(' regexptranslate('escape', x) ')(?:[;,] ' ...
        regexptranslate('escape', x) ')+'], w, 'UniformOutput', false);
end
s = char(s);
pattern = ['(legacy |önceki çalışmanın )?(?<![\w./*-])(?:[\w./*-]*/)?([\w*-]*_[\w*-]*)' ...
    '\.(m|py|mat|txt|csv|png|pdf|json)(:\d+(?:[-–]\d+)?(?:, ?\d+(?:[-–]\d+)?)*)?(?![\w])' ...
    '(''[a-zçğıöşü]+)?'];
[tok, at, to] = regexp(s, pattern, 'tokens', 'start', 'end');
found = {};
for k = numel(tok):-1:1
    name = tok{k}{2};
    if any(strcmp([name '.' tok{k}{3}], own))
        continue                                % a file of this app: a citation
    end
    found = [{s(at(k):to(k))}, found]; %#ok<AGROW>
    key = ['earlier_file_' name];
    if isfield(T, key)
        words = T.(key);
    else
        words = T.earlier_file;
    end
    s = [s(1:at(k) - 1) inflected(words, tok{k}{5}) s(to(k) + 1:end)];
end
% the same words twice in a row, as "rgb_layout; rgb_layout.m:42" leaves them
for p = repeats.(lang)
    s = regexprep(s, p{1}, '$1');
end
end

function w = inflected(w, ending)
% The words with the Turkish case ending written after the apostrophe of a file name;
% the words end in a possessive (dosyası, betiği), so the ending takes its n.
if isempty(ending)
    return
end
e = ending(2:end);
back = any(regexp(w, '[aıou][^aıoueiöü]*$', 'once'));
cases = {'^(n?d|t)[ae]ki$', 'ndaki', 'ndeki'; '^(n?d|t)[ae]$', 'nda', 'nde'; ...
    '^(n?d|t)[ae]n$', 'ndan', 'nden'; '^n?[ıiuü]n$', 'nın', 'nin'; ...
    '^[yn]?[ıiuü]$', 'nı', 'ni'; '^[yn]?[ae]$', 'na', 'ne'};
for k = 1:size(cases, 1)
    if ~isempty(regexp(e, cases{k, 1}, 'once'))
        w = [w cases{k, 3 - back}];
        return
    end
end
if strcmp(e, 's')                               % an English possessive
    w = [w '''s'];
else
    w = [w '''' e];
end
end
