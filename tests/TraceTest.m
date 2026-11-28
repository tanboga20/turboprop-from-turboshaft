classdef TraceTest < matlab.unittest.TestCase
    methods (Test)
        function testAddAndOrder(tc)
            rec = gbd.trace.Recorder();
            add(rec, makeEntry('a'));
            add(rec, makeEntry('b'));
            tc.verifyEqual(ids(rec), {'a'; 'b'});
            E = entries(rec);
            tc.verifyEqual(numel(E), 2);
            tc.verifyEqual(E(2).id, 'b');
        end

        function testReferenceRequired(tc)
            rec = gbd.trace.Recorder();
            e = makeEntry('a');
            e.reference = '';
            tc.verifyError(@() add(rec, e), 'gbd:trace:field');
        end

        function testMissingFieldAndBadOp(tc)
            rec = gbd.trace.Recorder();
            e = rmfield(makeEntry('a'), 'title_en');
            tc.verifyError(@() add(rec, e), 'gbd:trace:field');
            e = makeEntry('a');
            e.checks = gbd.trace.check('x', 1, '>=', 0);
            e.checks(1).op = '>';
            tc.verifyError(@() add(rec, e), 'gbd:trace:field');
            e = makeEntry('a');
            e.inputs = table(1, 'VariableNames', {'name'});
            tc.verifyError(@() add(rec, e), 'gbd:trace:field');
        end

        function testDuplicateId(tc)
            rec = gbd.trace.Recorder();
            add(rec, makeEntry('a'));
            tc.verifyError(@() add(rec, makeEntry('a')), 'gbd:trace:duplicate');
        end

        function testEmptyFormulaAndChecksAllowed(tc)
            rec = gbd.trace.Recorder();
            e = makeEntry('a');
            e.formula_tex = '';
            e.checks = repmat(gbd.trace.check('x', 1, '>=', 0), 0, 1);
            add(rec, e);
            tc.verifyEqual(numel(entries(rec)), 1);
        end

        function testNotesOptional(tc)
            % note_tr / note_en: optional text, stored as '' when left out
            rec = gbd.trace.Recorder();
            add(rec, makeEntry('a'));
            e = makeEntry('b');
            e.note_tr = 'Not';
            e.note_en = 'Note';
            add(rec, e);
            E = entries(rec);
            tc.verifyEqual({E.note_tr}, {'', 'Not'});
            tc.verifyEqual({E.note_en}, {'', 'Note'});
            e = makeEntry('c');
            e.note_tr = 5;
            tc.verifyError(@() add(rec, e), 'gbd:trace:field');
        end

        function testCheckPass(tc)
            tc.verifyTrue(gbd.trace.check('S_H', 1.21, '>=', 1.2).pass);
            tc.verifyFalse(gbd.trace.check('n', 1750, '<=', 1703.51).pass);
            tc.verifyTrue(gbd.trace.check('z', 3, '==', 3).pass);
            tc.verifyFalse(gbd.trace.check('z', NaN, '>=', 0).pass);
            tc.verifyError(@() gbd.trace.check('z', 1, '>', 0), 'gbd:trace:field');
        end
    end
end

function e = makeEntry(id)
e.id = id;
e.title_tr = 'Baslik';
e.title_en = 'Title';
e.formula_tex = 'T = P/\omega';
e.inputs = table({'P'}, {1000}, {'kW'}, {'user'}, 'VariableNames', {'name','value','unit','source'});
e.outputs = table({'T'}, {388.5}, {'Nm'}, 'VariableNames', {'name','value','unit'});
e.reference = 'Book ch. 1';
e.checks = gbd.trace.check('S_H', 1.21, '>=', 1.2);
end
