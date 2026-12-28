-- sends 5% to the motor on output 8 while armed with the throttle above 1500
-- need SCR_ENABLE 1, SERVO8_FUNCTION 94, SERVO8_MIN 1000, FS_THR_ENABLE 3

local PWM_ON = 1050  -- 5%

-- turn the motor off if this script ever stops
SRV_Channels:set_range(94, 1000)
SRV_Channels:set_output_scaled(94, 0)

assert(param:get("SERVO8_MIN") == 1000, "SERVO8_MIN")
assert(param:get("FS_THR_ENABLE") ~= 0, "FS_THR_ENABLE")

local function update()
  local on = arming:is_armed() and rc:has_valid_input()
             and not SRV_Channels:get_emergency_stop() and (rc:get_pwm(3) or 0) > 1500
  SRV_Channels:set_output_pwm_chan_timeout(7, on and PWM_ON or 1000, 50)
  return update, 10
end

return update()
