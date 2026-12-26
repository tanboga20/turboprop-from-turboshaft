function m = leanMass(code, in, r, q, gears, on, load, d_prop, tight, quick)
%LEANMASS What a design weighs at least with the lightest shafts its loads allow [kg], for arrays.
%   m = leanMass(code, in, r, q, gears, on, load, d_prop, tight)
%   m = leanMass(code, in, r, q, gears, on, load, d_prop, tight, true)
%
%   gbd.size.shafts gives a shaft another diameter and another bore than the search builds it with, and
%   the design may become lighter by it. It takes both from gbd.size.sections: a diameter some steps
%   from that of the build, and at each a bore the loads allow. strongBore gives a bore at least as
%   large. So the lightest of all diameters is a bound for whatever the sizing chooses. Every diameter
%   is weighed as a whole design: with its bearings, their liners and seats, the length of the housing
%   and what it leaves of the gears on it.
%
%   q has the fields of gbd.arch.layout.frame with d_in and d_mid, the shafts as built [mm]. gears is the
%   mass of the gears with the bores they come with [kg], and on has a handle each for in, mid and prop:
%   what the gears gain when that shaft gets the diameter d. load has the torques T_in and T_mid and the
%   moments M_in and M_mid [N·m], and M_prop, what the gear on the propeller shaft of M0 and M3 adds
%   to its moment. d_prop is the propeller shaft [mm]: the least one in M0 and M3, and the one every
%   design gets in M1, M2 and M4, where no gear loads it. tight is that of gbd.goal.bound.
%   The masses of the shafts of M1, M2 and M4 add up, so each is tried by itself. In M0 and M3 the
%   bearings of one shaft set the length of another, so all of them are tried together. A thicker shaft
%   can be lighter where it takes more from its sun or pinion than it weighs itself.
%   quick (false) true gives a value a few percent lower for many designs at once: every part beside
%   the thinnest shafts, and the steel of each shaft at the diameter best for it alone.

m = Inf;
if ~any(isfinite(d_prop(:)))
    return
end
rho = gbd.mat.rho(in, 'shaft');
keys = {'in', 'mid'};
keys = keys([true, any(strcmp(code, {'M1', 'M2', 'M3'}))]);
d0 = q.d_in(isfinite(q.d_in));
if numel(keys) > 1
    d0 = [d0(:); reshape(q.d_mid(isfinite(q.d_mid)), [], 1)];
end
down = max([0; thinner(d0(:), in)]);
up = gbd.size.limits().more / in.shaft_step;
if nargin > 9 && quick
    m = apart(-down:up);
elseif ~any(strcmp(code, {'M0', 'M3'}))
    m = alone(-down:up);
elseif strcmp(code, 'M0')
    m = together(-down:up);
else
    for up = unique([min([3 7], up), up])   % further up only while the last step does not weigh more
        [m, sure] = together(-down:up);
        if sure
            return
        end
    end
end

    function m = apart(j)
        % The other parts with every shaft at its least diameter and without its steel; then each shaft
        % as if the others were not there. Its length is what a bore takes out of its volume.
        steps = reshape(j, 1, 1, []);
        x = q;
        [own, thin] = deal(cell(1, numel(keys)));
        for i = 1:numel(keys)
            [y, d] = with(q, keys{i}, steps);
            own{i} = struct('ring', pi / 4 * rho * (d.^2 - y.(['di_' keys{i}]).^2), 'on', on.(keys{i})(d));
            thin{i} = min(d + 0 * y.(['di_' keys{i}]), [], 3);
            if i == 1 && any(strcmp(code, {'M2', 'M4'}))
                own{i}.on = own{i}.on - hole(thin{i} + 2 * r.running_clearance, d - thin{i}, r.housing_wall);
            end
            [x.(['d_' keys{i}]), x.(['di_' keys{i}])] = deal(thin{i});
        end
        fixed = any(strcmp(code, {'M1', 'M2', 'M4'}));
        if fixed                            % the one propeller shaft of every design
            P = gbd.arch.layout.propEnd(d_prop, in, r, gbd.arch.layout.forShaft(in, 'prop').shaft_bore * d_prop);
        else
            low = min(d_prop(:));
            d = reshape(low - in.shaft_step * thinner(low, in):in.shaft_step:in.shaft_d_max, 1, 1, []);
            [M_alt, M_lim] = gbd.arch.layout.propMoments(in);
            [~, b] = strongBore(in, in.T_prop, {max(M_alt, M_alt / 2 + load.M_prop), ...
                max(M_lim, M_lim / 2 + in.K_over * load.M_prop)}, d, 0, false);
            d = d + 0 * b;
            least = min(d, [], 3);
            none = isnan(least);
            if all(none(:))
                m = Inf(size(q.D_z + thin{1}));
                return
            end
            least(none) = min(least(:));
            [most, small] = deal(least);
            for e = reshape(unique(least), 1, [])
                at = d == e;
                [most(least == e), small(least == e)] = deal(max(b(at)), min(b(at)));
            end
            P = gbd.arch.layout.propEnd(least, in, r, most);
            P.flange = min(P.flange, gbd.arch.layout.propEnd(least, in, r, small).flange);
            P.d_i = P.d;
        end
        [m, H] = weighed(x, P, 0);
        for i = 1:numel(keys)
            m = m + min(own{i}.ring .* H.long.(keys{i}) + own{i}.on, [], 3);
        end
        if ~fixed
            wider = r.bearing_D_slope * (d - P.d);      % as much as its bearing at most
            m = m + min(pi / 4 * rho * (d.^2 - b.^2) .* H.long.prop + on.prop(d) ...
                - hole(H.passes{1}, wider, r.housing_wall + H.plate * r.housing_plate_t), [], 3);    % NaN with none
        end
        m(isnan(m)) = Inf;
    end

    function m = hole(D, wider, t)
        % What a hole of the diameter D in a wall of the thickness t takes away more when it is wider.
        m = pi / 4 * in.rho_al * t * ((D + wider).^2 - D.^2);
    end

    function m = alone(j)
        % Each shaft by itself, the other one as built.
        P = gbd.arch.layout.propEnd(d_prop, in, r, gbd.arch.layout.forShaft(in, 'prop').shaft_bore * d_prop);
        now = {on.in(q.d_in), 0};
        if numel(keys) > 1
            now{2} = on.mid(q.d_mid);
        end
        own = weighed(q, P, now{1} + now{2});
        m = own;
        for i = 1:numel(keys)
            [x, d] = with(q, keys{i}, reshape(j, 1, 1, []));
            y = weighed(x, P, on.(keys{i})(d) + now{3 - i});
            m = m + min(y, [], 3) - own;
        end
        m(isnan(m)) = Inf;
    end

    function [m, sure] = together(j)
        % Every diameter of one shaft with every one of the others.
        [x, d] = with(q, 'in', reshape(j, 1, 1, []));
        change = on.in(d);
        if numel(keys) > 1
            [x, d] = with(x, 'mid', reshape(j, 1, 1, 1, []));
            change = change + on.mid(d);
        end
        [M_alt, M_lim] = gbd.arch.layout.propMoments(in);
        M = {max(M_alt, M_alt / 2 + load.M_prop), max(M_lim, M_lim / 2 + in.K_over * load.M_prop)};
        [m, last, before] = deal(Inf);
        rises = 0;
        low = min(d_prop(:));
        d_p = low - in.shaft_step * thinner(low, in):in.shaft_step:in.shaft_d_max;
        each = change + load.M_prop;
        some = 1 + 5 * (numel(each) < 5000);    % so many diameters at once, where the arrays are small
        for i = 1:numel(keys)                   % without the thin ones that no design has the strength for
            strong = any(~isnan(x.(['di_' keys{i}])), [1 2]);
            at = repmat({':'}, 1, 4);
            at{2 + i} = min([find(strong, 1), numel(strong) - 1]):numel(strong);
            for f = {['d_' keys{i}], ['di_' keys{i}]}
                x.(f{1}) = x.(f{1})(at{:});
            end
            if size(change, 2 + i) > 1
                change = change(at{:});
            end
        end
        for k = 1:some:numel(d_p)
            d = reshape(d_p(k:min(k + some - 1, end)), 1, 1, 1, 1, []);
            [~, b] = strongBore(in, in.T_prop, M, d, 0, false);
            most = max(b, [], [1 2]);
            strong = ~isnan(most(:));
            if ~any(strong)
                continue
            end
            [d, b, most] = deal(d(:, :, :, :, strong), b(:, :, :, :, strong), most(:, :, :, :, strong));
            P = gbd.arch.layout.propEnd(d, in, r, most);
            small = min(b, [], [1 2]);
            if any(small ~= most)
                P.flange = min(P.flange, gbd.arch.layout.propEnd(d, in, r, small).flange);
            end
            P.d_i = b;
            y = weighed(x, P, change + on.prop(d));
            last = min(last, min(y(:, :, end, :, :), [], [4 5]));
            before = min(before, min(y(:, :, end - 1, :, :), [], [4 5]));
            if numel(keys) > 1
                last = min(last, min(y(:, :, :, end, :), [], [3 5]));
                before = min(before, min(y(:, :, :, end - 1, :), [], [3 5]));
            end
            y = min(y, [], [3 4]);
            for i = 1:size(y, 5)
                rises = (rises + 1) * all(y(:, :, 1, 1, i) >= m & ~isnan(b(:, :, 1, 1, i)), 'all');
                m = min(m, y(:, :, 1, 1, i));
            end
            if rises >= 2                   % a thicker one only weighs more
                break
            end
        end
        sure = all(last > before | isinf(m), 'all');
    end

    function [x, d] = with(x, key, j)
        % The frame with the shaft key at j steps from the diameter as built.
        [d, b] = strongBore(in, load.(['T_' key]), load.(['M_' key]), q.(['d_' key]), j);
        [x.(['d_' key]), x.(['di_' key])] = deal(d, b);
    end

    function [m, H] = weighed(q, P, change)
        % The mass of the design with a frame, less than its bolts and liners may still add, and the frame.
        H = gbd.arch.layout.frame(code, q, P, in, r);
        if ~tight                           % the least widths of many options say nothing of this nose
            H.L_rear = 0;
        end
        [cast, bolts] = gbd.arch.layout.housingVolume(H, r.joint(1), r);
        m = gears + change + in.rho_steel * (H.bearings + H.lining + H.screws + bolts) ...
            + rho * (H.prop + H.own + H.coupling) + in.rho_al * cast;
        m(isnan(m)) = Inf;
    end
end
