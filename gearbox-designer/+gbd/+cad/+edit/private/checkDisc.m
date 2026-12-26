function W = checkDisc(E, part)
%CHECKDISC The rules of the blank of a disc gear (gbd.cad.edit.check).

W = gbd.calc.warn();
items = E.items;
one = @(type) items(strcmp({items.type}, type));
rule = @gbd.cad.edit.rule;
tiny = 1e-9;
b = one('gear').L;
rf = part.gear.df / 2;
h = (part.gear.da - part.gear.df) / 2;     % the tooth height
bore = one('bore');
r = bore.d / 2;
hub = one('hub');
rim = one('rim');
web = one('web');
holes = one('holes');
base = gbd.cad.edit.fromPart(part);

% ---------------------------------------------------------------- the ring from the bore outwards
if r >= rf - tiny
    W(end + 1) = mark('bore_in_teeth', bore.id, 'error', {bore.d, 2 * rf}, ...
        {roundedTo(2 * (rf - rule('rim_backup') * h), 'down')});
    return
end
if ~isempty(web) && (isempty(hub) || isempty(rim))
    W(end + 1) = mark('web_alone', web.id, 'error', {}, {});
    return
end
inner = rf;                                % the inside of the rim, the root circle of a solid disc
if ~isempty(web)
    inner = rf - rim.t;
    if web.t > b + tiny
        W(end + 1) = mark('web_wide', web.id, 'error', {web.t, b}, {b});
    elseif web.t < rule('web_ratio_min') * b - tiny
        W(end + 1) = mark('web_thin', web.id, 'warning', {web.t, b}, {roundedTo(rule('web_ratio_min') * b, 'up')});
    end
    if rim.t < rule('rim_backup') * h - tiny
        W(end + 1) = mark('rim_thin', rim.id, 'warning', {rim.t, h, rim.t / h}, {roundedTo(rule('rim_backup') * h, 'up')});
    end
elseif ~isempty(rim)
    W(end + 1) = mark('rim_unused', rim.id, 'info', {}, {});
end
if ~isempty(hub)
    if hub.d / 2 <= r + tiny
        W(end + 1) = mark('hub_in_bore', hub.id, 'error', {hub.d, bore.d}, {roundedTo(rule('hub_ratio_min') * bore.d, 'up')});
    elseif hub.d / 2 > inner + tiny || (~isempty(web) && hub.d / 2 > inner - tiny)
        W(end + 1) = mark('hub_in_rim', hub.id, 'error', {hub.d, 2 * inner}, {roundedTo(2 * inner, 'down')});
    elseif hub.d < rule('hub_ratio_min') * bore.d - tiny && hub.d / 2 < inner - tiny
        W(end + 1) = mark('hub_thin', hub.id, 'warning', {hub.d, bore.d}, {roundedTo(rule('hub_ratio_min') * bore.d, 'up')});
    end
end
outer = inner;                             % what stands round the bore
if ~isempty(hub)
    outer = hub.d / 2;
end

% ---------------------------------------------------------------- the lightening holes
for I = holes
    if isempty(web)
        W(end + 1) = mark('holes_need_web', I.id, 'error', {}, {}); %#ok<AGROW>
        continue
    end
    lo = hub.d / 2;
    pitch = I.d2 * sin(pi / I.n);          % from hole to hole
    gap = min([I.d2 / 2 - I.d / 2 - lo, inner - I.d2 / 2 - I.d / 2, pitch - I.d]);
    k = rule('hole_bridge');
    most = min([(inner - lo) / (1 + 2 * k), pitch / (1 + k)]);
    middle = lo + inner;
    if gap <= tiny
        W(end + 1) = mark('holes_break', I.id, 'error', {I.d, I.n, 2 * lo, 2 * inner}, {roundedTo(most, 'down'), middle}); %#ok<AGROW>
    elseif gap < k * I.d - tiny
        W(end + 1) = mark('holes_close', I.id, 'warning', {gap, k * I.d}, {roundedTo(most, 'down'), middle}); %#ok<AGROW>
    end
end

% ---------------------------------------------------------------- the bore
raceway = any(strcmp({part.surfaces.type}, 'raceway'));
for I = one('keyway')
    wall = outer - (r + I.t);
    least = rule('wall_ratio') * bore.d;
    q = keyRow(bore.d);
    if I.b >= bore.d - tiny || wall <= tiny
        W(end + 1) = mark('keyway_in_hub', I.id, 'error', {I.b, I.t, 2 * outer}, {roundedTo(2 * (r + I.t + least), 'up')}); %#ok<AGROW>
    elseif wall < least - tiny
        W(end + 1) = mark('wall_hub_key', I.id, 'warning', {wall, least}, {roundedTo(2 * (r + I.t + least), 'up')}); %#ok<AGROW>
    end
    if raceway
        W(end + 1) = mark('keyway_in_race', I.id, 'warning', {}, {}); %#ok<AGROW>
    elseif isempty(q)
        W(end + 1) = mark('key_range', I.id, 'warning', {bore.d}, {}); %#ok<AGROW>
    elseif abs(q.b - I.b) > rule('table_tol') || abs(q.t2 - I.t) > rule('table_tol')
        W(end + 1) = mark('key_table_hub', I.id, 'warning', {bore.d, q.b, q.t2, I.b, I.t}, {q.b, q.t2}); %#ok<AGROW>
    end
end
len = b;
if ~isempty(hub)
    len = hub.L;
end
c = one('chamfer');
for I = c
    most = min(outer - r, len / numel(c));
    if I.c >= most - tiny
        W(end + 1) = mark('chamfer_high', I.id, 'error', {I.c, most}, {roundedTo(most, 'down')}); %#ok<AGROW>
    end
end

% ---------------------------------------------------------------- against the design
d0 = base.items(strcmp({base.items.type}, 'bore')).d;
if abs(bore.d - d0) > 1e-6
    W(end + 1) = mark(['bore_size_' part.surfaces(strcmp({part.surfaces.id}, 'bore')).type], bore.id, ...
        'warning', {bore.d, d0}, {d0});
end
solid = @(items) rimOf(items, rf);
if solid(items) < solid(base.items) - tiny && solid(items) < rule('rim_backup') * h - tiny
    where = [rim, bore];
    if isempty(web)
        where = bore;
    end
    W(end + 1) = mark('strength_rim', where(1).id, 'warning', {solid(items), solid(base.items)}, {});
end
end

function t = rimOf(items, rf)
% What stands below the root circle: the rim over a web, else the ring down to the bore.
one = @(type) items(strcmp({items.type}, type));
if ~isempty(one('web')) && ~isempty(one('rim'))
    t = one('rim').t;
else
    t = rf - one('bore').d / 2;
    if ~isempty(one('keyway'))
        t = t - max([one('keyway').t]);
    end
end
end
