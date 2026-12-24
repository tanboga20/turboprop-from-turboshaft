function M = empty()
%EMPTY A drawing without entities, on its four fixed layers.
%   M = gbd.sketch.empty() is a drawing as the functions of gbd.sketch take and give it: a
%   value, never changed in place. Lengths in mm, angles in degrees, anticlockwise from
%   the x axis.
%     entities     1xN struct array: id (a whole number, never given twice), type, layer,
%                  geom and props (gbd.sketch.entity); a later one is drawn over an earlier
%     layers       1xL struct array: name (capital letters A-Z, digits, '$', '_', '-', up
%                  to 31, as a DXF file takes it), title (as the user typed it, '' for a
%                  fixed layer: gbd.sketch.layerTitle), color (AutoCAD colour index 1 to
%                  255), linetype ('continuous', 'center', 'hidden' or 'phantom'), width (of
%                  its lines on the paper [mm]), visible and locked (logical)
%     blocks       1xB struct array: name, base ([x y]) and entities
%     constraints  1xC struct array: id, type and refs (gbd.sketch.constrain)
%     paper        the sheet it comes out on and its scale (gbd.sketch.paper)
%     current      the layer new geometry goes to
%     next         the next id
%   The fixed layers cut, dimension, text and construction are KESIM, OLCU, YAZI and
%   YARDIMCI. Their colours and line types are assumptions of the app: the construction
%   layer holds the centre lines of a turned part. A fifth layer, TARAMA, comes with the first
%   hatch.

names = gbd.sketch.fixedLayers();
layers = reshape(struct('name', names, 'title', '', 'color', {7, 3, 2, 1}, ...
    'linetype', {'continuous', 'continuous', 'continuous', 'center'}, 'width', {0.5, 0.25, 0.25, 0.25}, ...
    'visible', true, 'locked', false), 1, []);
E = reshape(struct('id', {}, 'type', {}, 'layer', {}, 'geom', {}, 'props', {}), 1, 0);
M = struct('entities', E, 'layers', layers, ...
    'blocks', reshape(struct('name', {}, 'base', {}, 'entities', {}), 1, 0), ...
    'constraints', reshape(struct('id', {}, 'type', {}, 'refs', {}), 1, 0), ...
    'paper', gbd.sketch.paper(), 'current', 'KESIM', 'next', 1);
end
