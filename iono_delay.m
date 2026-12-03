function I = iono_delay(el_deg, vtec)
% Note: Claude was used to assist with documentation
%
% IONO_DELAY L1 ionospheric delay from a thin-shell TEC model.
%   I = iono_delay(el_deg, vtec) returns the extra range (m) a GPS L1
%   signal picks up passing through the ionosphere:
%       I = K * F(el) * vtec
%   where K = 40.3e16 / f1^2 (about 0.162 m/TECU) and the mapping function
%       F(el) = 1 / sqrt(1 - (RE*cos(el) / (RE + h))^2)
%   accounts for the longer slant path at low elevation. It uses
%   RE = 6371 km, shell height h = 350 km, and f1 = 1575.42 MHz.
%
%   Inputs:
%     el_deg - satellite elevation angle(s) (deg); scalar, vector, or matrix
%     vtec   - vertical total electron content (TECU); scalar or same
%              size as el_deg
%
%   Output:
%     I      - ionospheric delay (m), same size as el_deg
%
%   Example:
%     I = iono_delay(10:90, 25);   % delay vs elevation at 25 TECU

    RE = 6371e3;        % Earth radius (m)
    h  = 350e3;         % ionosphere shell height (m)
    f1 = 1575.42e6;     % L1 frequency (Hz)
    K  = 40.3e16 / f1^2;    % (m/TECU)

    F = 1 ./ sqrt(1 - ((RE * cosd(el_deg)) / (RE + h)).^2);   % mapping function
    I = K .* F .* vtec;
end