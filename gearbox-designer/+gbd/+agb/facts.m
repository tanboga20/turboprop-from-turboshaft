function t = facts(B, lang)
%FACTS What to know first about an accessory gearbox, in sentences.
%   t = gbd.agb.facts(B, lang) for the result B of gbd.agb.run, found true, and lang 'tr' or 'en'
%   is a cell of lines: the size of the box and how far it reaches from the propeller axis beside
%   the reducer; how the mass of its drawn parts (gbd.agb.drawn) stands to the estimate of the
%   search; where a flatter box took the place of the lightest one, what that costs; where the
%   reducer was calculated again for this box (gbd.agb.again), what changed; and what became of
%   the mass the reducer held for its accessories.

f3 = @(x) gbd.ui.fmt(x, lang, 'Significant', 3);
mm = @(x) gbd.ui.fmt(round(x), lang);
say = @(key, varargin) sprintf(gbd.ui.str(['agbpage_' key], lang), varargin{:});
e = B.size;
key = 'size';
if e.beyond > 0
    key = 'size_beyond';
end
t = {say(key, mm(e.height), mm(e.width), mm(e.length), mm(e.reach), mm(e.free))};
D = B.drawn;
if ~D.known
    t{end + 1} = say('not_drawn');
else
    way = {'drawn_more', 'drawn_less'};
    t{end + 1} = say(way{1 + (D.delta < 0)}, f3(D.estimate), f3(abs(D.delta)), gbd.ui.fmt(abs(D.pct), lang, 'Decimals', 0));
end
if B.flat.taken
    t{end + 1} = say('flat', f3(B.flat.light_kg), mm(B.flat.light_reach), f3(B.flat.dm_kg));
end
m = B.mass;
if isfield(B, 'again') && ~isempty(B.again)
    W = B.again;
    dm = diff(W.reducer);
    way = {'said_again', 'said_again_lighter'};
    t{end + 1} = say(way{1 + (dm < 0)}, f3(abs(dm)), mm(W.mm(1)), mm(W.mm(2)), f3(W.reducer(2)), f3(W.box(2)), f3(W.both(2)));
end
if m.allowance > 0
    t{end + 1} = say('allowance', f3(m.reducer), f3(m.allowance), f3(D.total), f3(D.both));
else
    t{end + 1} = say('no_allowance', f3(m.reducer), f3(D.total), f3(D.both));
end
end
