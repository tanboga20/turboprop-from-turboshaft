function C = frame(characteristic, value, zone, modifier, datums, isSize, R)
%FRAME A tolerance frame: its text, or the rules it breaks.
%   C = gbd.calc.gdt.frame(characteristic, value, zone, modifier, datums, isSize)
%   C = gbd.calc.gdt.frame(characteristic, value, zone, modifier, datums, isSize, R)
%     characteristic  a name of gbd.calc.gdt.rules
%     value           the tolerance [mm], the full width or diameter of the zone
%     zone            'dia' (written with a diameter sign) or 'width'
%     modifier        'none', 'mmc' (M) or 'lmc' (L)
%     datums          cellstr of the datums in their order: a letter, a common datum
%                     'A-B', or '' for none
%     isSize          true for a feature of size (hole, shaft, slot)
%     R               the table of the rules, gbd.calc.gdt.rules() when left out
%   C has the fields
%     text    {tr, en}, the frame in one line, {'', ''} when it breaks a rule
%     cells   {tr; en}, its compartments, the symbol first (empty likewise)
%     errors  struct array of the broken rules: field ('value', 'zone', 'modifier',
%             'datums' or 'isSize'), datum (the place of the datum at fault, else 0),
%             code (that of its warning) and msg, action, each {tr, en}
%   The rules (their sources: gbd.calc.gdt.rules): a form tolerance takes no datum; an
%   orientation, location or run-out tolerance needs one, a position too: without a datum it
%   places several features to each other, and a frame here is of one; M and L go only on a feature
%   of size and only on the characteristics that take them; a diameter zone, coaxiality
%   and symmetry need a feature of size; a datum letter is one capital letter but I, O
%   and Q; datums follow each other without a gap or a repeat. A tolerance of zero has a
%   meaning only with M or L.

say = @gbd.calc.shared.say;
if nargin < 7
    R = gbd.calc.gdt.rules();
end
r = R(R.characteristic == string(characteristic), :);
name = say(['choice_gdt_characteristic_' char(characteristic)]);
E = struct('field', {}, 'datum', {}, 'code', {}, 'msg', {}, 'action', {});

if value <= 0 && strcmp(modifier, 'none')
    E(end + 1) = broken('value', 0, 'gdt_value', say('gdt_value_msg'), say('gdt_value_action'));
end

% ---- the feature and the zone
if any(r.characteristic == ["coaxiality", "symmetry"]) && ~isSize
    E(end + 1) = broken('isSize', 0, 'gdt_feature_surface', say('gdt_feature_surface_msg', name), ...
        say('gdt_feature_surface_action'));
end
if strcmp(zone, 'dia') && r.zone == "width"
    E(end + 1) = broken('zone', 0, 'gdt_zone_width_only', say('gdt_zone_width_only_msg', name), ...
        say('gdt_zone_width_only_action'));
elseif strcmp(zone, 'width') && r.zone == "dia"
    E(end + 1) = broken('zone', 0, 'gdt_zone_dia_only', say('gdt_zone_dia_only_msg', name), ...
        say('gdt_zone_dia_only_action'));
elseif strcmp(zone, 'dia') && r.zone == "both" && ~isSize
    E(end + 1) = broken('zone', 0, 'gdt_zone_surface', say('gdt_zone_surface_msg'), say('gdt_zone_surface_action'));
end

% ---- the material condition
if ~strcmp(modifier, 'none')
    if r.size_modifier == "forbidden"
        E(end + 1) = broken('modifier', 0, 'gdt_modifier_none', say('gdt_modifier_none_msg', name), ...
            say('gdt_modifier_none_action'));
    elseif ~isSize
        E(end + 1) = broken('modifier', 0, 'gdt_modifier_surface', say('gdt_modifier_surface_msg'), ...
            say('gdt_modifier_surface_action'));
    end
end

% ---- the datums
datums = reshape(cellstr(datums), 1, []);
used = ~cellfun(@isempty, datums);
seen = {};
for k = find(used)
    letters = strsplit(datums{k}, '-');
    again = letters(ismember(letters, seen));
    if numel(unique(letters)) < numel(letters)
        again = letters(1);
    end
    if r.datum == "forbidden"
        e = broken('datums', k, 'gdt_datum_form', say('gdt_datum_form_msg', name), say('gdt_datum_form_action'));
    elseif numel(letters) > 2 || any(cellfun(@isempty, regexp(letters, '^[A-HJ-NPR-Z]$', 'once')))
        e = broken('datums', k, 'gdt_datum_letter', say('gdt_datum_letter_msg'), say('gdt_datum_letter_action'));
    elseif ~isempty(again)
        e = broken('datums', k, 'gdt_datum_repeat', say('gdt_datum_repeat_msg', again{1}), ...
            say('gdt_datum_repeat_action'));
    elseif ~all(used(1:k))
        e = broken('datums', k, 'gdt_datum_gap', say('gdt_datum_gap_msg'), say('gdt_datum_gap_action'));
    else
        e = E([]);
    end
    E = [E, e]; %#ok<AGROW>
    seen = [seen, letters]; %#ok<AGROW>
end
alone = strcmp(characteristic, 'position');  % one feature has no place without a datum
if (r.datum == "required" || alone) && ~any(used)
    key = 'gdt_datum_needed_msg';
    if alone
        key = 'gdt_datum_position_msg';
    end
    E(end + 1) = broken('datums', 1, 'gdt_datum_needed', say(key, name), ...
        say('gdt_datum_needed_action'));
end

% ---- the text
C = struct('text', {{'', ''}}, 'cells', {{{}; {}}}, 'errors', E);
if ~isempty(E)
    return
end
prefix = '';
if strcmp(zone, 'dia')
    prefix = 'Ø';
end
suffix = struct('none', '', 'mmc', ' Ⓜ', 'lmc', ' Ⓛ');
langs = {'tr', 'en'};
for j = 1:2
    C.cells{j} = [{char(r.symbol), [prefix gbd.ui.fmt(value, langs{j}) suffix.(modifier)]}, datums(used)];
    C.text{j} = strjoin(C.cells{j}, ' | ');
end
end

function e = broken(field, datum, code, msg, action)
% One broken rule.
e = struct('field', field, 'datum', datum, 'code', code, 'msg', {msg}, 'action', {action});
end
