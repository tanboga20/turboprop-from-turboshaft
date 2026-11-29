function C = catalog()
%CATALOG The gearbox architectures of the app, one entry per architecture.
%   C = gbd.arch.catalog() returns a 1xK struct array in code order with the fields
%     code      architecture code, e.g. 'M1'
%     axis      propeller axis the architecture gives: 'offset' (parallel to the engine
%               axis) or 'coaxial'
%     rotation  direction of rotation of the propeller relative to the engine output
%               shaft: 'opposite' or 'same'
%     paths     number of power paths from the input to the propeller shaft
%     window    [lo hi] overall gear ratio window: the product of the lower and of the
%               upper ends of the stage ratio ranges, rounded outward to 0.001
%     reads     the architecture-specific inputs it reads (cellstr)
%   The windows are fixed numbers here, so the parameter model, which bounds the
%   propeller speed by them (gbd.arch.hull), does not depend on the sizing code; the
%   test of each architecture computes its window again from the ranges it searches.
%   The result is built once and kept for the MATLAB session.
%
%   M1, an offset helical first stage and a planetary stage (sun input, fixed ring,
%   carrier output): the external first-stage mesh turns the propeller opposite to the
%   engine output shaft, and the planetary stage keeps that direction. Its window is the
%   ratio range of its tooth-count search, 2.6 x 2.667 = 6.933 and 3.8 x 9.778 = 37.156
%   (gbd.arch.m1.ratioRange of legacy rgb_inputs; M1Test checks it). Source:
%   turboprop-from-turboshaft calc/rgb_sizing/rgb_inputs.m:36-41 (tooth-count search
%   ranges); Lynwander, Gear Drive Systems, chapter 9 (planetary gear trains).

persistent cache
if isempty(cache)
    cache = struct('code', {'M1'}, 'axis', {'offset'}, 'rotation', {'opposite'}, ...
        'paths', {1}, 'window', {[6.933 37.156]}, 'reads', {{'planet_counts'}});
end
C = cache;
end
