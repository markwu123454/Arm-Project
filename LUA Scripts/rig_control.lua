-- 1-DOF prop rig controller
--
-- angles are in degrees, positive = motor up. Motor command u is 0 to 1
--
-- needs SCR_ENABLE 1, FRAME_CLASS 8, SERVO8_FUNCTION 94, SERVO8_MIN 1000, FS_THR_ENABLE 3, FS_CRASH_CHECK 0, DISARM_DELAY 0
-- the 6C's arrow should point toward the motor
--
-- To run: throttle stick down, arm, then push throttle above 1500.
--   1. The arm lifts slowly to 0 degrees and holds there.
--   2. Once it is level and the pitch stick is near 1500, it follows the pitch stick: push up = motor up, let go = level. Leave it centred during the lift.
-- Throttle at 1500 or below, or disarming, turns the motor off at once, and the next run starts again from step 1.

local U_MAX          = 0.33   -- throttle cap: no more than 40A, estimated
local U_RAMP         = 0.5    -- throttle can rise this much per second
local TARGET_RANGE   = 15     -- full stick is -15 to +15 degrees
local STICK_CENTER   = 50     -- "near 1500" means within this

local LOOP_MS        = 10     -- 100 times a second
local HOLD_MS        = 50     -- motor turns off this long after the script stops
local MOTOR_OUT      = 8
local SCRIPT_1       = 94
local PWM_OFF        = 1000
local PWM_FULL       = 2000
local THROTTLE_CH    = 3
local THROTTLE_ON    = 1500   -- motor runs only above this throttle stick input
local TARGET_CH      = 2      -- pitch stick

---------------------------- LIFT TO LEVEL -----------------------------

-- Fixed and gentle. Not affected by the controller.
-- Uses a very simple loop

local hold = 0                -- throttle that holds the arm up, used to jumpstart the controller before I term builds up. About 0.22 once level
local rest_angle              -- where the arm was lying
local lift_goal               -- nil until the arm has left its stop

local function start_lift(angle)
  hold = 0
  rest_angle = angle
  lift_goal = nil
end

local function lift(angle, rate, accel, dt)
  if not lift_goal then
    -- spin up at 10% per second, then 2% per second until the arm moves
    hold = math.min(hold + (hold < 0.17 and 0.10 or 0.02) * dt, 0.27)
    if angle > rest_angle + 1 then lift_goal = angle end
    return hold
  end
  -- raise the goal at 10 deg/s, never more than 5 degrees ahead of the arm
  lift_goal = math.min(lift_goal + 10 * dt, angle + 5, 0)
  local p = lift_goal - angle
  hold = math.min(hold + 0.0005 * p * dt, 0.27)
  return hold + 0.0012 * p - 0.001 * rate - 0.00003 * accel
end

---------------------------- CONTROLLER ----------------------------

local SEEK = 7                -- how quickly the goal closes in on the target. Higher is faster

local integral = 0
local goal = 0                -- glides to the target instead of jumping
local goal_rate = 0

-- Called once, when the arm starts following the stick.
local function start_control(angle)
  integral = 0
  goal = angle
  goal_rate = 0
end

-- target, angle: degrees    rate: degrees/s    accel: degrees/s^2    dt: seconds since the last pass
-- Return u from 0 to 1. U_MAX and U_RAMP limit it after this.
local function control(target, angle, rate, accel, dt)
  local gap = math.max(-10, math.min(10, target - goal))   -- keeps big stick moves from overshooting
  local goal_accel = SEEK * SEEK * gap - 2 * SEEK * goal_rate
  goal_rate = goal_rate + goal_accel * dt
  goal = goal + goal_rate * dt

  -- every term compares the arm with the moving goal, so D no longer fights the move
  local p = goal - angle
  local d = goal_rate - rate
  local a = goal_accel - accel       -- calms the swinging caused by the motor's slow response
  integral = integral + p * dt
  local i = integral
  return hold + 0.0025 * p + 0.001 * d + 0.003 * i + 0.00003 * a + goal_accel / 23000        -- throttle it takes to speed the arm up that much
end

--------------------------------------------------------------------

-- Makes the output fall back to SERVO8_MIN if this script stops.
SRV_Channels:set_range(SCRIPT_1, 1000)
SRV_Channels:set_output_scaled(SCRIPT_1, 0)

local wrong
if SRV_Channels:find_channel(SCRIPT_1) ~= MOTOR_OUT - 1 then wrong = "set SERVO8_FUNCTION to 94"
elseif param:get("SERVO8_MIN") ~= PWM_OFF then wrong = "set SERVO8_MIN to 1000"
elseif param:get("FS_THR_ENABLE") == 0 then wrong = "set FS_THR_ENABLE to 3"
end

-- With a wrong setting it only repeats this message and never runs the motor.
local function complain()
  gcs:send_text(3, "RIG: " .. wrong .. ", then reboot")
  return complain, 5000
end
if wrong then return complain() end

local OFF, LIFTING, FOLLOWING = 0, 1, 2
local target_stick = rc:get_channel(TARGET_CH)
local throttle_was_low = false
local mode = OFF
local level_time = 0          -- how long the arm has been level and still
local u = 0
local last_rate = 0
local accel = 0               -- degrees/s^2, smoothed
local last_us = micros()

-- After any fault the throttle has to come down before the motor can run again.
local function may_run()
  if not arming:is_armed() or not rc:has_valid_input() or not ahrs:healthy()
     or SRV_Channels:get_emergency_stop() then
    throttle_was_low = false
    return false
  end
  if (rc:get_pwm(THROTTLE_CH) or 0) <= THROTTLE_ON then
    throttle_was_low = true
    return false
  end
  return throttle_was_low
end

local function update()
  local now = micros()
  local dt = math.max(0.001, math.min((now - last_us):tofloat() * 1e-6, 0.05))
  last_us = now

  local target = -target_stick:norm_input_dz() * TARGET_RANGE
  local angle = math.deg(ahrs:get_pitch_rad())
  local rate = math.deg(ahrs:get_gyro():y())
  accel = accel + (1 - math.exp(-50 * dt)) * ((rate - last_rate) / dt - accel)
  last_rate = rate

  local raw = 0
  if not may_run() then
    mode = OFF
  elseif mode == OFF then
    mode = LIFTING
    level_time = 0
    start_lift(angle)
    gcs:send_text(5, "RIG: lifting to level")
  elseif mode == LIFTING then
    raw = lift(angle, rate, accel, dt)
    level_time = (math.abs(angle) < 1 and math.abs(rate) < 5) and level_time + dt or 0
    if level_time > 1 and math.abs((rc:get_pwm(TARGET_CH) or 0) - 1500) < STICK_CENTER then
      mode = FOLLOWING
      start_control(angle)
      gcs:send_text(5, string.format("RIG: following the stick, hold %.1f%%", hold * 100))
    end
  else
    raw = control(target, angle, rate, accel, dt)
  end

  -- Keep raw first in math.min: a "not a number" result then turns the motor off.
  u = math.max(0, math.min(raw, U_MAX, u + U_RAMP * dt))
  if mode == OFF then u = 0 end
  local pwm = math.floor(PWM_OFF + u * (PWM_FULL - PWM_OFF) + 0.5)
  SRV_Channels:set_output_pwm_chan_timeout(MOTOR_OUT - 1, pwm, HOLD_MS)

  logger:write("RIG", "Target,Goal,Angle,Rate,Raw,U,Hold,Mode", "fffffffB",
               target, mode == LIFTING and (lift_goal or angle) or goal, angle, rate, raw, u, hold, mode)

  return update, LOOP_MS
end

gcs:send_text(5, "RIG: controller loaded")
return update, LOOP_MS
