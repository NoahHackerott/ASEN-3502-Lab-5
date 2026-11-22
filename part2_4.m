load('lab5_gnss.mat');
load('lab5_nist_vtec.mat');

% Copy from 2.3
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
a0 = l(2,1) - a1*l(1,1);   



% Copied from 2.2


p0 = lla2ecef_simple(40, -105, 0);
theta0 = [p0(1); p0(2); p0(3); 0];


[lat_true, lon_true, ~] = ecef2lla_simple(NIST.p_true);
E = enu_matrix(lat_true, lon_true);

% times b/w 14 and 18
times = unique(obs.t_hr(obs.t_hr >= 14 & obs.t_hr <=18));

% initialize error vectors

error_uncorrected = [];
error_corrected = [];

for k = 1:length(times)

    time_data = (obs.t_hr == times(k));
    sats = [obs.SatX(time_data), obs.SatY(time_data), obs.SatZ(time_data)];
    p = obs.C1C_corr(time_data); 
    p = p(:);

    % No correction copied from 2.2

    I= @(sats,p) zeros(size(sats,1),1);
    options= optimset('TolX',1e-3,'TolFun',1e-8,'MaxFunEvals',5000,'MaxIter',2000);
    cost = @(theta) gps_cost(theta,sats,p,I);



    size(sats)
    size(p)
    size(I(sats,p0(:)))



    theta_hat= fminsearch(cost, theta0, options);

    p_hat = theta_hat(1:3);
    error_ENU = E * (p_hat(:) - NIST.p_true(:));

    error_uncorrected(k,:) = error_ENU';

    % Corrected copied from 2.3
    tec = a0 + a1*times(k);

    I = @(sats,p) iono_delay(elevation_deg(sats,p),tec);
    cost = @(theta) gps_cost(theta,sats,p,I);
    theta_hat = fminsearch(cost,theta0,options);

    p_hat = theta_hat(1:3);
    error_ENU = E * (p_hat(:) - NIST.p_true(:));

    error_corrected(k,:) = error_ENU';

end




% plots


figure
plot(times,error_uncorrected(:,1))
hold on
plot(times,error_corrected(:,1))
xlabel('Time (UTC)')
ylabel('East Error (m)')
legend('No Correction','TEC Corrected')
grid on

figure
plot(times,error_uncorrected(:,2))
hold on
plot(times,error_corrected(:,2))
xlabel('Time (UTC)')
ylabel('North Error (m)')
legend('No Correction','TEC Corrected')
grid on

figure
plot(times,error_uncorrected(:,3))
hold on
plot(times,error_corrected(:,3))
xlabel('Time (UTC)')
ylabel('Up Error (m)')
legend('No Correction','TEC Corrected')
grid on



