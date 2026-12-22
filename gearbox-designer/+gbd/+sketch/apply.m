function [M, msg, made] = apply(M, op, a)
%APPLY One operation on a drawing.
%   [M, msg, made] = gbd.sketch.apply(M, op, a) gives the drawing after the operation op with
%   the arguments a (a struct), and the ids of the entities it made. M is a value
%   (gbd.sketch.empty): the drawing before is the caller's to keep, as gbd.sketch.Sketch does
%   for undo. An operation that cannot be done on what the user gave leaves M as it was and
%   msg says why (gbd.sketch.refusal); msg is empty otherwise.
%     'add'      a.entities, a struct array with type, geom and, if wanted, props and layer
%                (gbd.sketch.entity). Without a layer geometry goes to the current one, a
%                text to the text layer, dimensions and signs to the dimension layer, a hatch
%                to the layer TARAMA, which is made for the first one
%     'erase'    a.ids
%     'modify'   a.ids and the fields of a.geom and a.props to change, a.layer
%     'move', 'copy', 'rotate', 'mirror', 'scale'     gbd.sketch.geom.transform
%     'trim', 'extend', 'offset', 'fillet', 'chamfer', 'split', 'join', 'explode', 'block'
%                the functions of these names in gbd.sketch.geom
%     'constrain', 'unconstrain', 'drive'     gbd.sketch.constrain
%     'layer_add', 'layer_set', 'layer_use', 'layer_remove'      gbd.sketch.layers
%     'paper'    the fields of gbd.sketch.paper to change
%   Nothing on a locked layer is changed. Dimensions follow the entities they measure, and
%   the entities tied by constraints and driving dimensions follow each other
%   (gbd.sketch.geom.settle). A hatch follows the lines around it (gbd.sketch.geom.rehatch).
%   Error gbd:sketch:op for an operation that does not exist.

if nargin < 3
    a = struct();
end
made = zeros(1, 0);
before = M;
switch op
    case 'add'
        [M, msg, made] = added(M, a);
    case 'erase'
        [k, msg] = gbd.sketch.geom.editable(M, idsOf(a));
        M.entities(k) = [];
    case 'modify'
        [M, msg] = modified(M, a);
    case {'move', 'copy', 'rotate', 'mirror', 'scale'}
        [M, msg, made] = gbd.sketch.geom.transform(M, op, a);
    case 'trim'
        [M, msg, made] = gbd.sketch.geom.trim(M, single1(a));
    case 'extend'
        [M, msg, made] = gbd.sketch.geom.extend(M, single1(a));
    case 'offset'
        [M, msg, made] = gbd.sketch.geom.offset(M, single1(a));
    case 'split'
        [M, msg, made] = gbd.sketch.geom.split(M, single1(a));
    case 'fillet'
        [M, msg, made] = gbd.sketch.geom.fillet(M, a);
    case 'chamfer'
        [M, msg, made] = gbd.sketch.geom.chamfer(M, a);
    case 'join'
        [M, msg, made] = gbd.sketch.geom.join(M, a);
    case 'explode'
        [M, msg, made] = gbd.sketch.geom.explode(M, a);
    case 'block'
        [M, msg, made] = gbd.sketch.geom.block(M, a);
    case {'constrain', 'unconstrain', 'drive'}
        [M, msg, made] = gbd.sketch.constrain(M, op, a);
    case {'layer_add', 'layer_set', 'layer_use', 'layer_remove'}
        [M, msg] = gbd.sketch.layers(M, op, a);
        return
    case 'paper'
        [M, msg] = gbd.sketch.paper(M, a);
        return
    otherwise
        error('gbd:sketch:op', 'Unknown operation: %s.', char(op));
end
if isempty(msg)
    [M, msg] = gbd.sketch.geom.settle(before, M, op, a, made);
end
if isempty(msg)
    M = gbd.sketch.geom.rehatch(before, M);
end
if ~isempty(msg)
    M = before;
    made = zeros(1, 0);
end
end

function a = single1(a)
% The arguments of an operation on one entity: a.id, or the only one of a.ids.
if ~isfield(a, 'id')
    a.id = idsOf(a);
end
end

function ids = idsOf(a)
% The ids an operation works on, a.ids or a.id, [] for none.
ids = [];
for f = {'id', 'ids'}
    if isfield(a, f{1}) && isnumeric(a.(f{1}))
        ids = reshape(double(a.(f{1})), 1, []);
    end
end
end

function [M, msg, made] = added(M, a)
% New entities, all of them or none.
made = zeros(1, 0);
msg = gbd.sketch.refusal('select');
E = M.entities([]);
if ~isfield(a, 'entities')
    return
end
for one = reshape(a.entities, 1, [])
    layer = M.current;
    if strcmp(one.type, 'text')
        layer = 'YAZI';
    elseif any(strcmp(one.type, {'dim', 'gdt', 'datum', 'surface', 'leader'}))
        layer = 'OLCU';
    elseif strcmp(one.type, 'hatch')
        layer = 'TARAMA';
        if ~any(strcmp({M.layers.name}, layer))
            M = gbd.sketch.layers(M, 'layer_add', struct('name', layer, 'color', 8));
        end
    end
    if ~any(strcmp({M.layers.name}, layer))         % a drawing from a file
        layer = M.current;
    end
    if isfield(one, 'layer') && ~isempty(one.layer)
        layer = gbd.sketch.layerName(one.layer);
    end
    msg = target(M, layer);
    if ~isempty(msg)
        return
    end
    props = struct();
    if isfield(one, 'props')
        props = one.props;
    end
    [e, msg] = gbd.sketch.entity(one.type, one.geom, props, layer);
    if isempty(msg) && strcmp(e.type, 'block') && ~any(strcmp({M.blocks.name}, e.props.name))
        msg = gbd.sketch.refusal('block_missing', e.props.name);
    end
    if ~isempty(msg)
        return
    end
    E(end + 1) = e; %#ok<AGROW>
end
[M, made] = gbd.sketch.geom.put(M, E);
end

function msg = target(M, name)
% Why nothing can be put on a layer: it is not there, is locked or hidden.
msg = gbd.sketch.refusal();
k = find(strcmp({M.layers.name}, name), 1);
if isempty(k)
    msg = gbd.sketch.refusal('layer_missing', name);
    return
end
layer = M.layers(k);
title = {gbd.sketch.layerTitle(layer, 'tr'), gbd.sketch.layerTitle(layer, 'en')};
if layer.locked
    msg = gbd.sketch.refusal('locked', title);
elseif ~layer.visible
    msg = gbd.sketch.refusal('hidden', title);
end
end

function [M, msg] = modified(M, a)
% Entities with other numbers, words or another layer, all of them or none.
[k, msg] = gbd.sketch.geom.editable(M, idsOf(a));
if ~isempty(msg)
    return
end
layer = '';
if isfield(a, 'layer') && ~isempty(a.layer)
    layer = gbd.sketch.layerName(a.layer);
    msg = target(M, layer);
    if ~isempty(msg)
        return
    end
end
for i = k
    e = M.entities(i);
    for part = {'geom', 'props'}
        if isfield(a, part{1}) && isstruct(a.(part{1}))
            for f = reshape(fieldnames(a.(part{1})), 1, [])
                e.(part{1}).(f{1}) = a.(part{1}).(f{1});
            end
        end
    end
    if ~isempty(layer)
        e.layer = layer;
    end
    [e, msg] = gbd.sketch.geom.checked(e);
    if ~isempty(msg)
        return
    end
    M.entities(i) = e;
end
end
