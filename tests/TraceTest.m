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
            % the reference of the method in both languages, each non-empty
            rec = gbd.trace.Recorder();
            for f = {'reference_tr', 'reference_en'}
                e = makeEntry('a');
                e.(f{1}) = '';
                tc.verifyError(@() add(rec, e), 'gbd:trace:field', f{1});
                tc.verifyError(@() add(rec, rmfield(makeEntry('a'), f{1})), 'gbd:trace:field', f{1});
            end
            add(rec, makeEntry('a'));
            E = entries(rec);
            tc.verifyEqual({E.reference_tr, E.reference_en}, {'Kitap bölüm 1', 'Book ch. 1'});
            tc.verifyFalse(isfield(E, 'reference'));
        end

        function testMissingFieldAndBadOp(tc)
            rec = gbd.trace.Recorder();
            e = rmfield(makeEntry('a'), 'title_en');
            tc.verifyError(@() add(rec, e), 'gbd:trace:field');
            e = makeEntry('a');
            e.checks = gbd.trace.check('x', 1, '>=', 0);
            e.checks(1).op = '=>';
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
            % the strict comparisons
            tc.verifyTrue(gbd.trace.check('M', 0.7, '<', 1).pass);
            tc.verifyFalse(gbd.trace.check('M', 1, '<', 1).pass);
            tc.verifyTrue(gbd.trace.check('z', 1, '>', 0).pass);
            tc.verifyFalse(gbd.trace.check('z', 0, '>', 0).pass);
            tc.verifyFalse(gbd.trace.check('M', NaN, '<', 1).pass);
            tc.verifyError(@() gbd.trace.check('z', 1, '=>', 0), 'gbd:trace:field');
        end

        function testStrictOpsShownInTheReport(tc)
            % an entry with strict checks is recorded, and the report writes their
            % operators as such, not as "="
            e = makeEntry('a');
            e.checks = [gbd.trace.check('M', 0.7, '<', 1); gbd.trace.check('z', 1, '>', 0)];
            rec = gbd.trace.Recorder();
            add(rec, e);
            html = gbd.report.entryHtml(entries(rec), 1, 'en', []);
            tc.verifySubstring(html, '<td class="op">&lt;</td>');
            tc.verifySubstring(html, '<td class="op">&gt;</td>');
            tc.verifyFalse(contains(html, '<td class="op">=</td>'));
            e.checks = gbd.trace.check('z', 3, '==', 3);           % the equality keeps its sign
            rec = gbd.trace.Recorder();
            add(rec, e);
            tc.verifySubstring(gbd.report.entryHtml(entries(rec), 1, 'en', []), '<td class="op">=</td>');
        end

        function testEntryHelpers(tc)
            % gbd.trace.entry, inTable, outTable and noChecks build what the recorder
            % takes: cell value columns, no check at all as a 0x1 check array
            e = gbd.trace.entry('a', 'Baslik', 'Title', 'T = P/\omega', ...
                gbd.trace.inTable({'P', 1000, 'kW', 'user'; 'mode', 'auto', '', 'user'}), ...
                gbd.trace.outTable({'T', 388.5, 'Nm'}), 'Kitap bölüm 1', 'Book ch. 1', ...
                gbd.trace.noChecks(), 'Not', 'Note');
            rec = gbd.trace.Recorder();
            add(rec, e);
            E = entries(rec);
            tc.verifyEqual(E.inputs.value, {1000; 'auto'});
            tc.verifyEqual(E.outputs.Properties.VariableNames, {'name', 'value', 'unit'});
            tc.verifyEqual(size(E.checks), [0 1]);
            tc.verifyEqual(fieldnames(E.checks)', {'quantity', 'value', 'op', 'limit', 'pass'});
            tc.verifyEqual({E.note_tr, E.note_en}, {'Not', 'Note'});
        end

        function testCheckMessage(tc)
            % the first failed check of an entry, named with its step, value and limit in
            % the number format of each language
            e = makeEntry('derived.tip');
            e.checks = [gbd.trace.check('M_tip', 0.8, '<=', 0.85); gbd.trace.check('M_tip,0', 1.25, '<', 1)];
            [tr, en] = gbd.trace.checkMessage(e);
            tc.verifyEqual(tr, 'derived.tip adımında kontrol geçmedi: M_tip,0 = 1,25, sınır < 1.');
            tc.verifyEqual(en, 'A check failed in step derived.tip: M_tip,0 = 1.25, limit < 1.');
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
e.reference_tr = 'Kitap bölüm 1';
e.reference_en = 'Book ch. 1';
e.checks = gbd.trace.check('S_H', 1.21, '>=', 1.2);
end
