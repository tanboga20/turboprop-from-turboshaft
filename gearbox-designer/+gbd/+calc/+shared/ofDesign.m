function varargout = ofDesign(kind, res, make, more)
%OFDESIGN What was calculated before for exactly this design, else calculated and kept.
%   [a, b, ...] = gbd.calc.shared.ofDesign(kind, res, make): res is a gbd.run result and make a
%   function of it, make(res). So the sizing of a design, its quick check and its pages calculate
%   the same thing once. A design counts as the same only when everything that describes it is
%   equal: the inputs, the parameters, the gears, the sizes, the choices and the accessory gearbox.
%   The lists of the search (res.near too) and the trace are not compared, as make must not read them, nor
%   is the list res.parts (gbd.arch.parts), which follows from the design.
%   ofDesign(kind, res, make, more): more holds what make depends on besides the design.
%   The rules of gbd.calc.shared.remember count for kind.

if nargin < 4
    more = [];
end
[key, own] = deal(res);
if isstruct(res) && isscalar(res)
    own = gbd.calc.shared.oneDesign(res);   % a handle that holds the whole result takes long to make
    lists = {'candidates', 'trace', 'catalog', 'goal', 'revision', 'stale', 'message', 'message_en', 'parts', 'near'};
    key = rmfield(res, intersect(lists, fieldnames(res)));
    if isfield(key, 'R') && isstruct(key.R)
        lists = {'designs', 'best_N', 'groups', 'n_sets', 'n_designs', 'n_pruned'};
        key.R = rmfield(key.R, intersect(lists, fieldnames(key.R)));
    end
end
varargout = cell(1, max(nargout, 1));
[varargout{:}] = gbd.calc.shared.remember(kind, {key, more}, @() make(own));
end
