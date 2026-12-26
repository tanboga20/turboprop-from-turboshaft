classdef LibraryEnginesTest < matlab.unittest.TestCase
%LIBRARYENGINESTEST The engines of the library the long tests do not run.
%   The long tests take the benchmark engines (gbd.lib.engines('benchmark')). Each of the others
%   is loaded here with its example, which must be complete, without a conflict and with a
%   propeller that can take the engine. The app finds a design for the smallest and for the
%   largest of them.

    methods (Test)
        function testEveryOtherEngineIsComplete(tc)
            P = gbd.lib.propellers();
            for id = others()
                reg = loaded(id);
                tc.verifyEmpty(reg.conflicts(), id);
                tc.verifyFalse(any([reg.missing().blocks]), id);
                for d = ["P_rated_kW" "T_TO_Nm" "T_MC_Nm" "T_prop_Nm" "i_total"]
                    v = reg.value(char(d));
                    tc.verifyTrue(isscalar(v) && isfinite(v) && v > 0, id + " " + d);
                end
                X = gbd.lib.examples();
                prop = string(X.typed{X.example == id & X.param == "propeller_id"});
                F = gbd.lib.propellerFit(P(P.id == prop, :), struct('P_TO_kW', reg.value('P_rated_kW'), ...
                    'P_MC_kW', reg.value('P_MC_kW'), 'n_prop_rpm', reg.value('n_prop_rpm'), ...
                    'prop_rotation', char(reg.value('prop_rotation'))));
                tc.verifyTrue(ismember(F.state, ["fits" "ask"]), id + ": " + F.code);
            end
        end

        function testTheSmallestAndTheLargestGiveADesign(tc)
            for id = ends(others())
                res = gbd.run(loaded(id));
                tc.verifyTrue(res.ok, id + ": " + string(res.message));
            end
        end
    end
end

function ids = others()
% The engines that are no benchmark, from the smallest to the largest.
E = sortrows(gbd.lib.engines(), 'P_TO_kW');
ids = reshape(E.id(E.benchmark ~= 1 | isnan(E.benchmark)), 1, []);
end

function ids = ends(ids)
if numel(ids) > 2
    ids = ids([1, end]);
end
end

function reg = loaded(id)
reg = gbd.params.Registry();
gbd.lib.applyExample(reg, id);
end
