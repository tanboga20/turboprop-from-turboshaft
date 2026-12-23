function [ch, changed] = readChoice(ch, S)
%READCHOICE A chosen design in the form the runs take, and the inputs that changed since.
%   ch = gbd.arch.readChoice(ch)
%   [ch, changed] = gbd.arch.readChoice(ch, S)
%
%   ch is a choice of gbd.arch.choice, also one that went through a project file (JSON gives
%   a struct array as a column and an empty text as []). It is returned with the fields of
%   gbd.arch.choice, stage as a row and a missing face load factor as NaN (that of the
%   ordinary search). [] stays [].
%   changed (1xn cellstr) names the inputs whose values S (gbd.params.Registry toStruct)
%   gives otherwise than ch was made with, in the order of the parameter model: the choice
%   is out of date when it is not empty. An input the choice does not know, one a later
%   version of the app added, counts as changed too.
%   Error gbd:arch:choice when ch is no choice, naming the field.

changed = cell(1, 0);
if isempty(ch)
    ch = [];
    return
end
if ~(isstruct(ch) && isscalar(ch))
    error('gbd:arch:choice', 'A chosen design is a struct (gbd.arch.choice).');
end
blank = struct('goal', '', 'arch', '', 'teeth', [], 'stage', [], 'detail', struct(), 'inputs', struct(), ...
    'why_tr', '', 'why_en', '');
for f = reshape(fieldnames(blank), 1, [])
    if ~isfield(ch, f{1}) || isempty(ch.(f{1})) && ~isstruct(ch.(f{1}))
        ch.(f{1}) = blank.(f{1});
    end
    if ischar(blank.(f{1}))
        ch.(f{1}) = char(ch.(f{1}));
    end
end
ch = orderfields(rmfield(ch, setdiff(fieldnames(ch), fieldnames(blank))), blank);
if ~isstruct(ch.teeth) || isempty(fieldnames(ch.teeth))
    error('gbd:arch:choice', 'The chosen design has no tooth counts (teeth).');
end
st = ch.stage;
if ~isstruct(st) || isempty(st) || ~all(isfield(st, {'mn', 'psi'}))
    error('gbd:arch:choice', 'The chosen design has no stages with a module and a face width (stage).');
end
K = NaN(1, numel(st));
if isfield(st, 'KHb')
    given = ~arrayfun(@(x) isempty(x.KHb), st);
    K(given) = [st(given).KHb];
end
ch.stage = struct('mn', {st.mn}, 'psi', {st.psi}, 'KHb', num2cell(K));
if nargin < 2
    return
end
now = gbd.arch.inputTexts(S);
for id = reshape(fieldnames(now), 1, [])
    if ~isfield(ch.inputs, id{1}) || ~strcmp(char(ch.inputs.(id{1})), now.(id{1}))
        changed{end + 1} = id{1}; %#ok<AGROW>
    end
end
end
