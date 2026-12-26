function [ok, W] = validateFrame(frame, datums, rules, surface)
%VALIDATEFRAME A tolerance frame of a drawing against the frame rules and the datums of its part.
%   [ok, W] = gbd.cad.drw.validateFrame(frame, datums, rules, surface)
%     frame     key, characteristic, value_mm (a number not below 0), zone ('dia' or 'width'), modifier ('none',
%               'mmc' or 'lmc') and datumRefs (cellstr, 'A' or the common datum 'A-B')
%     datums    the datums the part has: letter, surfaceIds, kind (gbd.cad.drw.proposals)
%     rules     the table of the frame rules (data/drawing/frame_rules.csv)
%     surface   the toleranced one of part.surfaces: id, type, d [mm], NaN for a plane
%   ok is true when the frame may stand on the drawing. W are the warnings of the rules it
%   breaks (gbd.calc.warn, their field the key of the frame), one per code:
%     frame_missing_datum     it needs a datum and has none, or names one the part has not
%     frame_datum_forbidden   a form tolerance with a datum
%     frame_own_datum         a surface toleranced to itself (a common datum may hold it)
%     frame_modifier          M or L where the characteristic or the surface takes none
%     frame_value             a tolerance of zero without M or L
%     frame_rule              any other rule of gbd.calc.gdt.frame, whose checks these are
%   A feature of size is a cylinder; the tip diameter of teeth is none.

say = @gbd.calc.shared.say;
W = gbd.calc.warn();
name = say(['choice_gdt_characteristic_' frame.characteristic]);
known = any(strcmp(frame.modifier, {'none', 'mmc', 'lmc'}));
modifier = frame.modifier;
if ~known
    add('frame_modifier', say('drwtol_modifier_unknown_msg'), modifierAction(rules));
    modifier = 'none';
end
isSize = isfinite(surface.d) && ~strcmp(surface.type, 'gear_teeth');
C = gbd.calc.gdt.frame(frame.characteristic, frame.value_mm, frame.zone, modifier, ...
    frame.datumRefs, isSize, rules);
have = {datums.letter};
for e = C.errors
    switch e.code
        case 'gdt_datum_form'
            add('frame_datum_forbidden', e.msg, say('drwtol_datum_forbidden_action'));
        case 'gdt_datum_needed'
            add('frame_missing_datum', e.msg, datumAction(datums));
        case {'gdt_modifier_none', 'gdt_modifier_surface'}
            add('frame_modifier', e.msg, modifierAction(rules));
        case 'gdt_value'
            add('frame_value', e.msg, e.action);
        otherwise
            add('frame_rule', e.msg, e.action);
    end
end
if ~any(strcmp({C.errors.field}, 'datums'))
    letters = regexp(strjoin(frame.datumRefs, '|'), '[^|-]+', 'match');
    missing = letters(~ismember(letters, have));
    if ~isempty(missing)
        add('frame_missing_datum', say('drwtol_datum_missing_msg', name, strjoin(missing, ', ')), ...
            datumAction(datums));
    end
    own = arrayfun(@(d) any(strcmp(d.surfaceIds, surface.id)), datums);
    itself = intersect(frame.datumRefs, have(own), 'stable');
    if ~isempty(itself)
        add('frame_own_datum', say('drwtol_datum_own_msg', name, itself{1}), datumAction(datums(~own)));
    end
end
ok = isempty(W);

    function add(code, msg, action)
        if ~any(strcmp({W.code}, code))
            W(end + 1) = gbd.calc.warn(code, frame.key, 'warning', msg, action);
        end
    end
end

function t = datumAction(datums)
% What to write instead: the datums of the part, with the common one of two axes.
have = {datums.letter};
if isempty(have)
    t = gbd.calc.shared.say('drwtol_datum_none_action');
    return
end
axes = have(strcmp({datums.kind}, 'axis'));
if numel(axes) > 1
    have{end + 1} = [axes{1} '-' axes{2}];
end
t = gbd.calc.shared.say('drwtol_datum_missing_action', strjoin(have, ', '));
end

function t = modifierAction(rules)
% The characteristics that take M and L.
names = cellstr(rules.characteristic(rules.size_modifier == "allowed"));
list = cell(1, 2);
langs = {'tr', 'en'};
for j = 1:2
    list{j} = strjoin(cellfun(@(c) lower(gbd.ui.str(['choice_gdt_characteristic_' c], langs{j})), ...
        reshape(names, 1, []), 'UniformOutput', false), ', ');
end
t = gbd.calc.shared.say('drwtol_modifier_action', list);
end
