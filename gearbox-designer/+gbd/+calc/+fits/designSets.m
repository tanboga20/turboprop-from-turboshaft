function sets = designSets(res, which)
%DESIGNSETS The input sets of the fits calculator from the bearings of a design.
%   sets = gbd.calc.fits.designSets(res) is a struct array with first one set per main
%   bearing of gbd.arch.parts(res), in its order: the seat of its inner ring on the shaft.
%   The shaft turns under a load fixed in space, so the ring sees a rotating load. Then
%   one set per planetary stage whose planets run on rollers: the planet's bore as the
%   seat of an outer ring, which turns with the planet under the load of the carrier. The
%   design has no such ring (the rollers run in the planet's bore): that set is a trial
%   of a bearing with rings of its own. Each set has the fields
%     label_tr, label_en   the label of the bearing and of its seat
%     values               the inputs of gbd.calc.fits.spec: the mode; the accuracy class; the diameter (the
%                          shaft's outer diameter; the outer race D_or of the planet); the
%                          load case; the kind of bearing; P/C, the largest load of the
%                          mission over the rating the design requires (P_100 over C for a
%                          planet; 0 for a bearing without load); the seat class suggested
%                          (gbd.calc.fits.seat)
%     entry                the trace entry of each value, by input id
%   An empty result or a run without a design gives a 0x0 array with these fields.
%   gbd.calc.fits.designSets(res, 'all') has those of the accessory gearbox (res.agb) behind them.

if nargin < 2
    which = 'reducer';
end
P = gbd.arch.parts(res, which);
sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
if isempty(P.bearings) && isempty(P.planetary)
    return
end
run = gbd.arch.brgRun(res.params);          % the accuracy class all bearings of the design have
box = false(1, 0);                          % bearings of the accessory gearbox: behind the planets
if ~isempty(P.bearings)
    box = startsWith({P.bearings.entry}, 'agb.');
end
for b = reshape(P.bearings(~box), 1, [])
    inner(b);
end
for s = reshape(P.planetary, 1, [])
    if ~all(isfield(s.ref.brg, {'D_or', 'Z', 'C', 'P100'}))
        continue        % a planet without rollers
    end
    g = s.ref.brg;
    v = struct('fits_mode', 'outer', 'ring_class', run.accuracy, 'D_mm', g.D_or, ...
        'ring_load', 'rotating', 'brg_kind', 'roller', ...
        'PC', loadRatio(g.P100, g.C));
    c = gbd.calc.fits.seat('outside', g.D_or, 'rotating', 'roller', v.PC).class;
    if ~isempty(c)
        v.hole_class = c;
    end
    sets(end + 1) = setOf('fits_set_planet', s, v, 'layout.bearings'); %#ok<AGROW>
end
for b = reshape(P.bearings(box), 1, [])
    inner(b);
end

function inner(e)
    % The set of the inner ring of the bearing e on its shaft.
    type = 'roller';
    if ~strcmp(e.type, 'roller')
        type = 'ball';
    end
    v = struct('fits_mode', 'inner', 'ring_class', run.accuracy, 'D_mm', e.d, ...
        'ring_load', 'rotating', 'brg_kind', type, ...
        'PC', loadRatio(max(e.ref.P), e.ref.C_req));
    c = gbd.calc.fits.seat('bore', e.d, 'rotating', type, v.PC).class;
    own = gbd.size.runningOf(res, e.key);   % a tighter one, where the ring gets loose when hot
    if ~isempty(own) && ~isempty(own.seat)
        c = own.seat;
    end
    if ~isempty(c)
        v.shaft_class = c;
    end
    sets(end + 1) = setOf('fits_set_inner', e, v, e.entry);
end
end

function x = loadRatio(P, C)
% P/C, at most 1; 0 for a bearing without load, whose required rating is 0 too.
x = 0;
if P > 0
    x = min(P / C, 1);
end
end

function s = setOf(key, part, v, entry)
% One set: the label key filled with the label of the part, every value of one entry.
label = gbd.calc.shared.say(key, {part.label_tr, part.label_en});
names = fieldnames(v);
s = struct('label_tr', label{1}, 'label_en', label{2}, 'values', v, ...
    'entry', cell2struct(repmat({entry}, numel(names), 1), names, 1));
end
