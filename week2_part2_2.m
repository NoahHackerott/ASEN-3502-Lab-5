%% Part 2.2 - Solve one epoch without a correction
clc; clear; close all;
load('lab5_gnss.mat');

% Satellites and pseudoranges at 16:00 UTC
rows = abs(obs.t_hr - 16) < 1e-6;
sats = [obs.SatX(rows), obs.SatY(rows), obs.SatZ(rows)];   % [m] ECEF
P    = obs.C1C_corr(rows);                                % [m]

% Initial guess: 40 N, 105 W, zero height
p0 = lla2ecef_simple(40, -105, 0);   % (m) ECEF (3x1)
b0 = 100;  % (m) clock offset guess (TA suggested in Slack)
theta0 = [p0; b0];

noIono  = @(sats,p) zeros(size(sats,1),1);
options = optimset('TolX',1e-3,'TolFun',1e-8,'MaxFunEvals',5000,'MaxIter',2000);
cost    = @(theta) gps_cost(theta, sats, P, noIono);

tic
[thetaHat, Jfinal, exitflag, output] = fminsearch(cost, theta0, options);
runTime = toc;

% Errors relative to NIST truth
pTrue = NIST.p_true(:);
[latTrue, lonTrue, ~] = ecef2lla_simple(pTrue);
E = enu_matrix(latTrue, lonTrue);
errENU    = E * (thetaHat(1:3) - pTrue);
startDist = norm(p0 - pTrue);

% Claude helped with this
fprintf('Final cost J        = %.4f m^2 (exitflag %d)\n', Jfinal, exitflag);
fprintf('ENU error           = [%.3f, %.3f, %.3f] m\n', errENU);
fprintf('3D error            = %.3f m\n', norm(errENU));
fprintf('Clock offset b      = %.3f m\n', thetaHat(4));
fprintf('Iterations          = %d\n', output.iterations);
fprintf('Function evals      = %d\n', output.funcCount);
fprintf('Run time            = %.3f s\n', runTime);
fprintf('Start guess distance= %.1f m\n', startDist);