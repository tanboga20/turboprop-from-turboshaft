function sets = jointSets(res, kind)
%JOINTSETS The splines or the bolts of the accessory gearbox as input sets of the calculators.
%   sets = gbd.agb.jointSets(res, kind) for a gbd.run result with an accessory gearbox (res.agb)
%   is a struct array with the fields label_tr, label_en, values and entry of the design sets of
%   the calculators; 0x0 without a box. kind is
%     'splines'   for gbd.calc.shafthub.spec: the spline of the quill of each accessory
%                 (gbd.agb.quill) at the largest torque of the accessory, and both splines of the
%                 quill to the reducer at its rated torque; the limits are those the box was
%                 sized with. A pad whose spline is not known has none
%     'bolts'     for gbd.calc.bolt.spec: one of the bolts that hold the box to the reducer at
%                 the largest of the crash loads (res.agb.mount). The studs of the pads have
%                 inch threads, which that calculator does not know: gbd.agb.padLoads checks them

sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
if ~isstruct(res) || ~isfield(res, 'agb') || isempty(res.agb) || ~res.agb.found
    return
end
B = res.agb;
say = @gbd.calc.shared.say;
if strcmp(kind, 'bolts')
    M = B.mount;
    sets = set(say('calc_part_agb_bolts'), 'agb.mount', ...
        struct('thread', M.thread, 'strength_class', M.class, 'bolt_mode', 'axial', 'FA_N', M.F));
    return
end
mat = gbd.agb.quillSteel();
common = struct('joint', 'spline', 'spline_root', 'flat', 'Kphi', mat.K_phi, 'dis_mm', 0, ...
    'Re_MPa', mat.sy, 'pall_MPa', mat.p_all);
for a = B.duties
    s = a.q.spline;
    if ~isempty(s)
        sets(end + 1) = spline(say('calc_part_agb_quill', {a.name_tr, a.name_en}), a.T_max, s, 'agb.necks'); %#ok<AGROW>
    end
end
q = B.quill;
if ~isempty(q)
    T = B.W.shafts(1).T;
    sets(end + 1) = spline(say('calc_part_agb_main_1'), T, q, 'agb.takeoff');
    sets(end + 1) = spline(say('calc_part_agb_main_2'), T, q.big, 'agb.takeoff');
end

    function s = spline(label, T, s, entry)
        % One spline at the torque T [N·m].
        v = common;
        [v.T_Nm, v.m_mm, v.z, v.Ls_mm] = deal(T, 1.27, s.z, s.L);
        if isfield(s, 'm')
            v.m_mm = s.m;
        end
        s = set(label, entry, v);
    end
end

function s = set(label, entry, v)
% One set, every value of it from one step of the calculation.
names = fieldnames(v);
s = struct('label_tr', label{1}, 'label_en', label{2}, 'values', v, ...
    'entry', cell2struct(repmat({entry}, numel(names), 1), names, 1));
end
