function Y = story(in, out)
%STORY What the geometric tolerance calculation does, step by step, for its report.
%   Y = gbd.calc.gdt.story(in, out) for the inputs in and their result out
%   (gbd.calc.gdt.compute), with the fields of gbd.calc.tell. The texts:
%   data/strings/storygdt.csv.

none = {'', ''};
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id));
position = strcmp(char(in.gdt_characteristic), 'position');
width = strcmp(char(in.gdt_zone), 'width');
modifier = char(in.gdt_modifier);
feature = char(in.gdt_feature);
s = gbd.calc.step();
name = @(id) {gbd.ui.str(['choice_gdt_characteristic_' id], 'tr'), gbd.ui.str(['choice_gdt_characteristic_' id], 'en')};
s(end + 1) = gbd.calc.step(say('1_title'), say(['1_' group(char(in.gdt_characteristic))]));
if has('dev')
    if position && width
        s(end + 1) = gbd.calc.step(say('2_title'), say('2_width'), '2 abs(«\Delta x»)', 'dev');
    elseif position
        s(end + 1) = gbd.calc.step(say('2_title'), say('2_dia'), '2 sqrt(«\Delta x»^2 + «\Delta y»^2)', 'dev');
    else
        s(end + 1) = gbd.calc.step(say('2_title'), say('2_read'));
    end
end
if has('allowed')
    if strcmp(modifier, 'none') || out.rows(strcmp(ids, 'bonus')).value == 0
        s(end + 1) = gbd.calc.step(say('3_title'), say('3_plain'), '«t» + «t_B»', 'allowed');
    else
        from = struct('mmc', 'd_{MM}', 'lmc', 'd_{LM}');
        s(end + 1) = gbd.calc.step(say('3_title'), say(['3_' modifier]), ['abs(«d_m» - «' from.(modifier) '»)'], 'bonus');
        s(end + 1) = gbd.calc.step(none, say('3_sum'), '«t» + «t_B»', 'allowed');
    end
end
if has('virtual')
    outward = strcmp(feature, 'shaft') == strcmp(modifier, 'mmc');
    tpl = {'«d_{MM}»', '«d_{LM}»'};
    sign = {' - ', ' + '};
    s(end + 1) = gbd.calc.step(say('4_title'), say(['4_' modifier '_' feature]), ...
        [tpl{1 + strcmp(modifier, 'lmc')} sign{1 + outward} '«t»'], 'virtual');
end

c = out.checks(strcmp({out.checks.id}, 'deviation'));
if isempty(c) || strcmp(c.state, 'not_evaluated')
    t = say('lead_none');
else
    word = {'lead_out', 'lead_in'};
    t = say(word{1 + strcmp(c.state, 'pass')}, lowerFirst(name(char(in.gdt_characteristic))), ...
        gbd.calc.shared.short(c.value, c.limit), gbd.calc.shared.short(c.limit));
    size = out.checks(strcmp({out.checks.id}, 'size'));
    if ~isempty(size) && strcmp(size.state, 'finding')
        t = strcat(t, {' '}, say('lead_size'));
    end
end
unused = {'gdt_dev_mm'};
if ~position
    unused = {'gdt_dx_mm', 'gdt_dy_mm'};
elseif width
    unused = {'gdt_dev_mm', 'gdt_dy_mm'};
end
if strcmp(feature, 'surface')
    unused = [unused, {'gdt_dmin_mm', 'gdt_dmax_mm', 'gdt_d_mm'}];
end
Y = gbd.calc.tell('storygdt', t, s, {'size', 'size'; 'deviation', 'deviation'}, unused);
end

function g = group(id)
% Which kind of tolerance the characteristic is: of form, direction, place or run-out.
g = 'place';
if any(strcmp(id, {'straightness', 'flatness', 'circularity', 'cylindricity', 'profile_line', 'profile_surface'}))
    g = 'form';
elseif any(strcmp(id, {'parallelism', 'perpendicularity', 'angularity'}))
    g = 'direction';
elseif contains(id, 'runout')
    g = 'runout';
end
end

function t = lowerFirst(t)
t = {[lower(strrep(t{1}(1), 'I', 'ı')) t{1}(2:end)], [lower(t{2}(1)) t{2}(2:end)]};
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storygdt_' key], varargin{:});
end
