function c = readChain(rotors, links)
%READCHAIN The drive train in the two tables of the page, checked and ready to assemble.
%   c = gbd.calc.torsion.readChain(rotors, links) reads the table inputs rotors and links
%   of gbd.calc.torsion.spec. A row without any entry is not used; the columns i, j and
%   carrier of links hold row numbers of rotors as the page shows them. c has the fields
%     rotors, links        the used rows for gbd.calc.torsion.assemble, the references
%                          renumbered to them ([] while there is a fault)
%     rotorRow, linkRow    the rows of the page they come from
%     model                gbd.calc.torsion.assemble of them ([] while there is a fault)
%     prop                 the link that carries the propeller
%     faults               gbd.calc.warn list on the fields rotors and links: a table
%                          without rows, a cell that is empty, zero or outside its range,
%                          a row number that names no rotor, a first rotor that is no
%                          turbine or a last one that is no propeller, a propeller that
%                          hangs on anything but one shaft, and a train that falls into
%                          parts or cannot turn
%   The column Ta_Nm of links, the alternating torque a link stands, may be missing or blank: the
%   link is then not judged. A propeller without an inertia is a fault of its own; no inertia is taken as zero.
%   Assumption of the app: the ranges only catch slips of the keyboard (inertia 1e-7 to
%   1e5 kg·m², stiffness 1 to 1e13, base radius 0.1 to 1e4 mm,
%   alternating torque 1e-3 to 1e8 N·m).

J_RANGE = [1e-7 1e5];
K_RANGE = [1 1e13];
R_RANGE = [0.1 1e4];
T_RANGE = [1e-3 1e8];
c = struct('rotors', [], 'links', [], 'rotorRow', [], 'linkRow', [], 'model', [], 'prop', [], ...
    'faults', gbd.calc.warn());

% ---------------------------------------------------------------- the rotors
[used, ok] = usedRows(rotors, {'name'}, {'J_kgm2'});
if ~ok || numel(used) < 2
    fault('torsion_rotors_empty', 'rotors', {}, {});
    return
end
for k = used
    J = rotors.J_kgm2(k);
    if inside(J, J_RANGE)
        continue
    elseif strcmp(rotors.name{k}, 'propeller')
        fault('torsion_propeller_inertia', 'rotors', {k}, {k});
    else
        fault('torsion_rotor_inertia', 'rotors', {k, word('part', rotors.name{k})}, [{k}, num2cell(J_RANGE)]);
    end
end
if ~(strcmp(rotors.name{used(1)}, 'turbine') && strcmp(rotors.name{used(end)}, 'propeller'))
    fault('torsion_order', 'rotors', {}, {});
end
at = zeros(1, height(rotors));
at(used) = 1:numel(used);

% ---------------------------------------------------------------- the links
if istable(links) && ~ismember('Ta_Nm', links.Properties.VariableNames)
    links.Ta_Nm = NaN(height(links), 1);    % a table without what the links stand
end
[rows, okLinks] = usedRows(links, {'name', 'kind'}, {'i', 'j', 'carrier', 'k', 'rb_i_mm', 'rb_j_mm', 'z_i', 'Ta_Nm'});
if ~okLinks || isempty(rows)
    fault('torsion_links_empty', 'links', {}, {});
end
KINDS = {'shaft', 'external', 'sun', 'ring'};
for q = rows
    name = word('link', links.name{q});
    kind = links.kind{q};
    ref = [links.i(q), links.j(q), links.carrier(q)];
    need = [true, ~strcmp(kind, 'ring'), any(strcmp(kind, {'sun', 'ring'}))];
    named = ref(need);
    if ~any(strcmp(kind, KINDS))
        fault('torsion_fault_kind', 'links', {q, name}, {q});
    elseif ~all(ismember(named, find(at))) || numel(unique(named)) < numel(named)
        fault('torsion_fault_rotor', 'links', {q, name}, {q, words(need), numel(used)});
    elseif any(ref(~need) > 0)
        fault('torsion_fault_extra', 'links', {q, name, word('kind', kind)}, {q, words(~need & ref > 0)});
    elseif ~inside(links.k(q), K_RANGE)
        fault('torsion_fault_stiffness', 'links', {q, name}, [{q}, num2cell(K_RANGE)]);
    elseif ~strcmp(kind, 'shaft') && ~(inside(links.rb_i_mm(q), R_RANGE) && inside(links.rb_j_mm(q), R_RANGE))
        fault('torsion_fault_radius', 'links', {q, name}, [{q}, num2cell(R_RANGE)]);
    elseif strcmp(kind, 'ring') && links.rb_j_mm(q) <= links.rb_i_mm(q)
        fault('torsion_fault_ring', 'links', {q, name}, {q});
    elseif ~isnan(links.Ta_Nm(q)) && ~inside(links.Ta_Nm(q), T_RANGE)
        fault('torsion_fault_strength', 'links', {q, name}, [{q}, num2cell(T_RANGE)]);
    end
end
if ~isempty(c.faults)
    return
end

% ---------------------------------------------------------------- the train as a whole
R = plain(rotors(used, :));
L = plain(links(rows, :));
for name = {'i', 'j', 'carrier'}
    ref = L.(name{1});
    ref(isnan(ref)) = 0;
    ref(ref > 0) = at(ref(ref > 0));
    L.(name{1}) = ref;
end
for name = {'rb_i_mm', 'rb_j_mm', 'z_i'}
    L.(name{1})(isnan(L.(name{1}))) = 0;
end
m = gbd.calc.torsion.assemble(R, L);
n = height(R);
prop = find(m.A(:, n) ~= 0);
if m.motions > 1
    fault('torsion_open', 'links', {m.motions}, {});
elseif m.motions == 0
    fault('torsion_locked', 'links', {}, {});
elseif ~isscalar(prop) || ~strcmp(L.kind{prop}, 'shaft')
    fault('torsion_prop_shaft', 'links', {}, {n});
else
    [c.rotors, c.links, c.rotorRow, c.linkRow] = deal(R, L, used, rows);
    c.model = m;
    c.prop = prop;
end

    function fault(code, field, msg, action)
        c.faults(end + 1) = gbd.calc.warn(code, field, 'warning', gbd.calc.shared.say([code '_msg'], msg{:}), ...
            gbd.calc.shared.say([code '_action'], action{:}));
    end
end

function [rows, ok] = usedRows(t, texts, numbers)
% The rows of t with an entry; ok false when t is no table with these columns.
rows = zeros(1, 0);
ok = istable(t) && all(ismember([texts, numbers], t.Properties.VariableNames));
ok = ok && all(cellfun(@(f) iscellstr(t.(f)), texts)) && all(cellfun(@(f) isnumeric(t.(f)), numbers)); %#ok<ISCLSTR>
if ok
    filled = false(height(t), 1);
    for f = texts
        filled = filled | ~cellfun(@isempty, t.(f{1}));
    end
    for f = numbers
        filled = filled | ~isnan(t.(f{1}));
    end
    rows = reshape(find(filled), 1, []);
end
end

function tf = inside(x, range)
tf = isfinite(x) && x >= range(1) && x <= range(2);
end

function t = plain(t)
% The table without the properties of a page input.
t = cell2table(table2cell(t), 'VariableNames', t.Properties.VariableNames);
end

function t = word(kind, value)
% The words of a cell in both languages; a dash for a blank one.
t = {'—', '—'};
key = ['torsion_' kind '_' value];
T = gbd.ui.str('tr');
if ~isempty(value) && isfield(T, key)
    t = {gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en')};
end
end

function t = words(which)
% The headings of the columns i, j and carrier that which marks, in both languages.
names = {'i', 'j', 'carrier'};
names = names(which);
t = cell(1, 2);
langs = {'tr', 'en'};
for k = 1:2
    t{k} = strjoin(cellfun(@(n) gbd.ui.str(['torsion_col_' n], langs{k}), names, 'UniformOutput', false), ', ');
end
end
