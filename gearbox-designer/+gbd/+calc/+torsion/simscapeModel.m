function simscapeModel(name, links)
%SIMSCAPEMODEL Build the Simscape Driveline model of a drive train.
%   gbd.calc.torsion.simscapeModel(name, links) builds the Simulink model name in memory (it
%   is neither saved nor closed) for the links of gbd.calc.torsion.assemble; only their
%   kind, i, j and carrier are used, and rotor 1 is the turbine, the last one the propeller.
%   Needs Simulink, Simscape and Simscape Driveline.
%
%   The kinematics are those of the library's own blocks, with the rotors turning as they
%   really do: Simple Gear with its shafts in opposite directions, and Sun-Planet with
%   Ring-Planet for a planetary stage, whose planets are a rotor of their own. The model
%   moves relative to the steady rotation, so every speed starts at zero; the torques are
%   whole. Its parts:
%     rotor i     an inertia J<i>
%     shaft q     spring k<q>, damper c<q> and a constant torque p<q>, the torque the shaft
%                 carries at the start, in parallel
%     mesh q      the gear block with the tooth ratio g<q>, rigid, in series with a
%                 Rotational Hard Stop: a spring k<q> and damper c<q> that touch above the
%                 angle u<q> and below v<q>. The dead band u<q> - v<q> is the backlash, and
%                 its place gives the torque at the start. It sits on the shaft of gear i,
%                 on that of the sun, and between the ring and the ground
%     turbine     torque Tc + Ts min(t, Te), and Tb until the time Te
%     propeller   torque Tp (1 - Ta min(t, Te))²: with Ta = 1/Te that of the air on a
%                 propeller that slows to rest at a constant rate, constant with Ta = 0
%   All of these are run-time parameters in the workspace of the model, given by
%   gbd.calc.torsion.simscapeRun. The output is the torque of every link [N·m] in the
%   order of links, at the place of its spring, positive as the first rotor turns.
%   The solver has a variable step (ode23t, the trapezoidal rule, which does not damp a
%   vibration); a program built from the model has one of its own (make_simscape_models).

%#exclude load_system new_system add_block add_line get_param set_param Simulink.BlockDiagram.arrangeSystem

n = max([links.i; links.j; links.carrier]);
e = height(links);
turns = simscapeTurns(links, n);
load_system('nesl_utility');
load_system('fl_lib');
load_system('sdl_lib');
new_system(name);
w = get_param(name, 'ModelWorkspace');
ROT = 'fl_lib/Mechanical/Rotational Elements/';
PLANET = 'sdl_lib/Gears/Planetary Subcomponents/';

add('fl_lib/Mechanical/Rotational Elements/Mechanical Rotational Reference', 'Ground');
ground = left('Ground', 1);
node = zeros(1, n);                     % a port of every rotor to connect to
for i = 1:n
    b = sprintf('Rotor %d', i);
    add([ROT 'Inertia'], b);
    tunable(b, 'inertia', sprintf('J%d', i), 1);
    node(i) = left(b, 1);
end
add('nesl_utility/Solver Configuration', 'Solver');
join(right('Solver', 1), node(1));

add('simulink/Signal Routing/Mux', 'Torques', 'Inputs', sprintf('%d', e));
for q = 1:e
    kind = char(links.kind{q});
    from = links.i(q);
    s = sprintf('Torque %d', q);
    add('fl_lib/Mechanical/Mechanical Sensors/Ideal Torque Sensor', s);
    if strcmp(kind, 'shaft')
        elastic = sprintf('Shaft %d', q);
        add([ROT 'Rotational Spring'], elastic);
        tunable(elastic, 'spr_rate', sprintf('k%d', q), 1);
        damper = sprintf('Damper %d', q);
        add([ROT 'Rotational Damper'], damper);
        tunable(damper, 'D', sprintf('c%d', q), 0);
        start = sprintf('Start torque %d', q);
        source(start);
        value = sprintf('p%d', q);
        add('simulink/Sources/Constant', value, 'Value', value);
        w.assignin(value, 0);
        toPhysical(value, start);
        join(right(s, 1), left(elastic, 1));
        join(right(s, 1), left(damper, 1));
        join(right(s, 1), right(start, 2));                         % C of the source
        to = node(links.j(q));
        join(right(elastic, 1), to);
        join(right(damper, 1), to);
        join(left(start, 1), to);                                   % R: driven by it
        join(node(from), left(s, 1));
    else
        elastic = sprintf('Teeth %d', q);
        add([ROT 'Rotational Hard Stop'], elastic, 'model', 'simscape.enum.hardstop.fulldamped');
        tunable(elastic, 'upper_bnd', sprintf('u%d', q), 1e-6);
        tunable(elastic, 'lower_bnd', sprintf('v%d', q), -1e-6);
        for side = {'up', 'low'}
            tunable(elastic, ['stiff_' side{1}], sprintf('k%d', q), 1);
            tunable(elastic, ['D_' side{1}], sprintf('c%d', q), 0);
        end
        join(right(s, 1), left(elastic, 1));
        gear = sprintf('Gears %d', q);
        ratio = sprintf('g%d', q);
        switch kind
            case 'external'                 % ratio of gear j to gear i
                add('sdl_lib/Gears/Simple Gear', gear);
                tunable(gear, 'ratio', ratio, 2);
                join(node(from), left(s, 1));
                join(right(elastic, 1), left(gear, 1));
                join(right(gear, 1), node(links.j(q)));
            case 'sun'                      % ratio of the planet to the sun
                add([PLANET 'Sun-Planet'], gear);
                tunable(gear, 'ratio', ratio, 2);
                join(node(from), left(s, 1));
                join(right(elastic, 1), right(gear, 2));            % S
                join(right(gear, 1), node(links.j(q)));             % P
                join(left(gear, 1), node(links.carrier(q)));        % C
            case 'ring'                     % ratio of the ring to the planet
                add([PLANET 'Ring-Planet'], gear);
                tunable(gear, 'ratio', ratio, 2);
                join(right(gear, 1), left(s, 1));                   % R
                join(right(elastic, 1), ground);
                join(left(gear, 2), node(from));                    % P
                join(left(gear, 1), node(links.carrier(q)));        % C
        end
    end
    out = sprintf('T%d', q);
    add('nesl_utility/PS-Simulink Converter', out, 'Unit', 'N*m');
    join(right(s, 2), left(out, 1));
    add_line(name, [out '/1'], sprintf('Torques/%d', q), 'autorouting', 'on');
end
add('simulink/Sinks/Out1', 'Link torques');
add_line(name, 'Torques/1', 'Link torques/1', 'autorouting', 'on');

% the loads
add('simulink/Sources/Clock', 'Time');
add('simulink/Discontinuities/Saturation', 'Rise', 'UpperLimit', 'Te', 'LowerLimit', '0');
add('simulink/Math Operations/Gain', 'Rate', 'Gain', 'Ts');
add('simulink/Sources/Constant', 'Steady', 'Value', 'Tc');
add('simulink/Sources/Step', 'Until', 'Time', 'Te', 'Before', 'Tb', 'After', '0');
add('simulink/Sources/Step', 'Slope', 'Time', 'Te', 'Before', 'Ts', 'After', '0');
add('simulink/Sources/Constant', 'Zero', 'Value', '0');
add('simulink/Math Operations/Add', 'Sum', 'Inputs', '+++');
add('simulink/Math Operations/Gain', 'Slowing', 'Gain', 'Ta');
add('simulink/Sources/Constant', 'Full speed', 'Value', '1');
add('simulink/Math Operations/Add', 'Speed left', 'Inputs', '+-');
add('simulink/Math Operations/Product', 'Square');
add('simulink/Math Operations/Gain', 'Air', 'Gain', 'Tp');
add('simulink/Math Operations/Gain', 'Air slope', 'Gain', '-2*Tp*Ta');
add('simulink/Sources/Step', 'Air curve', 'Time', 'Te', 'Before', '2*Tp*Ta*Ta', 'After', '0');
line('Time/1', 'Rise/1');
line('Rise/1', 'Rate/1');
line('Rate/1', 'Sum/1');
line('Steady/1', 'Sum/2');
line('Until/1', 'Sum/3');
line('Rise/1', 'Slowing/1');
line('Full speed/1', 'Speed left/1');
line('Slowing/1', 'Speed left/2');
line('Speed left/1', 'Square/1');
line('Speed left/1', 'Square/2');
line('Square/1', 'Air/1');
line('Speed left/1', 'Air slope/1');
for x = {'Tc', 0; 'Ts', 0; 'Tb', 0; 'Te', 1; 'Tp', 0; 'Ta', 0}'
    w.assignin(x{1}, x{2});
end
source('Turbine');
source('Propeller');
toPhysical('Sum', 'Turbine', {'Slope', 'Zero'});    % each with its two derivatives, for Simscape
toPhysical('Air', 'Propeller', {'Air slope', 'Air curve'});
for x = {'Turbine', 1; 'Propeller', n}'
    join(right(x{1}, 2), ground);
    join(left(x{1}, 1), node(x{2}));
end

set_param(name, 'SolverType', 'Variable-step', 'Solver', 'ode23t', 'RelTol', '1e-5', 'AbsTol', '1e-9', ...
    'StopTime', '1', 'DefaultParameterBehavior', 'Tunable', 'LimitDataPoints', 'off', ...
    'SaveTime', 'on', 'SaveOutput', 'on', 'SaveState', 'off', 'SaveFormat', 'StructureWithTime', ...
    'SignalLogging', 'off', 'SimscapeLogType', 'none', 'ExplicitSolverDiagnosticOptions', 'none', ...
    'Description', sprintf(['Torsional model of a drive train (GearboxDesigner), built by ' ...
    'gbd.calc.torsion.simscapeModel.\nThe parameters in the model workspace are placeholders; the page ' ...
    'gives its own.\nRotors turning against the turbine: %s'], mat2str(find(turns < 0))));
Simulink.BlockDiagram.arrangeSystem(name);

    function add(block, as, varargin)
        add_block(block, [name '/' as], varargin{:});
    end

    function tunable(block, parameter, value, start)
        % The block's parameter as the run-time parameter value of the model workspace.
        set_param([name '/' block], [parameter '_conf'], 'runtime', parameter, value);
        w.assignin(value, start);
    end

    function source(as)
        add('fl_lib/Mechanical/Mechanical Sources/Ideal Torque Source', as);
    end

    function toPhysical(signal, block, slopes)
        % The Simulink signal of the block signal as the torque of a source.
        as = ['to ' block];
        add('nesl_utility/Simulink-PS Converter', as, 'Unit', 'N*m');
        line([signal '/1'], [as '/1']);
        if nargin > 2
            set_param([name '/' as], 'FilteringAndDerivatives', 'provide', 'UdotUserProvided', '2');
            line([slopes{1} '/1'], [as '/2']);
            line([slopes{2} '/1'], [as '/3']);
        end
        join(right(as, 1), right(block, 1));
    end

    function line(a, b)
        add_line(name, a, b, 'autorouting', 'on');
    end

    function join(a, b)
        add_line(name, a, b, 'autorouting', 'on');
    end

    function h = left(block, k)
        h = get_param([name '/' block], 'PortHandles').LConn(k);
    end

    function h = right(block, k)
        h = get_param([name '/' block], 'PortHandles').RConn(k);
    end
end
