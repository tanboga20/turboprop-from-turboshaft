function W = modelWarnings(in, G, k, r, label)
%MODELWARNINGS Why the tooth of gear k cannot be modelled, or how far its model holds: each
%   warning on the field that causes it, with its limit rounded the safe way.
%   W = modelWarnings(in, G, k, r, label) for the inputs in, the geometry G with the tool's
%   rack, the result r of gbd.calc.toothfea.rootFea and the input labels by id, {tr, en}.

W = gbd.calc.warn();
p = r.outline;
x = sprintf('x%d', k);
da = sprintf('da%d_mm', k);
x_min = G.(sprintf('x_min%d', k));
gear = say(sprintf('toothfea_gear%d', k));
under = G.(x) < x_min;
real_da = @(R) G.(sprintf('d%d', k)) + 2 * R - G.mn * p.z_n;    % the tip diameter of the virtual radius R
switch r.why
    case 'tool'
        al = in.alphan_deg;
        if p.rho_max >= least('rhofP')
            W = warnOf('toothfea_tool', 'rhofP', 'warning', {}, {label.rhofP, rounded(p.rho_max, 'down')});
        else
            hfP = (pi / 4 - in.rhofP * (1 - sind(al)) / cosd(al)) / tand(al);
            W = warnOf('toothfea_tool', 'hfP', 'warning', {}, {label.hfP, rounded(hfP, 'down')});
        end
    case 'tip'
        limit = rounded(real_da(p.r_thin), 'down');
        if ~isempty(in.(da))
            W = warnOf('toothfea_tip', da, 'warning', {gear}, {label.(da), limit}, '_given');
        else
            W = warnOf('toothfea_tip', x, 'warning', {gear}, {label.(x), limit});
        end
    case {'cut', 'load'}
        if under
            W = warnOf('toothfea_no_flank', x, 'warning', {gear}, {label.(x), rounded(x_min, 'up')});
        elseif strcmp(r.why, 'cut') && ~isempty(in.(da))
            W = warnOf('toothfea_no_flank', da, 'warning', {gear}, ...
                {label.(da), rounded(real_da(p.r_form), 'up')}, '_tip');
        else
            % the load would lie below the involute: too long a path of contact
            field = sprintf('da%d_mm', 3 - k);
            if isempty(in.(field))
                field = 'haP';
            end
            W = warnOf('toothfea_no_flank', field, 'warning', {gear}, {label.(field)}, '_long');
        end
    case {'geometry', 'mesh'}
        % the smallest feature of the outline: a thin tip or a sharp fillet
        field = 'rhofP';
        variant = '';
        R = p.r_tip;
        tip = 2 * R * (p.s0 - (tan(acos(p.r_b / R)) - acos(p.r_b / R)));
        if tip < G.mn * in.rhofP
            field = x;
            variant = '_tip';
        end
        W = warnOf('toothfea_mesh', field, 'warning', {gear, say(['toothfea_step_' r.why]), r.message}, ...
            {label.(field)}, variant);
    otherwise
        if under
            W = warnOf('toothfea_undercut', x, 'warning', {gear, G.(x), gbd.calc.shared.short(x_min, G.(x))}, ...
                {label.(x), rounded(x_min, 'up')});
        end
end
end

function lo = least(id)
% The least value the page takes for input id.
S = gbd.calc.toothfea.spec();
lo = S.inputs(strcmp({S.inputs.id}, id)).lo;
end
