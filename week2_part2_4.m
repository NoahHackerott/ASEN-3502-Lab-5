%% Part 2.4
clc; clear; close all;
load('lab5_gnss.mat');
load('lab5_nist_vtec.mat');

% TEC fit over 14-18 hr UTC using Team 3's function (same as 1.5)
t = nist_vtec.t_hr;  vtec = nist_vtec.vtec;
window = (t >= 14) & (t <= 18);
[~, l] = Linear_regression([t(window).'; vtec(window).']);
a1 = (l(2,end) - l(2,1)) / (l(1,end) - l(1,1));   % [TECU/hr]
a0 = l(2,1) - a1*l(1,1);                          % [TECU]

% Initial guess and solver settings (same as 2.2)
p0 = lla2ecef_simple(40, -105, 0);
b0 = 100; % [m] same b0 as 2.2
theta0  = [p0; b0];
options = optimset('TolX',1e-3,'TolFun',1e-8,'MaxFunEvals',5000,'MaxIter',2000);
noIono  = @(sats,p) zeros(size(sats,1),1);

pTrue = NIST.p_true(:);
[latTrue, lonTrue, ~] = ecef2lla_simple(pTrue);
E = enu_matrix(latTrue, lonTrue);

% Solve every epoch in the window
times = unique(obs.t_hr(obs.t_hr >= 14 & obs.t_hr <= 18));
nT = numel(times);
errNone = zeros(nT,3);   % [E N U] m, no correction
errTEC  = zeros(nT,3);   % [E N U] m, TEC corrected

for k = 1:nT
    rows = abs(obs.t_hr - times(k)) < 1e-6;
    sats = [obs.SatX(rows), obs.SatY(rows), obs.SatZ(rows)];
    P    = obs.C1C_corr(rows);

    thetaNone = fminsearch(@(th) gps_cost(th, sats, P, noIono), theta0, options);
    errNone(k,:) = (E * (thetaNone(1:3) - pTrue)).';

    tec     = a0 + a1*times(k);
    ionoTEC = @(sats,p) iono_delay(elevation_deg(sats,p), tec);
    thetaTEC = fminsearch(@(th) gps_cost(th, sats, P, ionoTEC), theta0, options);
    errTEC(k,:) = (E * (thetaTEC(1:3) - pTrue)).';
end

% Plots: one per component (Claude assisted)
names = {'East', 'North', 'Up'};
for c = 1:3
    figure; hold on; grid on
    plot(times, errNone(:,c), 'o-', 'LineWidth', 1.2)
    plot(times, errTEC(:,c),  's-', 'LineWidth', 1.2)
    xlabel('Time [hr UTC]'); ylabel([names{c} ' Error [m]'])
    title([names{c} ' Error vs Time, 14-18 hr UTC'])
    legend('No Correction', 'TEC-Corrected', 'Location', 'best')
end

% RMS table
rmsH  = @(err) sqrt(mean(err(:,1).^2 + err(:,2).^2));
rmsV  = @(err) sqrt(mean(err(:,3).^2));
rms3D = @(err) sqrt(mean(sum(err.^2, 2)));
fprintf('              RMS Horiz  RMS Vert   RMS 3D  (m)\n');
fprintf('No corr:   %9.3f %9.3f %9.3f\n', rmsH(errNone), rmsV(errNone), rms3D(errNone));
fprintf('TEC:       %9.3f %9.3f %9.3f\n', rmsH(errTEC),  rmsV(errTEC),  rms3D(errTEC));

% Outside the window (03:00 UTC)
tOut = 3;
rows = abs(obs.t_hr - tOut) < 1e-6;
sats = [obs.SatX(rows), obs.SatY(rows), obs.SatZ(rows)];
P    = obs.C1C_corr(rows);
tecOut = a0 + a1*tOut;
ionoOut = @(sats,p) iono_delay(elevation_deg(sats,p), tecOut);
thetaOutNone = fminsearch(@(th) gps_cost(th, sats, P, noIono),  theta0, options);
thetaOutTEC  = fminsearch(@(th) gps_cost(th, sats, P, ionoOut), theta0, options);
errOutNone = E * (thetaOutNone(1:3) - pTrue);
errOutTEC  = E * (thetaOutTEC(1:3)  - pTrue);
fprintf('\n03:00 UTC: model VTEC = %.2f TECU (actual ~%.2f TECU)\n', ...
    tecOut, interp1(t, vtec, tOut));
fprintf('No corr ENU: [%.3f, %.3f, %.3f] m, 3D %.3f m\n', errOutNone, norm(errOutNone));
fprintf('TEC ENU:     [%.3f, %.3f, %.3f] m, 3D %.3f m\n', errOutTEC,  norm(errOutTEC));