function propellerFiles(put, P, A, lang, names)
% The files of 4_PERVANE.bat in the folder "veri": the shaft, its bearings, the propeller and their loads. The results of the
% app go into pervane_uygulama.csv alone, which only the comparison reads. put(name, writer) writes one of them, names are those
% of the seats.
SHAFT = 1000 * ceil(size(A.X, 2) / 1000) + 1000;     % the nodes of the shaft come after this number
LONGEST = 10;                                        % mm, the longest beam element

z = unique(round([P.steps(:, 1); P.steps(:, 2); [P.points.z].'; P.masses(:, 1); reshape([P.teeth.z], [], 1)], 4));
knots = z(1);
for k = 2:numel(z)
    n = ceil((z(k) - z(k - 1)) / LONGEST);
    knots = [knots; z(k - 1) + (z(k) - z(k - 1)) * (1:n).' / n]; %#ok<AGROW>
end
at = @(z) SHAFT + find(abs(knots - z) < 1e-3, 1);
speeds = P.n * [0 0.5 1 1.5 2 4 6 8 10 12];            % rpm, each takes ANSYS about half a minute with the housing
place = arrayfun(@(p) at(p.z), P.points);

put('pervane_mil.mac', @shaftOf);
put('pervane_sayilar.inp', @numbers);
put('pervane_dis.mac', @teeth);
for k = 1:numel(P.sets)
    put(sprintf('pervane_yuk_%d.mac', k), @(fid) forces(fid, P.sets(k).F));
end
for i = 1:numel(P.springs)
    s = A.seats(P.springs(i).seat);
    own = rest(P.springs(i));
    put(sprintf('pervane_yuva_%d.txt', i), @(fid) fprintf(fid, '%10d%16.8E\r\n', [s.nodes(own); s.share(own) / sum(s.share)]));
end
put('pervane_uygulama.csv', @(fid) appOf(fid, P, A, speeds, lang, names));

    function own = rest(b)
        % The nodes on which a bearing rests: the corners of the faces have no share of the area.
        share_ = A.seats(b.seat).share;
        own = share_ > 1e-6 * max(share_);
    end

    function shaftOf(fid)
        fprintf(fid, '! the propeller shaft from step to step: a beam with the diameter and the bore of the drawing\r\n');
        for j = 1:size(P.steps, 1)
            if P.steps(j, 4) > 0
                fprintf(fid, 'SECTYPE,%d,BEAM,CTUBE\r\nSECDATA,%.10g,%.10g,24\r\n', j, P.steps(j, 4) / 2, P.steps(j, 3) / 2);
            else
                fprintf(fid, 'SECTYPE,%d,BEAM,CSOLID\r\nSECDATA,%.10g,24\r\n', j, P.steps(j, 3) / 2);
            end
        end
        fprintf(fid, 'N,%d,0,0,%.10g\r\n', [SHAFT + (1:numel(knots)); knots.']);
        fprintf(fid, 'N,%d,0,%.10g,%.10g\r\n', SHAFT - 1, 1e3, knots(1));       % shows the beams their second axis
        middle = (knots(1:end - 1) + knots(2:end)) / 2;
        hub = middle > P.steps(end, 2);
        for j = 1:numel(middle)
            step = find(P.steps(:, 2) > middle(j), 1);
            if hub(j)
                step = size(P.steps, 1);
                if ~hub(j - 1)
                    fprintf(fid, ['! from the flange on it is the hub of the propeller: it does not bend, and its mass is in that of ' ...
                        'the propeller\r\nMAT,3\r\n']);
                end
            end
            fprintf(fid, 'SECNUM,%d\r\nE,%d,%d,%d\r\n', step, SHAFT + j, SHAFT + j + 1, SHAFT - 1);
        end
    end

    function numbers(fid)
        fprintf(fid, 'E_SHAFT=%.10g\r\nNU_SHAFT=%.10g\r\nRHO_SHAFT=%.10g\r\n', P.E, P.nu, P.rho);
        fprintf(fid, 'N_BEAR=%d\r\nN_SET=%d\r\nN_MASS=%d\r\nN_DRIVE=%d\r\nN_PROP=%d\r\nG_EARTH=%.10g\r\nTURN=%d\r\nPILOT=%d\r\nN_MODE=20\r\n', ...
            numel(P.springs), numel(P.sets), size(P.masses, 1), place(1), place(2), P.g, P.turn, SHAFT + 900);
        fprintf(fid, '! how stiff the engine mount holds the flange against a tilt [N mm/rad], 0: it does not move; its middle [mm]\r\n');
        fprintf(fid, 'K_MOUNT=%.10g\r\nX_MOUNT=%.10g\r\nY_MOUNT=%.10g\r\nZ_MOUNT=%.10g\r\n', sum(P.tilt), mean(A.X(:, A.held), 2));
        fprintf(fid, '! for each bearing: the node of the shaft, 1 along the axis or 0 across it, force = K x way^POWER [N, mm]\r\n');
        for d = {'B_NODE', 'B_AXIAL', 'B_K', 'B_POWER', 'B_COUNT'}
            fprintf(fid, '*DIM,%s,ARRAY,%d\r\n', d{1}, numel(P.springs));
        end
        for j = 1:numel(P.springs)
            fprintf(fid, 'B_NODE(%d)=%d\r\nB_AXIAL(%d)=%d\r\nB_K(%d)=%.10g\r\nB_POWER(%d)=%.10g\r\nB_COUNT(%d)=%d\r\n', j, place(2 + j), j, ...
                strcmp(P.springs(j).role, 'qj'), j, P.springs(j).K, j, P.springs(j).power, j, sum(rest(P.springs(j))));
        end
        fprintf(fid, '! what sits on the shaft: node, mass [t], moments of inertia about a diameter and about the axis [t mm2]\r\n');
        fprintf(fid, '*DIM,M_ON,ARRAY,%d,4\r\n', size(P.masses, 1));
        for j = 1:size(P.masses, 1)
            values = [at(P.masses(j, 1)), P.masses(j, 2:4)];
            fprintf(fid, 'M_ON(%d,%d)=%.10g\r\n', [j * ones(1, 4); 1:4; values]);
        end
        fprintf(fid, '! for each load: the factors on the torque and on the weight, thrust [N], torque and moment [N mm]\r\n');
        for d = {'S_OVER', 'S_NZ', 'S_THRUST', 'S_TORQUE', 'S_MOMENT'}
            fprintf(fid, '*DIM,%s,ARRAY,%d\r\n', d{1}, numel(P.sets));
        end
        for j = 1:numel(P.sets)
            s = P.sets(j);
            fprintf(fid, ['S_OVER(%d)=%.10g\r\nS_NZ(%d)=%.10g\r\nS_THRUST(%d)=%.10g\r\nS_TORQUE(%d)=%.10g\r\nS_MOMENT(%d)=%.10g\r\n'], ...
                j, s.over, j, s.nz, j, s.thrust, j, s.torque, j, s.moment);
        end
        fprintf(fid, '! the speeds [rpm]\r\nN_SPEED=%d\r\n*DIM,RPM,ARRAY,%d\r\n', numel(speeds), numel(speeds));
        fprintf(fid, 'RPM(%d)=%.10g\r\n', [1:numel(speeds); speeds]);
    end

    function teeth(fid)
        fprintf(fid, '! the forces of the teeth on the shaft at the rated torque [N, N mm]; OVER makes them those of the load\r\n');
        if isempty(P.teeth)
            return
        end
        F = [0 0 0];
        M = [0 0 0];
        for t = P.teeth                              % all of them on the one gear of the shaft
            F = F + t.F;
            M = M + cross([t.x, t.y, 0], t.F);
        end
        n = at(P.teeth(1).z);
        for d = 1:3
            fprintf(fid, 'F,%d,F%s,OVER*(%.9E)\r\nF,%d,M%s,OVER*(%.9E)\r\n', n, char('W' + d), F(d), n, char('W' + d), M(d));
        end
    end
end

function forces(fid, F)
name = 'XYZ';
for d = 1:3
    n = find(F(d, :));
    fprintf(fid, ['F,%d,F' name(d) ',%.9E\r\n'], [n; F(d, n)]);
end
end

function appOf(fid, P, A, speeds, lang, names)
% What stands beside the results of ANSYS.
fprintf(fid, 'kind,load,item,1,2,3,4,5,6,name\r\n');
for k = 1:numel(P.sets)
    s = P.sets(k);
    fprintf(fid, 'load,%d,0,%.9g,%.9g,%.9g,%.9g,%.9g,,"%s"\r\n', k, s.over, s.nz, s.thrust, s.torque, s.moment, s.(['label_' lang]));
    for i = 1:numel(P.springs)
        fprintf(fid, 'force,%d,%d,%.9g,%.9g,%.9g,,,,""\r\n', k, i, s.app.force(:, i));
        if ~isnan(s.app.slope(i))
            fprintf(fid, 'slope,%d,%d,%.9g,,,,,,""\r\n', k, i, s.app.slope(i));
        end
    end
    for j = 1:numel(A.zones)
        h = A.sets(s.housing);
        fprintf(fid, 'peak,%d,%d,%.9g,%.9g,,,,,""\r\n', k, A.zones(j).number, h.peak(j), h.allowed(j));
    end
end
for i = 1:numel(P.springs)
    b = P.springs(i);
    fprintf(fid, 'bearing,0,%d,%d,%.9g,%.9g,%.9g,%d,,"%s"\r\n', i, b.count, b.d_w, max(b.l_w, 0), b.C0, strcmp(b.role, 'qj'), ...
        strtrim([names{b.seat} ' ' b.name]));
end
for i = 1:numel(P.teeth)
    t = P.teeth(i);
    fprintf(fid, 'teeth,0,%d,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,""\r\n', i, t.T, t.d, t.alpha, t.beta, t.Ft, t.Fr);
end
fprintf(fid, 'speed,0,0,%.9g,%.9g,%s,,,,""\r\n', P.n, P.n_max, strrep(sprintf('%g', P.blades), 'NaN', ''));
fprintf(fid, 'speeds,0,%d,%.9g,%.9g,%.9g,%.9g,%.9g,,""\r\n', [0 1; reshape(speeds, 5, 2)]);
fprintf(fid, 'turn,0,0,%d,,,,,,""\r\n', P.turn);
fprintf(fid, 'mass,0,0,%.9g,%.9g,%.9g,,,,""\r\n', P.masses(end, 2:4));
n = [P.app.n_fwd, P.app.n_bwd];
n(isnan(n)) = Inf;                                    % none
fprintf(fid, 'critical,0,0,%.9g,%.9g,,,,,""\r\n', n);
end
