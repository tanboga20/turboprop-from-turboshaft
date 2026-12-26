function tf = sameSizing(S, R)
%SAMESIZING Whether two sets of inputs lead every search to the same design.
%   tf = gbd.diff.sameSizing(S, R) for two structs of parameter values (gbd.params.Registry
%   toStruct, a run's params) is true when a search would read the same values from both:
%   the inputs of the sizing functions (gbd.arch.baseInputs), what the screening and the
%   arrangements read beside them (gbd.arch.screen, gbd.arch.catalog 'reads'), and the
%   checks every run starts with, passed by both. An input that differs between two such
%   sets has no share in the design, which needs no search to say. The efficiency of the
%   design may still differ: it is calculated at P_MC_kW, which the sizing need not read.
%   false when one of the sets is incomplete.

READ = {'architecture', 'axis_layout', 'prop_rotation', 'stage1_tooth', 'offset_min_mm'};
tf = false;
for f = READ
    if ~isequaln(S.(f{1}), R.(f{1}))
        return
    end
end
try
    [a, b] = deal(sizingInputs(S), sizingInputs(R));
    tf = isequaln(a, b) && (sameStart(S, R) || starts(S, a) && starts(R, b));
catch                                       % a value the sizing needs is blank
end
end

function in = sizingInputs(S)
% gbd.arch.baseInputs(S), the last ones kept: a comparison asks for the same two results
% again and again.
persistent kept
for k = 1:numel(kept)
    if isequaln(kept(k).S, S)
        in = kept(k).in;
        return
    end
end
in = gbd.arch.baseInputs(S);
kept = [struct('S', S, 'in', in), reshape(kept(1:min(end, 5)), 1, [])];
end

function tf = sameStart(S, R)
% The checks every run starts with (gbd.arch.sharedEntries) read the same values.
tf = true;
for f = {'M_tip_cruise', 'M_tip_max', 'M_tip_static', 'M_tip_static_max', 'P_req_kW', 'flat_pct', 'flat_pct_min', ...
        'flat_pct_max'}
    tf = tf && isequaln(S.(f{1}), R.(f{1}));
end
end

function tf = starts(S, in)
% The run of S gets past the checks every run starts with.
tf = true;
for e = gbd.arch.sharedEntries(S, in)
    tf = tf && all([e.checks.pass]);
end
end
