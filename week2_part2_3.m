%% Part 2.3 - Correct with the TEC model
clc; clear; close all;

% Part a (so far just copied from 1.5)

% Pull data from .mat models for 4 hour window (14 and 18 hr UTC)
load('lab5_gnss.mat');
load('lab5_nist_vtec.mat');

t    = nist_vtec.t_hr;      % time [hr UTC]
vtec = nist_vtec.vtec;      % VTEC [TECU]

% Pull satellite data 
time_data = (obs.t_hr == 16);
sats = [obs.SatX(time_data), obs.SatY(time_data), obs.SatZ(time_data)];
P = obs.C1C_corr(time_data); 

% Select the fit window
window = (t >= 14) & (t <= 18); % Between 14 and 18 hours
tWindow  = t(window);
yWindow  = vtec(window);

% Team 3's function takes one 2xn matrix (row 1 = x, row 2 = y).
% t and vtec are column vectors, so  need to transpose each into a row
% before stacking
dataWindow = [tWindow.'; yWindow.'];

% l = [x values; fitted y values] along the best fit line.
[r2Win, l] = Linear_regression(dataWindow);

% Team 3's function prints a0 and a1 but it doesn't return them.
% Recover them from the fitted line l that is returned
a1 = (l(2,end) - l(2,1)) / (l(1,end) - l(1,1));   % [TECU/hr]
a0 = l(2,1) - a1*l(1,1);                          % [TECU]




% Part b


% Initialize starting points per problem statement
p0 = lla2ecef_simple(40, -105, 0);
b0 = 100; % (m)

theta0 = [p0; b0];



% define TEC using the linear regression parameters
tec = a0 + a1*16;

% Call iono to find delay I_i
iono = @(sats,p) iono_delay(elevation_deg(sats,p),tec);


% Calculate the cost function accounting for the iono delay
cost_corrected = @(theta) gps_cost(theta, sats, P, iono);


% Optimize the new corrected cost function 
options = optimset('TolX',1e-3,'TolFun',1e-8,'MaxFunEvals',5000,'MaxIter',2000);
theta_corrected = fminsearch(cost_corrected,theta0, options);

% Extract position and clock offset
p_corrected = theta_corrected(1:3)
b_corrected = theta_corrected(4)


% Part c


% Use ENU error correction from 2.2
[lat_true, lon_true, ~] = ecef2lla_simple(NIST.p_true);
E = enu_matrix(lat_true, lon_true);
error_ENU = E * (p_corrected(:) - NIST.p_true(:));

% 2.2 uncorrected results
noIono = @(sats,p) zeros(size(sats,1),1);
theta_uncorrected = fminsearch(@(th) gps_cost(th, sats, P, noIono), theta0, options);
error_ENU_uncorrected = E * (theta_uncorrected(1:3) - NIST.p_true(:));

error_E = error_ENU(1)
error_N = error_ENU(2)
error_U = error_ENU(3)

% 3D errors
error_3D_uncorrected = norm(error_ENU_uncorrected);
error_3D_corrected = norm(error_ENU);

% Claude assisted with this
fprintf('            East      North     Up        3D   (m)\n');
fprintf('No corr: %8.3f %8.3f %8.3f %8.3f\n', error_ENU_uncorrected, norm(error_ENU_uncorrected));
fprintf('TEC:     %8.3f %8.3f %8.3f %8.3f\n', error_ENU, norm(error_ENU));
fprintf('b uncorrected = %.3f m, b TEC = %.3f m\n', theta_uncorrected(4), theta_corrected(4));

% 2.3e - check location in Google Maps
[latC, lonC, hC] = ecef2lla_simple(theta_corrected(1:3));
fprintf('Corrected: %.6f, %.6f (paste into Google Maps), h = %.1f m\n', latC, lonC, hC);

% Might need this later
% Elevation of satellite i as seen from trial position
%el_i = asin(dot(u,(s-p))/norm(s-p));