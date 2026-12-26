function [M, msg] = decode(text)
%DECODE A drawing from the text gbd.sketch.encode wrote.
%   [M, msg] = gbd.sketch.decode(text) checks everything it reads, for a file may have been
%   changed by hand: an entity that is none (gbd.sketch.entity), lies on no layer or shows a
%   block that is not there is left out, so is a constraint between places that are not
%   there, and msg (gbd.sketch.refusal) says how many were. A
%   text that is no drawing gives an empty one (gbd.sketch.empty) and a msg.

M = gbd.sketch.empty();
msg = gbd.sketch.refusal();
if isempty(text)
    return
end
try
    J = jsondecode(char(text));
    if ~isstruct(J) || ~isscalar(J) || ~isequal(J.format, 1)
        error('gbd:sketch:decode', 'No drawing.');
    end
    layers = M.layers([]);
    for one = rowsOf(J.layers)
        [N, bad] = gbd.sketch.layers(struct('layers', layers, 'current', '', 'blocks', M.blocks, ...
            'entities', M.entities), 'layer_add', one);
        if ~isempty(bad)
            error('gbd:sketch:decode', 'No layer.');
        end
        layers = N.layers;
    end
    if isempty(layers)
        error('gbd:sketch:decode', 'No layers.');
    end
    M.layers = reshape(layers, 1, []);
    M.current = layers(1).name;
    if any(strcmp({layers.name}, J.current))
        M.current = char(J.current);
    end
    if isfield(J, 'paper') && isstruct(J.paper)     % a drawing of an earlier version has none
        [M, bad] = gbd.sketch.paper(M, J.paper);
        if ~isempty(bad)
            msg = bad;
        end
    end
    left = 0;
    for one = rowsOf(J.blocks)                      % a block may show those before it
        [E, bad] = entitiesOf(one.entities, M);
        left = left + bad;
        name = char(one.name);
        if isempty(name) || any(strcmpi({M.blocks.name}, name)) || numel(one.base) ~= 2
            left = left + 1;
        else
            M.blocks(end + 1) = struct('name', name, 'base', reshape(one.base, 1, 2), 'entities', E);
        end
    end
    [M.entities, bad] = entitiesOf(J.entities, M);
    left = left + bad;
    for one = rowsOf(J.constraints)
        refs = one.refs;
        if numel(refs) == 2
            refs = reshape(refs, 1, 2);
        end
        used = [M.entities.id, M.constraints.id];
        try
            bad = ~isempty(gbd.sketch.fits(M, one.type, refs)) || ~isscalar(one.id) || any(used == one.id);
        catch                                       % a type that does not exist
            bad = true;
        end
        if ~bad
            M.constraints(end + 1) = struct('id', one.id, 'type', one.type, 'refs', refs);
        end
        left = left + bad;
    end
    M.next = max([0, M.entities.id, M.constraints.id, J.next - 1]) + 1;
    if left > 0
        msg = gbd.sketch.refusal('load_partial', left);
    end
catch
    M = gbd.sketch.empty();
    msg = gbd.sketch.refusal('load_bad');
end
end

function [E, left] = entitiesOf(J, M)
% The entities of a list, each checked, and the number of those left out.
J = rowsOf(J);
new = cell(1, numel(J));
ids = zeros(1, numel(J));
for k = 1:numel(J)
    e = J(k);
    if iscell(J)
        e = J{k};
    end
    try
        [f, bad] = gbd.sketch.entity(e.type, e.geom, e.props, e.layer);
        there = any(strcmp({M.layers.name}, e.layer)) ...
            && (~strcmp(e.type, 'block') || any(strcmp({M.blocks.name}, e.props.name)));
        if isempty(bad) && there && isscalar(e.id) && e.id > 0 && e.id == round(e.id) && ~any(ids == e.id)
            f.id = e.id;
            ids(k) = e.id;
            new{k} = f;
        end
    catch                                           % a type or a field that does not exist
    end
end
E = [M.entities([]), new{:}];
left = numel(J) - numel(E);
end

function J = rowsOf(J)
% A list of objects as a row; jsondecode gives [] for an empty one, and a cell array when
% their fields differ.
if isempty(J)
    J = reshape(struct([]), 1, 0);
else
    J = reshape(J, 1, []);
end
end
