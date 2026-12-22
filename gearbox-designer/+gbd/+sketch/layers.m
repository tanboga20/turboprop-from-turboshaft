function [M, msg] = layers(M, op, a)
%LAYERS Add, change, choose or remove a layer of a drawing.
%   [M, msg] = gbd.sketch.layers(M, op, a), M a drawing (gbd.sketch.empty), a.name the layer
%   (its name, or what the user typed: gbd.sketch.layerName):
%     'layer_add'     a new layer and, when given, its a.color (7), a.linetype ('continuous')
%                     and a.width (gbd.sketch.lineWidth)
%     'layer_set'     a.color, a.linetype, a.width, a.visible, a.locked or a.title, those given
%     'layer_use'     new geometry goes to this layer from now on
%     'layer_remove'  not a fixed layer, nor one with entities or the one in use
%   msg (gbd.sketch.refusal) says why nothing was done.

no = @gbd.sketch.refusal;
msg = no();
typed = '';
if isfield(a, 'name')
    typed = strtrim(char(a.name));
end
name = gbd.sketch.layerName(typed);
if isempty(name)
    msg = no('layer_name');
    return
end
k = find(strcmp({M.layers.name}, name), 1);
if strcmp(op, 'layer_add')
    if ~isempty(k)
        msg = no('layer_exists', titleOf(M.layers(k)));
        return
    end
    type = 'continuous';
    if isfield(a, 'linetype') && ~isempty(a.linetype)
        type = char(a.linetype);
    end
    new = struct('name', name, 'title', '', 'color', 7, 'linetype', 'continuous', ...
        'width', gbd.sketch.lineWidth(name, type), 'visible', true, 'locked', false);
    if ~strcmp(typed, name)
        new.title = typed;
    end
    M.layers(end + 1) = new;
    k = numel(M.layers);
elseif isempty(k)
    msg = no('layer_missing', typed);
    return
end
layer = M.layers(k);
switch op
    case {'layer_add', 'layer_set'}
        if isfield(a, 'color') && ~isempty(a.color)
            if ~(isnumeric(a.color) && isscalar(a.color) && any(a.color == 1:255))
                msg = no('layer_color', 1, 255);
            else
                layer.color = double(a.color);
            end
        end
        if isfield(a, 'linetype') && ~isempty(a.linetype)
            if ~any(strcmp(a.linetype, {'continuous', 'center', 'hidden', 'phantom'}))
                error('gbd:sketch:type', 'Unknown line type: %s.', char(a.linetype));
            end
            layer.linetype = char(a.linetype);
        end
        if isfield(a, 'width') && ~isempty(a.width)
            if ~(isnumeric(a.width) && isscalar(a.width) && a.width >= 0.05 && a.width <= 5)
                msg = no('layer_width', 0.05, 5);
            else
                layer.width = double(a.width);
            end
        end
        for f = {'visible', 'locked'}
            if isfield(a, f{1}) && isscalar(a.(f{1}))
                layer.(f{1}) = a.(f{1}) ~= 0;
            end
        end
        if isfield(a, 'title')
            layer.title = strtrim(char(a.title));
        end
    case 'layer_use'
        M.current = name;
    case 'layer_remove'
        inside = [M.blocks.entities];
        used = strcmp({M.entities.layer}, name);
        if ~isempty(inside)
            used = [used, strcmp({inside.layer}, name)];
        end
        if any(strcmp(name, gbd.sketch.fixedLayers()))
            msg = no('layer_fixed', titleOf(layer));
        elseif strcmp(M.current, name)
            msg = no('layer_current', titleOf(layer));
        elseif any(used)
            msg = no('layer_used', titleOf(layer), nnz(used));
        else
            M.layers(k) = [];
            return
        end
end
if isempty(msg)
    M.layers(k) = layer;
elseif strcmp(op, 'layer_add')
    M.layers(k) = [];
end
end

function t = titleOf(layer)
t = {gbd.sketch.layerTitle(layer, 'tr'), gbd.sketch.layerTitle(layer, 'en')};
end
