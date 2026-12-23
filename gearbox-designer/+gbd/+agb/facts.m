function t = facts(B, lang)
%FACTS What to know first about an accessory gearbox, in sentences.
%   t = gbd.agb.facts(B, lang) for the result B of gbd.agb.run, found true, and lang 'tr' or 'en'
%   is a cell of lines: the size of the box and how far it reaches from the propeller axis beside
%   the reducer; where a flatter box took the place of the lightest one, what that costs; and what
%   became of the mass the reducer held for its accessories.

f3 = @(x) gbd.ui.fmt(x, lang, 'Significant', 3);
mm = @(x) gbd.ui.fmt(round(x), lang);
say = @(key, varargin) sprintf(gbd.ui.str(['agbpage_' key], lang), varargin{:});
e = B.size;
key = 'size';
if e.beyond > 0
    key = 'size_beyond';
end
t = {say(key, mm(e.height), mm(e.width), mm(e.length), mm(e.reach), mm(e.free))};
if B.flat.taken
    t{end + 1} = say('flat', f3(B.flat.light_kg), mm(B.flat.light_reach), f3(B.flat.dm_kg));
end
m = B.mass;
if m.allowance > 0
    t{end + 1} = say('allowance', f3(m.reducer), f3(m.allowance), f3(m.total), f3(m.both));
else
    t{end + 1} = say('no_allowance', f3(m.reducer), f3(m.total), f3(m.both));
end
end
