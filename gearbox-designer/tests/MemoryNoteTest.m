classdef MemoryNoteTest < matlab.unittest.TestCase
    % What a housing needs of the memory, and the word on it before it is solved.

    methods (Test)
        function testAFinerMeshTakesMore(tc)
            free = gbd.calc.shared.freeMemory();
            tc.verifyTrue(isnan(free) || free > 0);
            [mb, way] = gbd.calc.housingfea.solverMemory(150000);
            tc.verifyGreaterThan(mb, gbd.calc.housingfea.solverMemory());
            tc.verifyGreaterThan(way, mb);
        end

        function testLittleFreeMemoryIsSaid(tc)
            % One sentence with what helps, before the housing is solved. Nothing where the memory is enough or unknown.
            needs = gbd.calc.housingfea.solverMemory();
            tc.verifyEmpty(gbd.ui.memoryNote('tr', needs));
            tc.verifyEmpty(gbd.ui.memoryNote('en', NaN));
            for lang = {'tr', 'en'}
                s = gbd.ui.memoryNote(lang{1}, 1229);
                tc.assertNumElements(s, 1);
                tc.verifySubstring(s{1}, [gbd.ui.fmt(1.2, lang{1}) ' GB']);
                tc.verifySubstring(s{1}, [gbd.ui.fmt(round(needs / 1024, 1), lang{1}) ' GB']);
            end
        end
    end
end
