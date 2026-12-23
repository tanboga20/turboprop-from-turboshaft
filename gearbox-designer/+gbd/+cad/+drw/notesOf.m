function N = notesOf(part, T, lang, R, h, V, P)
%NOTESOF The general notes of the sheet of a part, a cellstr in lang ('tr' or 'en').
%   N = gbd.cad.drw.notesOf(part, T, lang, R, h, V, P): part with the fields of
%   gbd.cad.drw.seatBearings, T its proposals, R the drawing rules, h its heat treatment
%   (gbd.prod.heat), V its views (gbd.cad.drw.viewsOf), P the part plan. They carry what the views do not: the unit, the general tolerance (the first
%   row of R.general for the kind of the part), the heat treatment, the chamfers and fillets, the
%   wall of a housing, the places of its bolt and dowel holes, the division of the pin holes, a
%   surface with other tolerances than those like it, the splines, the clearance and the
%   rollers of a planet bearing, and what is not chosen yet.

val = @(name) part.params(strcmp({part.params.name}, name)).value;
has = @(name) any(strcmp({part.params.name}, name));
num = @(x) gbd.cad.drw.fmtValue(round(x, 3), lang);
isHousing = strcmp(part.kind, 'housing');
N = {say('unit')};
row = find(R.general.part_kind == "" | R.general.part_kind == string(part.kind), 1);
if ~isempty(row)
    N{end + 1} = say('general', char(R.general.class(row)));
end
if isHousing
    N{end + 1} = say('cast');
end
if any(strcmp({T.frames.characteristic}, 'position'))
    N{end + 1} = say('basic');
end
heat();
if has('end_chamfer') || has('chamfer')
    name = 'end_chamfer';
    if has('chamfer')
        name = 'chamfer';
    end
    N{end + 1} = say('chamfer', num(val(name)));
end
if has('fillet')
    N{end + 1} = say('fillet', num(val('fillet')));
end
switch part.kind
    case 'carrier'
        N{end + 1} = say('pins', num(val('n_pins')));
        if has('post_w')
            N{end + 1} = say('posts', num(val('n_pins')));
        end
    case 'housing'
        if any(startsWith({part.features.name}, 'Shell'))
            N{end + 1} = say('wall', num(val('wall')));
        end
        if any(startsWith({part.features.name}, 'Boss'))
            N{end + 1} = say('boss', num(2 * val('wall')));
        end
        ribs();
        bolts();
end
grooves();
if strcmp(part.kind, 'shaft') && has('flange_d')
    if has('flange_holes_n') && isfield(P, 'layout') && isfield(P.layout, 'prop_flange')
        F1 = P.layout.prop_flange;
        if isempty(F1.model)               % no published pattern: one of the app
            N{end + 1} = say('flange_own', num(F1.n), F1.thread, num(F1.dowels), num(F1.d_dowel));
        else
            N{end + 1} = say('flange_pattern', F1.model);
        end
    elseif ~has('flange_holes_n')
        N{end + 1} = say('flange_holes');
    end
end
if any(startsWith({part.features.name}, 'Oil'))
    N{end + 1} = say('oil');
end
ofPattern = false;                         % whether one of them belongs to a pattern of holes
for s1 = part.surfaces(alikeSurfaces(part.surfaces, T) == 0)
    if isHousing                           % its sister on this side of the main plane is drawn
        N{end + 1} = say('sister', num(s1.d), toleranceOf(s1.id)); %#ok<AGROW>
        continue
    end
    name = gbd.cad.drw.surfaceName(part, s1);
    N{end + 1} = say('other', name{1 + strcmp(lang, 'en')}, toleranceOf(s1.id)); %#ok<AGROW>
    ofPattern = ofPattern || any(~cellfun(@isempty, {T.frames(strcmp({T.frames.surfaceId}, s1.id)).pattern}));
end
if ofPattern
    N{end + 1} = say('pattern');
end
if ~isempty(part.gear)
    N{end + 1} = say('teeth');
end
splines = part.surfaces(strcmp({part.surfaces.type}, 'spline_seat') | strcmp({part.surfaces.on}, 'spline'));
if any(cellfun(@isempty, {splines.spline}))
    N{end + 1} = say('spline');
elseif ~isempty(splines)
    N{end + 1} = say('spline_drawn');
end
if isfield(part.surfaces, 'rollers')
    for s1 = part.surfaces(~cellfun(@isempty, {part.surfaces.rollers}))
        w = s1.rollers;
        N{end + 1} = say('rollers', num(w.play_um(1)), num(w.play_um(2)), gbd.ui.fmt(w.D_w, lang, 'Significant', 5)); %#ok<AGROW>
    end
end
for s1 = splines(~cellfun(@isempty, {splines.spline}))
    if ~isnan(s1.spline.crown_R)
        N{end + 1} = say('crown', num(round(s1.spline.crown_R)), num(s1.spline.crown_drop)); %#ok<AGROW>
        break
    end
end

    function heat()
        % the treatment, the depth of the hard layer after grinding and the hardness
        if isempty(h) || strcmp(h.process, 'none')
            return
        end
        span = @(x) strjoin(unique({num(x(1)), num(x(2))}, 'stable'), '–');
        switch h.process
            case {'carburize', 'nitride'}
                if any(isnan(h.case_HRC))
                    hard = [num(h.case_HV), ' HV'];
                else
                    hard = [span(h.case_HRC), ' HRC'];
                end
                if any(isnan([h.depth_lo, h.depth_hi]))
                    N{end + 1} = say([h.process '_no_depth'], hard, span(h.core_HRC));
                else
                    N{end + 1} = say(h.process, span([h.depth_lo, h.depth_hi]), num(h.limit_HV), hard, span(h.core_HRC));
                end
            case 'through'
                N{end + 1} = say('through', span(h.core_HRC));
            otherwise
                N{end + 1} = say(h.process);
        end
    end

    function bolts()
        % the bolt holes stand evenly on a line inside the edge, so the place of one gives all;
        % the dowel holes are made with the parts together
        F = part.features;
        c = F(strcmp({F.name}, 'FlangeHoles')).args.circles;
        at = c(abs(c(:, 1)) < 1e-6, 2);
        if isempty(at)
            [~, k] = min(c(:, 2));
            side = {'left', 'right'};      % as the end view shows it
            E = V(strcmp({V.name}, 'end'));
            N{end + 1} = say(['bolts_' side{1 + (c(k, 1) * E.hv(1) > 0)}], num(size(c, 1)), num(val('flange_w') / 2), ...
                num(abs(c(k, 1))), num(abs(c(k, 2))));
        else
            N{end + 1} = say('bolts_axis', num(size(c, 1)), num(val('flange_w') / 2));
        end
        if has('n_dowels')
            N{end + 1} = say('dowels', num(val('n_dowels')));
        end
    end

    function ribs()
        % how many plates tie the nose to its wall, how thick, where they stand and where they end
        A = part.features(startsWith({part.features.name}, 'Rib_'));
        if isempty(A)
            return
        end
        A = [A.args];
        a = sort(mod([A.angle], 360));
        gaps = diff([a, a(1) + 360]);
        s = {say('ribs_even', num(numel(a)), num(A(1).t))};
        if max(gaps) - min(gaps) > 1e-6    % some places are taken by other bearings
            s = {say('ribs_step', num(numel(a)), num(min(gaps)), num(A(1).t))};
        end
        if any(abs(a - 90) < 1e-6)
            s{end + 1} = say('ribs_top');
        elseif any(abs(a - 270) < 1e-6)
            s{end + 1} = say('ribs_bottom');
        end
        s{end + 1} = say('ribs_reach');
        shell = solidOf(part, 0);
        shell = shell(startsWith({shell.of}, 'Shell'));
        if any(arrayfun(@endsEarly, A))
            s{end + 1} = say('ribs_short');
        end
        s{end + 1} = say('ribs_section');
        N{end + 1} = strjoin(s, ' ');

        function tf = endsEarly(q)
            % whether the shell still goes on a wall thickness beyond the end of the rib
            p = (q.r(2) + val('wall')) * [cosd(q.angle), sind(q.angle)];
            tf = false;
            for c = shell
                [lo, hi] = spansAt(c, p(2));
                tf = tf || any(p(1) > lo & p(1) < hi);
            end
        end
    end

    function grooves()
        % the grooves of the pins that hold a ring gear, half in the ring and half in the housing
        o = part.features(strcmp({part.features.name}, 'PinGrooves'));
        if isempty(o)
            return
        end
        c = o(1).args.circles;
        if ~isHousing                      % the first one was laid on a tooth
            N{end + 1} = say('grooves_ring', num(size(c, 1)));
            return
        end
        E = V(strcmp({V.name}, 'end'));
        a = atan2d(c(:, 1) * E.hv(1), c(:, 2));                  % from the vertical, to the right
        [~, k] = min(abs(a));
        side = {'left', 'right'};
        N{end + 1} = say(['grooves_' side{1 + (a(k) > 0)}], num(size(c, 1)), num(round(abs(a(k)), 2)));
    end

    function s = toleranceOf(id)
        % the class, the frames and the roughness of a surface in words
        s = {T.fits(strcmp({T.fits.surfaceId}, id)).class};
        for f = T.frames(strcmp({T.frames.surfaceId}, id))
            c = cellsOf(f, lang);
            s{end + 1} = strjoin([{lower(gbd.ui.str(['choice_gdt_characteristic_' f.characteristic], lang))}, c(2:end)], ' '); %#ok<AGROW>
        end
        for f = T.surfaces(strcmp({T.surfaces.surfaceId}, id))
            s{end + 1} = ['Ra ' num(f.Ra)]; %#ok<AGROW>
        end
        s = strjoin(s, ', ');
    end

    function s = say(key, varargin)
        s = sprintf(gbd.ui.str(['drwsheet_note_' key], lang), varargin{:});
    end
end
