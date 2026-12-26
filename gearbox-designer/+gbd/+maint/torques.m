function T = torques(P, bolt)
%TORQUES The tightening torques of the gearbox, and which of them nobody has calculated.
%   T = gbd.maint.torques(P)
%   T = gbd.maint.torques(P, bolt)
%
%   P     the part plan (gbd.cad.partPlan)
%   bolt  the bolted joint calculation of the user: struct with in and out
%         (gbd.calc.bolt.compute), [] for none
%   T is a struct array, one row per kind of fastener:
%     id, label_tr, label_en
%     size, class     'M6' and '8.8'; '' when the fastener is not chosen
%     count           how many there are, NaN when not known
%     torque_Nm       the torque to tighten it to; NaN when not known
%     basis           'user'      the user's calculation, for a bolt of this size
%                     'computed'  the same calculator with its default inputs
%                     'none'      not calculated: the reason says who gives it
%     reason_tr, reason_en
%     how_tr, how_en  how it is tightened
%     examples        struct array of data/maintenance/torques.csv: what is done elsewhere
%     source_tr, source_en
%   The bolts of the housing joint and the screws of the rings that hold the liners
%   (gbd.cad.plan.linerHold) are those of the plan (P.layout.hardware). The bolts that carry
%   the gearbox and the propeller are not part of the design.

if nargin < 2
    bolt = [];
end
T = struct('id', {}, 'label_tr', {}, 'label_en', {}, 'size', {}, 'class', {}, 'count', {}, 'torque_Nm', {}, ...
    'basis', {}, 'reason_tr', {}, 'reason_en', {}, 'how_tr', {}, 'how_en', {}, 'examples', {}, 'source_tr', {}, ...
    'source_en', {});
if isempty(P)
    return
end
say = @gbd.calc.shared.say;
for h = P.layout.hardware(strcmp({P.layout.hardware.id}, 'joint_bolt') | startsWith({P.layout.hardware.id}, {'hold_screw', 'clamp_screw'}))
    how = say('maintlimits_how_cross');
    if strcmp(h.id, 'joint_bolt')
        [in, out, basis] = calculation(h.thread, h.class, bolt);
    else                                                % the user's calculation is that of the housing joint
        [in, out, basis] = calculation(h.thread, h.class, []);
        if strcmp(h.id, 'clamp_screw')
            how = say('maintlimits_how_clamp');
        end
        how = strcat(how, {' '}, say('maintlimits_how_wire'));
    end
    class = strrep(extractAfter(char(in.strength_class), 'c'), '_', '.');
    reason = say(['maintlimits_torque_' basis], class, upper(char(in.friction_class)));
    T(end + 1) = row(h.id, {h.name_tr, h.name_en}, h.thread, class, h.qty, out.headline.value, basis, reason, ...
        how, say('maintlimits_source_torque')); %#ok<AGROW>
end
for id = {'mount', 'propeller', 'chip', 'drain_plug'}
    T(end + 1) = row(id{1}, say(['maintlimits_torque_label_' id{1}]), '', '', NaN, NaN, 'none', ...
        say(['maintlimits_torque_none_' id{1}]), say('maintlimits_how_wire'), say('maintlimits_source_none')); %#ok<AGROW>
end
end

function [in, out, basis] = calculation(size, class, bolt)
% The user's calculation when it is one of this thread that gave a torque, else the defaults.
if isstruct(bolt) && isscalar(bolt) && all(isfield(bolt, {'in', 'out'})) && ~isempty(bolt.out) ...
        && strcmp(char(bolt.in.thread), size) && isfinite(bolt.out.headline.value)
    [in, out, basis] = deal(bolt.in, bolt.out, 'user');
    return
end
S = gbd.calc.bolt.spec();
in = cell2struct({S.inputs.default}, {S.inputs.id}, 2);
in.thread = size;
in.strength_class = ['c' strrep(class, '.', '_')];
out = gbd.calc.bolt.compute(in);
basis = 'computed';
end

function r = row(id, label, size, class, count, torque, basis, reason, how, source)
E = gbd.maint.data('torques');
E = table2struct(convertvars(removevars(E(E.item == string(id), :), {'item', 'read_date'}), @isstring, 'cellstr'));
r = struct('id', id, 'label_tr', label{1}, 'label_en', label{2}, 'size', size, 'class', class, 'count', count, ...
    'torque_Nm', torque, 'basis', basis, 'reason_tr', reason{1}, 'reason_en', reason{2}, 'how_tr', how{1}, ...
    'how_en', how{2}, 'examples', reshape(E, 1, []), 'source_tr', source{1}, 'source_en', source{2});
end
