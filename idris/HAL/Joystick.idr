||| Joystick Input HAL

module HAL.Joystick

import Game.State

%default total

||| FFI: Initialize joystick pins
%foreign "C:hal_joystick_init,idris_hal"
export
joystickInit : IO ()

||| FFI: Read joystick X axis (-1, 0, 1)
%foreign "C:hal_joystick_read_x,idris_hal"
export
joystickReadX : IO Int

||| FFI: Read joystick Y axis (-1, 0, 1)
%foreign "C:hal_joystick_read_y,idris_hal"
export
joystickReadY : IO Int

||| FFI: Read fire button (pressed = True)
%foreign "C:hal_joystick_read_fire,idris_hal"
export
joystickReadFire : IO Bool

||| Read complete joystick input
export
readJoystick : IO JoystickInput
readJoystick = do
    jx <- joystickReadX
    jy <- joystickReadY
    jf <- joystickReadFire
    pure $ MkJoystick jx jy jf

||| FFI: Delay in milliseconds
%foreign "C:hal_delay_ms,idris_hal"
export
delayMs : Int -> IO ()
