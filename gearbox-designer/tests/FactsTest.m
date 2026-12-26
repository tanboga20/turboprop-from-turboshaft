classdef FactsTest < matlab.unittest.TestCase
%FACTSTEST What counts as said: the helper the tests of texts rest on (missingFacts, which
%   verifySays calls). A text that leaves a fact out, or gives another number, must be
%   caught; one that says the same in other words must pass.

    methods (Test)
        function testNumbers(tc)
            tr = 'Emniyet katsayısı 1,54 çıktı, en az 1,2 olmalı. Pompa 1.250 L/min basar, sapma −0,05 mm.';
            en = 'The safety factor is 1.54 and must be at least 1.2. The pump delivers 1,250 L/min, the deviation is −0.05 mm.';
            % the digits shown are a rounding of the fact, in the format of each language
            said(tc, {tr, en}, {1.5439, 1.54, 1.2, 1250, -0.05});
            for x = {1.6, 1.55, 125, 1.26, 0.05, 54}
                left(tc, {tr, en}, x);
            end
            % a digit of a symbol, of a longer number or of a name is no number
            left(tc, 'z_1 = 31, M2, S_F,1', {1});
            left(tc, 'v = 11,25 m/s', {1.2});
            left(tc, 'v = 11,25 m/s', {25});
        end

        function testWords(tc)
            tr = 'İki güneş milinin temas gerilmesi (σ_H) 1.250 MPa. Çember dişli değişmez.';
            said(tc, tr, {'iki', 'güneş', 'mil', 'σ_H', 'MPa', 'temas'});
            % a word names its thing by any of its words, new or old, but no other thing
            said(tc, tr, {'halka', 'çukurlaşma'});
            left(tc, tr, {'planet'});
            left(tc, tr, {'S_H'});
            left(tc, tr, {'N'});
            left(tc, 'no design', {'valid'});
            said(tc, 'It holds without a load.', {'none'});
            % one of several, and a fact of a language
            said(tc, tr, {{'pinyon', 'güneş'}});
            left(tc, tr, {{'pinyon', 'çark'}});
            both = {'Diş genişliğini artır.', 'Raise the face width.'};
            said(tc, both, {struct('tr', 'diş genişliği', 'en', 'face width'), struct('tr', 'artır', 'en', 'increase')});
            left(tc, both, {struct('tr', 'azalt', 'en', 'increase')});
            left(tc, {'Diş genişliğini artır.', ''}, {'diş genişliği'});
        end
    end
end

function said(tc, text, facts)
tc.verifyEmpty(missingFacts(text, facts));
end

function left(tc, text, facts)
tc.verifyNotEmpty(missingFacts(text, facts));
end
