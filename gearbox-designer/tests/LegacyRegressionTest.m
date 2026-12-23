classdef LegacyRegressionTest < matlab.unittest.TestCase
%LEGACYREGRESSIONTEST The legacy step 1.3 sizing engine of legacy/rgb_sizing.
%   testPhase1Search runs its full search as the earlier project ran it and checks the
%   Phase 1 result: the counts of tooth sets and valid designs and the masses.
%   testLegacyFilesUnchanged pins the content of every legacy/rgb_sizing/*.m by its git
%   blob hash, computed from the file's bytes with CRLF line ends made LF, which is how
%   git stores them (a Windows checkout with core.autocrlf true has CRLF in the working
%   folder), so the test holds in any checkout. The 17 copies have the blob hashes of
%   calc/rgb_sizing at commit 4d723c5 of turboprop-from-turboshaft (git ls-tree there;
%   f9147e8 before that repository's history was rewritten, the id legacy/README.md still
%   names); rgb_search.m is this repository's own and is pinned as it is.

    methods (Test)
        function testLegacyFilesUnchanged(tc)
            pinned = {
                'bearing_req.m'       'c5a8adf7e2c4d7c9908f53dc13d69ce0a0ac9b0b'
                'critical_speed.m'    'c455826ea75378a36871ad67d079fb9cf70ddd61'
                'gear_geometry.m'     'e6922367c0dd920a5db80acb862c5ada9b500d7e'
                'iso6336_lite.m'      'fd1ee161edc025246068d47be70aee4d5f973513'
                'planet_bearing.m'    '6cf83f4ae8f7b80c4e8918b6b95448e9a09f36b8'
                'planet_stage.m'      '7bff5d06f1be77a36fb7a9a5f8ab30f655b700fb'
                'rgb_inputs.m'        '0cd582110ab81bf4725c0c77fa5e11b3cb5f9ff1'
                'rgb_layout.m'        'b4017ac753f9ba3cb9da2afed9e9f324eacf4118'
                'rgb_mass.m'          'd1c69af664aed8e64cf3bc89a754316a58ecfb41'
                'rgb_search.m'        '4d72cf49f7cbe5ba76217ee6a5b308f7968a5684'
                'run_rgb_sizing.m'    '41fd7e400ae08583942936e686b45986c0ee6e39'
                'shaft_check.m'       '788b02f71b9f857ee6da3f44979e5291046cbf9a'
                'size_shaft.m'        'dc00db7838894b2940319e25896b0809391ee2b1'
                'size_stage1.m'       '2be4c2b489de45d1d2c49530d3945a2a44658d3b'
                'size_stage2.m'       'd591e1695c53915f62fbee11dcef9bf5f686f01c'
                'test_rgb_sizing.m'   '013edf722280bf5cdd82f8b5cfc030030f196f2e'
                'tooth_set_check.m'   'adff8b8bb468c1c03820ddff3786cedf5e3a93fe'
                'tooth_sets.m'        '288958e1c3094acbb6df42f58f40e820903825f7'
                };
            folder = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'legacy', 'rgb_sizing');
            files = dir(fullfile(folder, '*.m'));
            tc.verifyEqual(sort({files.name}), sort(pinned(:, 1))');      % no file more or less
            for j = 1:size(pinned, 1)
                tc.verifyEqual(blobHash(fullfile(folder, pinned{j, 1})), pinned{j, 2}, pinned{j, 1});
            end
        end

        function testPhase1Search(tc)
            % test_rgb_sizing, which run_rgb_sizing calls, reads
            % calc/tests/step13_test_cases.csv relative to the working folder: run in a
            % temporary working folder that has it (removed after the test with the files
            % run_rgb_sizing writes); its printed summary is kept out of the log
            root = fileparts(fileparts(mfilename('fullpath')));
            f = tc.applyFixture(matlab.unittest.fixtures.WorkingFolderFixture);
            mkdir(fullfile(f.Folder, 'calc', 'tests'));
            copyfile(fullfile(root, 'legacy', 'tests', 'step13_test_cases.csv'), ...
                     fullfile(f.Folder, 'calc', 'tests'));
            in = rgb_inputs();                        %#ok<NASGU> used by the evalc expression
            out = fullfile(f.Folder, 'out');          %#ok<NASGU> used by the evalc expression
            [~, R] = evalc('run_rgb_sizing(out, in)');
            tc.verifyEqual(sum(R.n_sets), 6367);
            tc.verifyEqual(R.n_designs, [2054 3158 521]);
            m = cellfun(@(L) L.mass.total, R.best_N);
            tc.verifyEqual(m, [80.8 79.1 78.7], 'AbsTol', 0.05);
            tc.verifyLessThanOrEqual(R.best.mass.total, min(m) + 0.5);
        end
    end
end

function h = blobHash(file)
% The git blob hash of a text file, as git stores it: SHA-1 of 'blob <bytes>', a zero
% byte and the bytes, with every CRLF made LF.
fid = fopen(file, 'r');
closer = onCleanup(@() fclose(fid));
b = fread(fid, Inf, '*uint8').';
b(strfind(b, uint8([13 10]))) = [];                 % the CR of each CRLF
md = java.security.MessageDigest.getInstance('SHA-1');
md.update(typecast([uint8(sprintf('blob %d', numel(b))), uint8(0), b], 'int8'));
h = lower(reshape(dec2hex(typecast(md.digest(), 'uint8'), 2).', 1, []));
end
