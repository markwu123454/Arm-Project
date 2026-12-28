% Numbers for the 1-DOF prop rig. Run this before each simulation.

% Arm
m   = 0.1595;    % scale reading at the tip
r   = 0.248;     % pivot to the tip
J   = 0.0086;    % measured from the wall swings
L   = 0.23;      % pivot to motor, m
b   = 0.007;     % still an estimate

% Motor
k   = 34;        % measured from lift-off
lag = 0.15;      % measured from how the arm fell after the motor cut

% Constants
g    = 9.81;  % gravity, m/s^2
Ts   = 0.01;  % controller runs every 10 ms
umax = 0.33;  % throttle cap
