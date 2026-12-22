function F = facts(part, h, mfg, opts)
%FACTS What the rules of production ask of a part (gbd.prod.matches).
%   F = gbd.prod.facts(part, h, mfg)
%   F = gbd.prod.facts(part, h, mfg, opts)
%
%   part a gbd.cad.newPart, h its heat treatment (gbd.prod.heat; [] for none), mfg how its
%   blank is made: 'forged', 'bar', 'casting', or 'bought' for a part that is bought.
%   opts.hob_clear: whether the hob runs out clear of the shoulders beside the teeth (true).
%   Fields of F:
%     kind        gear, ring, shaft, pin, carrier, housing or bearing
%     make        make or buy
%     mfg         as given
%     heat        carburize, nitride, through, t6 or none
%     teeth       external, internal or none
%     helical     the teeth have a helix angle
%     deep_bore   a gear, shaft or pin with a bore deeper than the limit deep_bore of
%                 data/production/facts.csv times its diameter; the depth is the length of
%                 the part, the bore going through it
%     flange      the part has a flange face
%     hob_clear   as given
%     surfaces    the types of its surfaces, each once
%   Error gbd:prod:mfg for an unknown mfg or one that does not suit a bought part.

words = factWords();
buy = strcmp(part.make_buy, 'buy');
if ~any(strcmp(mfg, words.mfg)) || buy ~= strcmp(mfg, 'bought')
    error('gbd:prod:mfg', 'The part %s (%s) cannot be made as ''%s''.', part.id, part.make_buy, char(mfg));
end
F.kind = part.kind;
F.make = part.make_buy;
F.mfg = char(mfg);
F.heat = 'none';
if ~isempty(h)
    F.heat = h.process;
end
F.teeth = 'none';
F.helical = false;
if ~isempty(part.gear)
    F.teeth = 'external';
    if part.gear.internal
        F.teeth = 'internal';
    end
    F.helical = part.gear.beta ~= 0;
end
F.deep_bore = false;
if any(strcmp(part.kind, {'gear', 'shaft', 'pin'}))
    E = gbd.prod.envelope(part);
    T = gbd.prod.data('facts');
    F.deep_bore = E.d > 0 && E.L / E.d > T.limit(T.id == "deep_bore");
end
F.flange = any(strcmp({part.surfaces.type}, 'flange_face'));
F.hob_clear = true;
if nargin > 3 && isfield(opts, 'hob_clear') && ~isempty(opts.hob_clear)
    F.hob_clear = logical(opts.hob_clear);
end
F.surfaces = unique({part.surfaces.type});
end
