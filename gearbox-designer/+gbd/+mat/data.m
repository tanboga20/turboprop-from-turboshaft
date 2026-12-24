function [T, stamp] = data(name, folder)
%DATA A table of the material library, read and checked.
%   T = gbd.mat.data(name)           data/materials/<name>.csv
%   T = gbd.mat.data(name, folder)   the same file of another folder (for the tests)
%
%   The library is one place for every material of the gearbox:
%     grades        the materials: names, numbers, family, treatment, a note. family 'class'
%                   marks the shared values of a kind of steel, which is no alloy of its own.
%                   weld (yes, limited, no), corrosion (good, fair, poor: without a coating)
%                   and cost (1 cheap to 5) rank them; corrosion and cost are assumptions of
%                   the app, no source gives them on one scale
%     values        one row a number: grade, property, its temperature (T_C; lo_C the lower
%                   one of a mean thermal expansion), value and unit. given is the number as
%                   the source prints it when it was converted. role 'app' is the value the
%                   app takes, 'alt' that of another source, kept beside it. used names the
%                   parts of the app that calculate with it today: production, cad, mass,
%                   thermal, elastic (the files of data/production, data/cad, data/thermal).
%                   basis: min (guaranteed), design (statistical least), typical, mean (of
%                   tests), estimate. how: table, graph (read off), computed
%     properties    names, symbols and units of the properties
%     components    the parts of a gearbox, the kinds of gbd.cad.newPart that stand for them, the
%                   grade of today (gbd.mat.today) and what decides the choice
%     uses          which material serves which part: status flown (a gearbox that flies),
%                   tested (a whole gearbox or its rig), designed (an engine maker's design),
%                   coupon (specimens or single gears), maker (its data sheet), assumed.
%                   choose 1: the automatic choice may take it. proof: the sentence that takes
%                   the place of the standard one of the status, where the source does not name
%                   the alloy (gbd.mat.proof)
%     treatments    coatings and surface treatments
%     gear_classes  the fatigue limits of ISO 6336-5 by treatment and quality. No standard
%                   publishes a limit of its own for an alloy, so a gear takes its class
%     sources       every document with its address and the day it was read
%   Texts are strings, '' for an empty cell; numbers are doubles, NaN for a value nobody
%   gives. source and treatment may name several rows, separated by commas.
%   Error gbd:mat:data, naming file, row and column, for another header, a repeated key, an
%   empty required cell, a word or a reference that is not known, or a text that is no number.
%   A checked table is kept for the MATLAB session until its file changes. For the tables of the app the
%   file is looked at again after AGAIN seconds. stamp is a text that changes with the file, for a caller
%   that keeps what it made of the table.

AGAIN = 2;                                  % s between two looks at a table of the app: a run asks thousands of times
persistent kept own
if isempty(kept)
    [kept, own] = deal(containers.Map(), struct());
end
mine = nargin < 2;
if mine
    if isfield(own, name) && toc(own.(name).at) < AGAIN
        [T, stamp] = deal(own.(name).T, own.(name).stamp);
        return
    end
    folder = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'materials');
end
label = [char(name) '.csv'];
file = fullfile(char(folder), label);
f = java.io.File(file);
stamp = sprintf('%d %d', f.lastModified(), f.length());
if isKey(kept, file) && strcmp(kept(file).stamp, stamp)
    T = kept(file).T;
    if mine
        own.(name) = struct('T', {T}, 'stamp', stamp, 'at', tic);
    end
    return
end
S = schema(char(name));
T = gbd.lib.readLibrary(file, {});
if ~isequal(T.Properties.VariableNames, S.columns)
    error('gbd:mat:data', '%s, row 1: the header must read %s.', label, strjoin(S.columns, ';'));
end
for c = S.columns
    x = strtrim(fillmissing(T.(c{1}), 'constant', ""));
    refuse(x == "" & ~ismember(c{1}, S.optional), label, c{1}, 'the cell is empty');
    if ismember(c{1}, S.numbers)
        bad = x ~= "" & cellfun(@isempty, regexp(cellstr(x), '^-?\d+(\.\d+)?(e-?\d+)?$', 'once'));
        refuse(bad, label, c{1}, 'not a number with a decimal point');
        x = str2double(x);
    end
    T.(c{1}) = x;
end
for c = S.optional(endsWith(S.optional, '_tr'))                % a text that may be left out
    other = regexprep(c{1}, '_tr$', '_en');
    refuse((T.(c{1}) == "") ~= (T.(other) == ""), label, other, 'one language only');
end
key = strings(height(T), 1);
for c = S.key
    key = key + "/" + fillmissing(string(T.(c{1})), 'constant', "");
end
[~, first] = unique(key, 'stable');
refuse(~ismember((1:height(T))', first), label, S.key{1}, 'the key is used twice');
for w = S.words
    refuse(T.(w{1}{1}) ~= "" & ~ismember(T.(w{1}{1}), w{1}{2}), label, w{1}{1}, ...
        ['the word is none of ' strjoin(w{1}{2}, ', ')]);
end
if strcmp(name, 'sources')
    checkSources(T, label);
end
for r = S.refers                                             % {column, file}
    R = gbd.mat.data(r{1}{2}, folder);
    known = arrayfun(@(s) s == "" || all(ismember(strtrim(split(s, ",")), R.id)), T.(r{1}{1}));
    refuse(~known, label, r{1}{1}, ['not in ' r{1}{2} '.csv']);
end
kept(file) = struct('T', {T}, 'stamp', stamp);
end

function checkSources(T, label)
% A text that was read has its address and its date. Only a row that rests on a choice may
% lack both (gbd.lib.ownChoice).
[own, oneSided] = gbd.lib.ownChoice(T.source_tr, T.source_en);
refuse(oneSided, label, 'source_en', 'source or assumption in one language only');
refuse(~own & T.source_url == "", label, 'source_url', ...
    'a source needs its address, https://..., and an assumption says so');
refuse((T.source_url == "") ~= (T.read_date == ""), label, 'read_date', 'address and date must be given together');
end

function S = schema(name)
% The columns of a file, its key, the columns of numbers, those that may be empty, the
% words of a column and the file whose ids it names.
S = struct('columns', {{}}, 'key', {{'id'}}, 'numbers', {{}}, 'optional', {{}}, 'words', {{}}, 'refers', {{}});
switch name
    case 'grades'
        S.columns = {'id', 'name_tr', 'name_en', 'family', 'treatment', 'aliases', 'wnr', 'uns', 'ams', 'en', ...
            'weld', 'corrosion', 'cost', 'condition_tr', 'condition_en', 'note_tr', 'note_en', 'source', 'page'};
        S.numbers = {'cost'};
        S.optional = S.columns([5:15, 19]);
        S.words = {{'family', {'steel', 'stainless', 'nickel', 'titanium', 'aluminium', 'magnesium', 'copper', ...
            'ceramic', 'composite', 'polymer', 'elastomer', 'class'}}, {'treatment', {'carburize', 'nitride', ...
            'through', 't5', 't6', 't7', 'none'}}, {'weld', {'yes', 'limited', 'no'}}, ...
            {'corrosion', {'good', 'fair', 'poor'}}};
        S.refers = {{'source', 'sources'}};
    case 'values'
        S.columns = {'grade', 'property', 'lo_C', 'T_C', 'value', 'unit', 'given', 'role', 'used', 'basis', 'how', ...
            'condition_tr', 'condition_en', 'source', 'page'};
        S.key = {'grade', 'property', 'lo_C', 'T_C', 'role', 'condition_en', 'source', 'value'};
        S.numbers = {'lo_C', 'T_C', 'value'};
        S.optional = S.columns([3, 4, 7, 9, 10, 12, 13, 15]);
        S.words = {{'role', {'app', 'alt'}}, {'basis', {'min', 'design', 'typical', 'mean', 'estimate'}}, ...
            {'how', {'table', 'graph', 'computed'}}};
        S.refers = {{'grade', 'grades'}, {'property', 'properties'}, {'source', 'sources'}};
    case 'properties'
        S.columns = {'id', 'name_tr', 'name_en', 'symbol', 'unit', 'better'};
        S.optional = {'better'};
        S.words = {{'better', {'high', 'low'}}};
    case 'components'
        S.columns = {'id', 'name_tr', 'name_en', 'kind', 'today', 'decides_tr', 'decides_en'};
        S.optional = {'kind', 'today'};
        S.refers = {{'today', 'grades'}};
    case 'uses'
        S.columns = {'component', 'grade', 'status', 'choose', 'treatment', 'where_tr', 'where_en', 'proof_tr', ...
            'proof_en', 'why_tr', 'why_en', 'against_tr', 'against_en', 'source', 'page'};
        S.key = {'component', 'grade'};
        S.numbers = {'choose'};
        S.optional = {'treatment', 'proof_tr', 'proof_en', 'page'};
        S.words = {{'status', {'flown', 'tested', 'near', 'designed', 'coupon', 'maker', 'assumed'}}};
        S.refers = {{'component', 'components'}, {'grade', 'grades'}, {'treatment', 'treatments'}, {'source', 'sources'}};
    case 'treatments'
        S.columns = {'id', 'name_tr', 'name_en', 'components', 'effect_tr', 'effect_en', 'life_factor', 'Tmax_C', ...
            'source', 'page'};
        S.numbers = {'life_factor', 'Tmax_C'};
        S.optional = S.numbers;
        S.refers = {{'components', 'components'}, {'source', 'sources'}};
    case 'gear_classes'
        S.columns = {'id', 'treatment', 'quality', 'sHlim_MPa', 'sFlim_MPa', 'used', 'note_tr', 'note_en', ...
            'source_tr', 'source_en'};
        S.numbers = {'sHlim_MPa', 'sFlim_MPa'};
        S.optional = {'used'};
        S.words = {{'treatment', {'carburize', 'nitride', 'through'}}, {'quality', {'ML', 'MQ', 'ME'}}};
    case 'sources'
        S.columns = {'id', 'source_tr', 'source_en', 'source_url', 'read_date'};
        S.optional = {'source_url', 'read_date'};             % checkSources says when
    otherwise
        error('gbd:mat:data', '%s: not a table of the material library.', name);
end
end

function refuse(bad, label, column, why)
% The error of the first bad row.
k = find(bad, 1);
if ~isempty(k)
    error('gbd:mat:data', '%s, row %d, column %s: %s.', label, k + 1, column, why);
end
end
