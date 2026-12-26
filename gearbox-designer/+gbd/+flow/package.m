function [files, A, G, S] = package(folder, B, point, lang, fine, material, say)
%PACKAGE A folder that solves the flow round one propeller blade, and its strength, in Ansys.
%   files = gbd.flow.package(folder, B, point, lang): B the blade (gbd.blade.form,
%   gbd.blade.design), point the flight point (gbd.flow.calculate), folder where it goes (made when
%   it is missing; one that holds other things than an earlier package is refused), lang 'tr' or
%   'en' for its texts. gbd.flow.package(..., fine, material, say): fine the mesh of the flow
%   (gbd.flow.options, 'normal'), material the id of data/blades/materials.csv ('aluminium'),
%   say(share, word) told how far it is. files: the names below folder as a cellstr:
%     BENI_OKU.txt           what to do and what the result is good for, in both languages
%     1_FLUENT.bat           solves the flow without a window, then writes the table and the loads
%     3_PAL_GERILME.bat      solves the strength of the blade in ANSYS Mechanical APDL, with the
%                            pressure of Fluent when it is there
%     betik\coz.jou          the instructions for Fluent, with the numbers of this flight point
%     betik\...              finds Ansys, writes the table: the same in every package
%     geometri\pal.csv       the surface of the blade, section by section
%     veri\pal.msh           one blade with its share of the flow space, meshed
%     veri\uygulama.csv      the flight point and what the app found
%     veri\pal_ag.inp        the blade as solid blocks (gbd.flow.solid), in the commands of APDL
%     veri\pal_dugum.csv     where every node of it stands
%     veri\hava.csv          the app's load of the air on the nodes
%     veri\gerilme.csv       what the app found for the strength
%     veri\dil.txt           the language of the messages
%   Ansys writes into sonuc; an earlier result there is deleted, as it belongs to another blade.
%   [files, A, G, S] also returns the app's result (gbd.flow.calculate) and the meshes (gbd.flow.mesh,
%   gbd.flow.solid).
%   Errors: gbd:io:write, gbd:flow:folder when folder holds other things, gbd:flow:speed,
%   gbd:flow:mesh when the mesh has a cell turned inside out.

if nargin < 5 || isempty(fine)
    fine = 'normal';
end
if nargin < 6 || isempty(material)
    material = 'aluminium';
end
if nargin < 7
    say = @(~, ~) [];
end
folder = char(folder);
if isfolder(folder) && ~isfile(fullfile(folder, 'veri', 'uygulama.csv')) && numel(dir(folder)) > 2
    error('gbd:flow:folder', 'The folder %s holds other things.', folder);
end
say(0, 'blade');
A = gbd.flow.calculate(B, point);
S = gbd.flow.solid(A, material);
if S.smallest <= 1e-3                                % ANSYS refuses such a block; 0 or less: turned inside out
    error('gbd:flow:mesh', 'Smallest shape of the blocks of the blade: %.3g.', S.smallest);
end
say(0.05, 'mesh');
o = gbd.flow.options(fine);
G = gbd.flow.mesh(B, A.turn, o.yplus * A.first, o);
if G.volume <= 0 || G.orth < 0.01                    % Fluent User's Guide, "Mesh Requirements and Considerations"
    error('gbd:flow:mesh', 'Smallest orthogonal quality of the mesh: %.3g.', G.orth);
end

from = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'cad_templates', 'flow');
for d = {'', 'betik', fullfile('betik', 'mesaj'), 'geometri', 'veri', 'sonuc'}
    [ok, why] = mkdir(fullfile(folder, d{1}));
    if ~ok
        error('gbd:io:write', 'Cannot make the folder %s: %s', fullfile(folder, d{1}), why);
    end
end
for old = dir(fullfile(folder, 'sonuc', '*.*')).'
    if ~old.isdir
        delete(fullfile(old.folder, old.name));
    end
end

files = cell(1, 0);
values = journalValues(A, G);
for d = {'', 'betik', fullfile('betik', 'mesaj')}
    for f = dir(fullfile(from, d{1})).'
        if ~f.isdir
            text = fileread(fullfile(f.folder, f.name), 'Encoding', 'UTF-8');
            if endsWith(f.name, '.jou')
                text = fill(text, values);
            end
            text = regexprep(text, '\r?\n', '\r\n');
            put(fullfile(d{1}, f.name), @(tmp) write(tmp, text));
        end
    end
end
put(fullfile('geometri', 'pal.csv'), @(tmp) surface(tmp, G.L));
put(fullfile('veri', 'uygulama.csv'), @(tmp) results(tmp, A, G));
put(fullfile('veri', 'pal_ag.inp'), @(tmp) gbd.flow.writeSolid(S, tmp));
put(fullfile('veri', 'pal_dugum.csv'), @(tmp) nodes(tmp, S));
put(fullfile('veri', 'hava.csv'), @(tmp) air(tmp, S));
put(fullfile('veri', 'gerilme.csv'), @(tmp) strength(tmp, A, S, material));
put(fullfile('veri', 'dil.txt'), @(tmp) write(tmp, sprintf('%s\r\n', lang)));
put(fullfile('veri', 'pal.msh'), @(tmp) gbd.flow.writeMesh(G, tmp, @(s) say(0.35 + 0.65 * s, 'file')));
say(1, 'done');

    function put(name, writer)
        files{end + 1} = name;
        gbd.io.writeAtomic(fullfile(folder, name), writer);
    end
end

function write(file, text)
f = fopen(file, 'w', 'n', 'UTF-8');
if f < 0
    error('gbd:io:write', 'Cannot write %s.', file);
end
closes = onCleanup(@() fclose(f));
fwrite(f, text, 'char');
end

% ================================================================ the numbers in the journal

function V = journalValues(A, G)
B = A.B;
area = pi * B.D^2 / 4 / B.blades;
pressure = A.air.rho * 287.05287 * A.air.T;          % the gas law of the standard atmosphere, ISO 2533
V = struct('OMEGA', A.rpm * pi / 30, 'PRESSURE', pressure, 'TEMPERATURE', A.air.T, 'MACH', A.V / A.air.a, ...
    'TOTAL', A.air.T * (1 + 0.2 * (A.V / A.air.a)^2), ...
    'TIP_SPEED', A.rpm * pi / 60 * B.D, 'AREA', area, 'DENSITY', A.air.rho, 'SPEED', A.V, 'CELLS', G.cells, ...
    'SCALE', 1);
end

function text = fill(text, V)
for f = fieldnames(V)'
    text = strrep(text, ['{{' f{1} '}}'], sprintf('%.8g', V.(f{1})));
end
left = regexp(text, '\{\{\w+\}\}', 'match', 'once');
assert(isempty(left), 'gbd:flow:journal', 'No value for %s.', left);
end

% ================================================================ the blade and the app's result

function surface(file, L)
% The closed sections from the hub to the tip, each on its cylinder; x along the blade.
f = fopen(file, 'w');
closes = onCleanup(@() fclose(f));
fprintf(f, 'section;point;r_m;x_m;y_m;z_m\r\n');
n = size(L.W, 1);
for k = 1:L.tip
    w = L.W([1:n, 1], 1, k);
    a = real(w) / L.r(k);
    fprintf(f, '%d;%d;%.7g;%.7g;%.7g;%.7g\r\n', ...
        [repmat(k, 1, n + 1); 1:n + 1; repmat(L.r(k), 1, n + 1); L.r(k) * cos(a)'; L.r(k) * sin(a)'; imag(w)']);
end
end

function results(file, A, G)
% name;value, then the strips along the blade: strip;from;to;thrust and torque per metre of radius,
% of the whole propeller. The strips end where the layers of the mesh do.
[B, R] = deal(A.B, A.R);
f = fopen(file, 'w');
closes = onCleanup(@() fclose(f));
row = @(name, value) fprintf(f, '%s;%.10g\r\n', name, value);
row('blades', B.blades);
row('D_m', B.D);
row('V_ms', A.V);
row('h_m', A.h);
row('rpm', A.rpm);
row('rho', A.air.rho);
row('beta75_deg', A.beta75);
row('T_N', R.T);
row('Q_Nm', R.Q);
row('P_kW', R.P / 1000);
row('CT', R.CT);
row('CP', R.CP);
row('eta', R.eta);
row('cells', G.cells);
e = G.L.r(1:G.L.tip);
e = e(:)';
r = B.r(:)';
x = unique([e(e < r(end)), r]);                     % the app's sum ends at the last station
mean_ = zeros(2, numel(e) - 1);
for q = 1:2
    d = {R.dT, R.dQ};
    y = cumtrapz(x, interp1(r, d{q}(:, 1), x));
    mean_(q, :) = diff(interp1(x, y, min(e, r(end)))) ./ diff(e);
end
fprintf(f, 'strip;%.8g;%.8g;%.8g;%.8g\r\n', [e(1:end - 1); e(2:end); mean_]);
end

% ================================================================ the strength of the blade

function nodes(file, S)
f = fopen(file, 'w');
closes = onCleanup(@() fclose(f));
fprintf(f, 'node;section;place;level;corner;x_m;y_m;z_m\r\n');
fprintf(f, '%d;%d;%d;%d;%d;%.8g;%.8g;%.8g\r\n', [1:size(S.node, 1); S.station'; S.loop'; S.level'; S.corner'; S.node']);
end

function air(file, S)
f = fopen(file, 'w');
closes = onCleanup(@() fclose(f));
on = find(any(S.force, 2));
fprintf(f, 'node;Fx_N;Fy_N;Fz_N\r\n');
fprintf(f, '%d;%.7g;%.7g;%.7g\r\n', [on'; S.force(on, :)']);
end

function strength(file, A, S, material)
% name;value, then the app's stress along the blade: section;r/R;stress in MPa
M = gbd.blade.data().materials;
M = M(M.id == string(material), :);
[~, k] = max(S.body.sigma .* (S.body.x <= 0.9));
f = fopen(file, 'w', 'n', 'UTF-8');
closes = onCleanup(@() fclose(f));
fprintf(f, 'material;%s;%s\r\n', M.name_tr, M.name_en);
V = {'composite', M.shank_share > 0; 'blades', A.B.blades; 'D_m', A.B.D; 'V_ms', A.V; 'h_m', A.h; 'rpm', A.rpm; ...
    'hollow', S.hollow; 'first', S.first; 'nose', S.nose; 'tail', 1; 'mass_kg', S.body.mass; 'force_N', S.body.force; ...
    'Mt_Nm', S.Mt; 'Mq_Nm', S.Mq; 'sigma_max_MPa', S.body.sigma(k); 'sigma_max_at', S.body.x(k); ...
    'limit_MPa', S.body.limit(1)}';
fprintf(f, '%s;%.10g\r\n', V{:});
fprintf(f, 'section;%.8g;%.8g\r\n', [S.body.x'; S.body.sigma']);
end
